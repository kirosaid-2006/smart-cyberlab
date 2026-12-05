import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../core/errors/app_failure.dart';
import '../core/utils/input_sanitizer.dart';
import '../models/chat_models.dart';
import 'storage_service.dart';

class ChatService {
  final FirebaseFirestore _firestore;
  final StorageService _storageService;
  final _uuid = const Uuid();

  ChatService({
    FirebaseFirestore? firestore,
    StorageService? storageService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storageService = storageService ?? StorageService();

  CollectionReference<Map<String, dynamic>> get _convs =>
      _firestore.collection('conversations');

  /// Ensures a shared SOC Study Room exists for group discussions.
  Future<ConversationModel> ensureGroupRoom(String currentUid) async {
    const roomId = 'soc_global_room';
    final docRef = _convs.doc(roomId);
    try {
      final snap = await docRef.get();
      if (!snap.exists) {
        final room = ConversationModel(
          id: roomId,
          title: 'SOC Analysts Group Room',
          type: 'group',
          participants: [currentUid],
          lastMessage: 'Welcome to the live SOC discussion channel!',
          lastMessageAt: DateTime.now(),
        );
        await docRef.set(room.toJson());
        return room;
      } else {
        await docRef.update({
          'participants': FieldValue.arrayUnion([currentUid]),
        });
        return ConversationModel.fromJson({...snap.data()!, 'id': snap.id});
      }
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<ConversationModel> getOrCreateDirectChat({
    required String myUid,
    required String myName,
    required String peerUid,
    required String peerName,
  }) async {
    final ids = [myUid, peerUid]..sort();
    final convId = 'dm_${ids[0]}_${ids[1]}';
    final ref = _convs.doc(convId);
    final snap = await ref.get();
    if (snap.exists) {
      return ConversationModel.fromJson({...snap.data()!, 'id': snap.id});
    }
    final conv = ConversationModel(
      id: convId,
      title: '$myName ↔ $peerName',
      type: 'direct',
      participants: ids,
      lastMessage: 'Direct encrypted channel opened.',
      lastMessageAt: DateTime.now(),
    );
    await ref.set(conv.toJson());
    return conv;
  }

  Stream<List<ConversationModel>> watchUserConversations(String uid) {
    return _convs
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => ConversationModel.fromJson({...d.data(), 'id': d.id}))
              .toList();
          list.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
          return list;
        });
  }

  Stream<List<ChatMessageModel>> watchMessages(String conversationId) {
    return _convs
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ChatMessageModel.fromJson({...d.data(), 'id': d.id}))
            .toList());
  }

  Future<void> sendTextMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String content,
  }) async {
    final clean = InputSanitizer.cleanText(content, maxLength: 1500);
    if (clean.isEmpty) return;

    final msgId = 'msg_${_uuid.v4().substring(0, 8)}';
    final msg = ChatMessageModel(
      id: msgId,
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      content: clean,
      type: 'text',
      createdAt: DateTime.now(),
      readBy: [senderId],
    );

    try {
      await _convs
          .doc(conversationId)
          .collection('messages')
          .doc(msgId)
          .set(msg.toJson());
      await _convs.doc(conversationId).update({
        'lastMessage': clean,
        'lastMessageAt': Timestamp.now(),
      });
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> sendImageMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required File file,
  }) async {
    try {
      final msgId = 'msg_${_uuid.v4().substring(0, 8)}';
      final media = await _storageService.uploadChatImage(
        file: file,
        conversationId: conversationId,
        fileName: '$msgId.jpg',
      );
      final msg = ChatMessageModel(
        id: msgId,
        conversationId: conversationId,
        senderId: senderId,
        senderName: senderName,
        content: '[Image Evidence]',
        type: 'image',
        attachmentUrl: media.downloadUrl,
        inlineImageBase64: media.compressedBase64Fallback,
        createdAt: DateTime.now(),
        readBy: [senderId],
      );
      await _convs
          .doc(conversationId)
          .collection('messages')
          .doc(msgId)
          .set(msg.toJson());
      await _convs.doc(conversationId).update({
        'lastMessage': '📷 Image shared',
        'lastMessageAt': Timestamp.now(),
      });
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Future<void> markMessagesRead({
    required String conversationId,
    required String currentUid,
    required List<ChatMessageModel> messages,
  }) async {
    for (final msg in messages) {
      if (msg.senderId != currentUid && !msg.readBy.contains(currentUid)) {
        await _convs
            .doc(conversationId)
            .collection('messages')
            .doc(msg.id)
            .update({
          'readBy': FieldValue.arrayUnion([currentUid]),
        });
      }
    }
  }
}
