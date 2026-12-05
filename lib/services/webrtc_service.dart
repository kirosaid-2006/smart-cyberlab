import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../models/call_model.dart';

/// Handles real peer-to-peer WebRTC media and Firestore SDP/ICE signaling.
class WebRtcService {
  final FirebaseFirestore _firestore;

  WebRtcService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static const Map<String, dynamic> _iceConfig = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ],
  };

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  StreamSubscription? _callDocSub;
  StreamSubscription? _iceSub;

  CollectionReference<Map<String, dynamic>> get _calls =>
      _firestore.collection('calls');

  Stream<CallModel?> watchIncomingCall(String myUid) {
    return _calls
        .where('receiverId', isEqualTo: myUid)
        .where('status', isEqualTo: 'ringing')
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      final d = snap.docs.first;
      return CallModel.fromJson({...d.data(), 'callId': d.id});
    });
  }

  Future<MediaStream> openLocalMedia({
    required RTCVideoRenderer localRenderer,
    bool isVideo = true,
  }) async {
    final stream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': isVideo ? {'facingMode': 'user'} : false,
    });
    _localStream = stream;
    localRenderer.srcObject = stream;
    return stream;
  }

  Future<String> startCall({
    required String callerId,
    required String callerName,
    required String receiverId,
    required String receiverName,
    required RTCVideoRenderer localRenderer,
    required RTCVideoRenderer remoteRenderer,
    bool isVideo = true,
    void Function(String status)? onRemoteStatusChanged,
  }) async {
    final callDoc = _calls.doc();
    final offerCandidates = callDoc.collection('offerCandidates');
    final answerCandidates = callDoc.collection('answerCandidates');

    await openLocalMedia(localRenderer: localRenderer, isVideo: isVideo);
    _peerConnection = await createPeerConnection(_iceConfig);

    for (final track in _localStream!.getTracks()) {
      await _peerConnection!.addTrack(track, _localStream!);
    }

    _peerConnection!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        remoteRenderer.srcObject = event.streams.first;
      }
    };

    _peerConnection!.onIceCandidate = (candidate) {
      offerCandidates.add(candidate.toMap());
    };

    final offer = await _peerConnection!.createOffer();
    await _peerConnection!.setLocalDescription(offer);

    await callDoc.set({
      'callId': callDoc.id,
      'callerId': callerId,
      'callerName': callerName,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'isVideo': isVideo,
      'status': 'ringing',
      'startedAt': Timestamp.now(),
      'offer': {'sdp': offer.sdp, 'type': offer.type},
    });

    _callDocSub = callDoc.snapshots().listen((snap) async {
      final data = snap.data();
      if (data == null) return;
      final status = (data['status'] ?? '') as String;
      onRemoteStatusChanged?.call(status);

      final answer = data['answer'];
      if (answer != null &&
          await _peerConnection?.getRemoteDescription() == null) {
        await _peerConnection?.setRemoteDescription(
          RTCSessionDescription(answer['sdp'], answer['type']),
        );
      }
    });

    _iceSub = answerCandidates.snapshots().listen((snap) {
      for (final change in snap.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final d = change.doc.data()!;
          _peerConnection?.addCandidate(
            RTCIceCandidate(d['candidate'], d['sdpMid'], d['sdpMLineIndex']),
          );
        }
      }
    });

    return callDoc.id;
  }

  Future<void> answerCall({
    required String callId,
    required RTCVideoRenderer localRenderer,
    required RTCVideoRenderer remoteRenderer,
    bool isVideo = true,
    void Function(String status)? onRemoteStatusChanged,
  }) async {
    final callDoc = _calls.doc(callId);
    final offerCandidates = callDoc.collection('offerCandidates');
    final answerCandidates = callDoc.collection('answerCandidates');

    await openLocalMedia(localRenderer: localRenderer, isVideo: isVideo);
    _peerConnection = await createPeerConnection(_iceConfig);

    for (final track in _localStream!.getTracks()) {
      await _peerConnection!.addTrack(track, _localStream!);
    }

    _peerConnection!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        remoteRenderer.srcObject = event.streams.first;
      }
    };

    _peerConnection!.onIceCandidate = (candidate) {
      answerCandidates.add(candidate.toMap());
    };

    final snap = await callDoc.get();
    final data = snap.data()!;
    final offer = data['offer'];
    await _peerConnection!.setRemoteDescription(
      RTCSessionDescription(offer['sdp'], offer['type']),
    );

    final answer = await _peerConnection!.createAnswer();
    await _peerConnection!.setLocalDescription(answer);

    await callDoc.update({
      'status': 'accepted',
      'answer': {'sdp': answer.sdp, 'type': answer.type},
    });

    _iceSub = offerCandidates.snapshots().listen((snap) {
      for (final change in snap.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final d = change.doc.data()!;
          _peerConnection?.addCandidate(
            RTCIceCandidate(d['candidate'], d['sdpMid'], d['sdpMLineIndex']),
          );
        }
      }
    });

    _callDocSub = callDoc.snapshots().listen((s) {
      final status = (s.data()?['status'] ?? '') as String;
      onRemoteStatusChanged?.call(status);
    });
  }

  Future<void> rejectCall(String callId) async {
    await _calls.doc(callId).update({
      'status': 'rejected',
      'endedAt': Timestamp.now(),
    });
  }

  Future<void> endCall(String? callId) async {
    if (callId != null) {
      try {
        await _calls.doc(callId).update({
          'status': 'ended',
          'endedAt': Timestamp.now(),
        });
      } catch (_) {}
    }
    await disposeMedia();
  }

  void toggleMic(bool enabled) {
    _localStream?.getAudioTracks().forEach((t) => t.enabled = enabled);
  }

  void toggleCamera(bool enabled) {
    _localStream?.getVideoTracks().forEach((t) => t.enabled = enabled);
  }

  Future<void> switchCamera() async {
    final videoTracks = _localStream?.getVideoTracks() ?? [];
    if (videoTracks.isNotEmpty) {
      await Helper.switchCamera(videoTracks.first);
    }
  }

  Future<void> disposeMedia() async {
    await _callDocSub?.cancel();
    await _iceSub?.cancel();
    _callDocSub = null;
    _iceSub = null;
    _localStream?.getTracks().forEach((t) => t.stop());
    await _localStream?.dispose();
    await _peerConnection?.close();
    _localStream = null;
    _peerConnection = null;
  }
}
