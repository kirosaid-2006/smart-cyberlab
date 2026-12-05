class SecurityEvent {
  final String id;
  final DateTime timestamp;
  final String eventType;
  final String sourceIp;
  final String? destinationIp;
  final String? username;
  final String message;
  final bool isSuspicious;

  const SecurityEvent({
    required this.id,
    required this.timestamp,
    required this.eventType,
    required this.sourceIp,
    this.destinationIp,
    this.username,
    required this.message,
    this.isSuspicious = false,
  });

  factory SecurityEvent.fromJson(Map<String, dynamic> json) {
    return SecurityEvent(
      id: (json['id'] ?? '') as String,
      timestamp: DateTime.tryParse((json['timestamp'] ?? '') as String) ??
          DateTime.now(),
      eventType: (json['eventType'] ?? 'LOG') as String,
      sourceIp: (json['sourceIp'] ?? '0.0.0.0') as String,
      destinationIp: json['destinationIp'] as String?,
      username: json['username'] as String?,
      message: (json['message'] ?? '') as String,
      isSuspicious: (json['isSuspicious'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'eventType': eventType,
      'sourceIp': sourceIp,
      'destinationIp': destinationIp,
      'username': username,
      'message': message,
      'isSuspicious': isSuspicious,
    };
  }

  String toLogLine() {
    final timeStr = timestamp.toIso8601String().substring(11, 19);
    final userPart = username != null ? ' user=$username' : '';
    final dstPart = destinationIp != null ? ' dst=$destinationIp' : '';
    return '[$timeStr] $eventType src=$sourceIp$dstPart$userPart | $message';
  }
}
