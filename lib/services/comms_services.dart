import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:uuid/uuid.dart';
import '../models/app_models.dart';
import '../widgets/app_core.dart';
import 'firebase_services.dart';

class ChatService {
  final _convs = FirebaseFirestore.instance.collection('conversations');
  final _storage = StorageService();
  final _uuid = const Uuid();

  Future<ConversationModel> ensureGroupRoom(String uid) async {
    const id = 'soc_global_room';
    final ref = _convs.doc(id);
    try {
      final snap = await ref.get();
      if (!snap.exists) {
        final room = ConversationModel(
          id: id,
          title: 'SOC Analysts Group Room',
          type: 'group',
          participants: [uid],
          lastMessage: 'Welcome to the live SOC discussion channel!',
          lastMessageAt: DateTime.now(),
        );
        await ref.set(room.toJson());
        return room;
      }
      await ref.update({'participants': FieldValue.arrayUnion([uid])});
      return ConversationModel.fromJson({...snap.data()!, 'id': snap.id});
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<ConversationModel> getOrCreateDirectChat(String myUid, String myName, String peerUid, String peerName) async {
    final ids = [myUid, peerUid]..sort();
    final ref = _convs.doc('dm_${ids[0]}_${ids[1]}');
    final snap = await ref.get();
    if (snap.exists) return ConversationModel.fromJson({...snap.data()!, 'id': snap.id});
    final conv = ConversationModel(
      id: ref.id,
      title: '$myName ↔ $peerName',
      type: 'direct',
      participants: ids,
      lastMessage: 'Direct channel opened.',
      lastMessageAt: DateTime.now(),
    );
    await ref.set(conv.toJson());
    return conv;
  }

  Stream<List<ConversationModel>> watchUserConversations(String uid) =>
      _convs.where('participants', arrayContains: uid).snapshots().map((s) {
        final list = s.docs.map((d) => ConversationModel.fromJson({...d.data(), 'id': d.id})).toList();
        list.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
        return list;
      });

  Stream<List<ChatMessageModel>> watchMessages(String convId) => _convs
      .doc(convId)
      .collection('messages')
      .orderBy('createdAt')
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map((d) => ChatMessageModel.fromJson({...d.data(), 'id': d.id})).toList());

  Future<void> _writeMessage(String convId, ChatMessageModel msg, String preview) async {
    await _convs.doc(convId).collection('messages').doc(msg.id).set(msg.toJson());
    await _convs.doc(convId).update({'lastMessage': preview, 'lastMessageAt': Timestamp.now()});
  }

  Future<void> sendTextMessage(String convId, String senderId, String senderName, String content) async {
    final clean = InputSanitizer.cleanText(content, maxLength: 1500);
    if (clean.isEmpty) return;
    try {
      await _writeMessage(
        convId,
        ChatMessageModel(
          id: 'msg_${_uuid.v4().substring(0, 8)}',
          conversationId: convId,
          senderId: senderId,
          senderName: senderName,
          content: clean,
          createdAt: DateTime.now(),
          readBy: [senderId],
        ),
        clean,
      );
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> sendImageMessage(String convId, String senderId, String senderName, File file) async {
    try {
      final msgId = 'msg_${_uuid.v4().substring(0, 8)}';
      final media = await _storage.uploadChatImage(file, convId, '$msgId.jpg');
      await _writeMessage(
        convId,
        ChatMessageModel(
          id: msgId,
          conversationId: convId,
          senderId: senderId,
          senderName: senderName,
          content: '[Image Evidence]',
          type: 'image',
          attachmentUrl: media.downloadUrl,
          inlineImageBase64: media.compressedBase64Fallback,
          createdAt: DateTime.now(),
          readBy: [senderId],
        ),
        '📷 Image shared',
      );
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> markMessagesRead(String convId, String uid, List<ChatMessageModel> messages) async {
    for (final m in messages) {
      if (m.senderId != uid && !m.readBy.contains(uid)) {
        await _convs.doc(convId).collection('messages').doc(m.id).update({'readBy': FieldValue.arrayUnion([uid])});
      }
    }
  }
}

class WebRtcService {
  final _calls = FirebaseFirestore.instance.collection('calls');
  static const _iceConfig = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ],
  };

  RTCPeerConnection? _pc;
  MediaStream? _local;
  StreamSubscription? _docSub, _iceSub;

  Stream<CallModel?> watchIncomingCall(String uid) =>
      _calls.where('receiverId', isEqualTo: uid).where('status', isEqualTo: 'ringing').snapshots().map((s) =>
          s.docs.isEmpty ? null : CallModel.fromJson({...s.docs.first.data(), 'callId': s.docs.first.id}));

  Future<void> _setupPeer(RTCVideoRenderer local, RTCVideoRenderer remote, bool isVideo) async {
    _local = await navigator.mediaDevices.getUserMedia({'audio': true, 'video': isVideo ? {'facingMode': 'user'} : false});
    local.srcObject = _local;
    _pc = await createPeerConnection(_iceConfig);
    for (final t in _local!.getTracks()) {
      await _pc!.addTrack(t, _local!);
    }
    _pc!.onTrack = (e) {
      if (e.streams.isNotEmpty) remote.srcObject = e.streams.first;
    };
  }

  void _listenIce(CollectionReference<Map<String, dynamic>> col) {
    _iceSub = col.snapshots().listen((s) {
      for (final c in s.docChanges) {
        if (c.type == DocumentChangeType.added) {
          final d = c.doc.data()!;
          _pc?.addCandidate(RTCIceCandidate(d['candidate'], d['sdpMid'], d['sdpMLineIndex']));
        }
      }
    });
  }

  Future<String> startCall({
    required String callerId,
    required String callerName,
    required String receiverId,
    required String receiverName,
    required RTCVideoRenderer localRenderer,
    required RTCVideoRenderer remoteRenderer,
    bool isVideo = true,
    void Function(String)? onStatus,
  }) async {
    final doc = _calls.doc();
    await _setupPeer(localRenderer, remoteRenderer, isVideo);
    _pc!.onIceCandidate = (c) => doc.collection('offerCandidates').add(c.toMap());
    final offer = await _pc!.createOffer();
    await _pc!.setLocalDescription(offer);
    await doc.set({
      'callId': doc.id,
      'callerId': callerId,
      'callerName': callerName,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'isVideo': isVideo,
      'status': 'ringing',
      'startedAt': Timestamp.now(),
      'offer': {'sdp': offer.sdp, 'type': offer.type},
    });
    _docSub = doc.snapshots().listen((s) async {
      final d = s.data();
      if (d == null) return;
      onStatus?.call((d['status'] ?? '') as String);
      if (d['answer'] != null && await _pc?.getRemoteDescription() == null) {
        await _pc?.setRemoteDescription(RTCSessionDescription(d['answer']['sdp'], d['answer']['type']));
      }
    });
    _listenIce(doc.collection('answerCandidates'));
    return doc.id;
  }

  Future<void> answerCall({
    required String callId,
    required RTCVideoRenderer localRenderer,
    required RTCVideoRenderer remoteRenderer,
    bool isVideo = true,
    void Function(String)? onStatus,
  }) async {
    final doc = _calls.doc(callId);
    await _setupPeer(localRenderer, remoteRenderer, isVideo);
    _pc!.onIceCandidate = (c) => doc.collection('answerCandidates').add(c.toMap());
    final offer = (await doc.get()).data()!['offer'];
    await _pc!.setRemoteDescription(RTCSessionDescription(offer['sdp'], offer['type']));
    final answer = await _pc!.createAnswer();
    await _pc!.setLocalDescription(answer);
    await doc.update({'status': 'accepted', 'answer': {'sdp': answer.sdp, 'type': answer.type}});
    _listenIce(doc.collection('offerCandidates'));
    _docSub = doc.snapshots().listen((s) => onStatus?.call((s.data()?['status'] ?? '') as String));
  }

  Future<void> rejectCall(String id) => _calls.doc(id).update({'status': 'rejected', 'endedAt': Timestamp.now()});

  Future<void> endCall(String? id) async {
    if (id != null) {
      try {
        await _calls.doc(id).update({'status': 'ended', 'endedAt': Timestamp.now()});
      } catch (_) {}
    }
    await disposeMedia();
  }

  void toggleMic(bool on) => _local?.getAudioTracks().forEach((t) => t.enabled = on);
  void toggleCamera(bool on) => _local?.getVideoTracks().forEach((t) => t.enabled = on);
  Future<void> switchCamera() async {
    final tracks = _local?.getVideoTracks() ?? [];
    if (tracks.isNotEmpty) await Helper.switchCamera(tracks.first);
  }

  Future<void> disposeMedia() async {
    await _docSub?.cancel();
    await _iceSub?.cancel();
    _docSub = _iceSub = null;
    _local?.getTracks().forEach((t) => t.stop());
    await _local?.dispose();
    await _pc?.close();
    _local = null;
    _pc = null;
  }
}
