import 'package:cloud_firestore/cloud_firestore.dart';

class ConversationModel {
  final String id;
  final String title;
  final String type; // 'direct' | 'group'
  final List<String> participants;
  final String lastMessage;
  final DateTime lastMessageAt;

  const ConversationModel({
    required this.id,
    required this.title,
    required this.type,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageAt,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    final raw = json['lastMessageAt'];
    final dt = raw is Timestamp
        ? raw.toDate()
        : DateTime.tryParse(raw?.toString() ?? '') ?? DateTime.now();

    return ConversationModel(
      id: (json['conversationId'] ?? json['id'] ?? '') as String,
      title: (json['title'] ?? 'SOC Room') as String,
      type: (json['type'] ?? 'direct') as String,
      participants: List<String>.from(json['participants'] ?? const []),
      lastMessage: (json['lastMessage'] ?? '') as String,
      lastMessageAt: dt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'conversationId': id,
      'title': title,
      'type': type,
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageAt': Timestamp.fromDate(lastMessageAt),
    };
  }
}

class ChatMessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String content;
  final String type; // 'text' | 'image'
  final String? attachmentUrl;
  final String? inlineImageBase64;
  final DateTime createdAt;
  final List<String> readBy;

  const ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.content,
    this.type = 'text',
    this.attachmentUrl,
    this.inlineImageBase64,
    required this.createdAt,
    this.readBy = const [],
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final raw = json['createdAt'];
    final dt = raw is Timestamp
        ? raw.toDate()
        : DateTime.tryParse(raw?.toString() ?? '') ?? DateTime.now();

    return ChatMessageModel(
      id: (json['messageId'] ?? json['id'] ?? '') as String,
      conversationId: (json['conversationId'] ?? '') as String,
      senderId: (json['senderId'] ?? '') as String,
      senderName: (json['senderName'] ?? 'Analyst') as String,
      content: (json['content'] ?? '') as String,
      type: (json['type'] ?? 'text') as String,
      attachmentUrl: json['attachmentUrl'] as String?,
      inlineImageBase64: json['inlineImageBase64'] as String?,
      createdAt: dt,
      readBy: List<String>.from(json['readBy'] ?? const []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'messageId': id,
      'conversationId': conversationId,
      'senderId': senderId,
      'senderName': senderName,
      'content': content,
      'type': type,
      'attachmentUrl': attachmentUrl,
      'inlineImageBase64': inlineImageBase64,
      'createdAt': Timestamp.fromDate(createdAt),
      'readBy': readBy,
    };
  }
}
