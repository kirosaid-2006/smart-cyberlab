import 'package:cloud_firestore/cloud_firestore.dart';

class CallModel {
  final String callId;
  final String callerId;
  final String callerName;
  final String receiverId;
  final String receiverName;
  final String status; // 'ringing' | 'accepted' | 'rejected' | 'ended'
  final bool isVideo;
  final DateTime startedAt;
  final DateTime? endedAt;

  const CallModel({
    required this.callId,
    required this.callerId,
    required this.callerName,
    required this.receiverId,
    required this.receiverName,
    required this.status,
    this.isVideo = true,
    required this.startedAt,
    this.endedAt,
  });

  factory CallModel.fromJson(Map<String, dynamic> json) {
    final rawStart = json['startedAt'];
    final rawEnd = json['endedAt'];
    return CallModel(
      callId: (json['callId'] ?? '') as String,
      callerId: (json['callerId'] ?? '') as String,
      callerName: (json['callerName'] ?? 'Analyst') as String,
      receiverId: (json['receiverId'] ?? '') as String,
      receiverName: (json['receiverName'] ?? 'Analyst') as String,
      status: (json['status'] ?? 'ringing') as String,
      isVideo: (json['isVideo'] as bool?) ?? true,
      startedAt: rawStart is Timestamp ? rawStart.toDate() : DateTime.now(),
      endedAt: rawEnd is Timestamp ? rawEnd.toDate() : null,
    );
  }
}
