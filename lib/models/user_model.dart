import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  trainee,
  instructor;

  String get displayName =>
      this == UserRole.instructor ? 'Instructor' : 'SOC Trainee';

  static UserRole fromString(String? value) {
    if (value?.toLowerCase() == 'instructor') return UserRole.instructor;
    return UserRole.trainee;
  }
}

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String? photoUrl;
  final UserRole role;
  final DateTime createdAt;
  final int xp;
  final int level;
  final List<String> completedScenarios;
  final double averageScore;
  final int totalInvestigations;
  final List<String> badges;
  final String? fcmToken;
  final bool isOnline;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.photoUrl,
    this.role = UserRole.trainee,
    required this.createdAt,
    this.xp = 0,
    this.level = 1,
    this.completedScenarios = const [],
    this.averageScore = 0.0,
    this.totalInvestigations = 0,
    this.badges = const ['SOC Beginner'],
    this.fcmToken,
    this.isOnline = true,
  });

  bool get isInstructor => role == UserRole.instructor;

  /// Rank title derived from current XP/Level for gamification display.
  String get rankTitle {
    if (level >= 8) return 'Lead Threat Hunter';
    if (level >= 5) return 'Tier-2 SOC Analyst';
    if (level >= 3) return 'Incident Responder';
    if (level >= 2) return 'Alert Hunter';
    return 'SOC Beginner';
  }

  int get xpForNextLevel => level * 250;

  double get levelProgress {
    final prevThreshold = (level - 1) * 250;
    final span = 250;
    return ((xp - prevThreshold) / span).clamp(0.0, 1.0);
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['createdAt'];
    DateTime createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    return UserModel(
      uid: (json['uid'] ?? '') as String,
      fullName: (json['fullName'] ?? 'Analyst') as String,
      email: (json['email'] ?? '') as String,
      photoUrl: json['photoUrl'] as String?,
      role: UserRole.fromString(json['role'] as String?),
      createdAt: createdAt,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      completedScenarios: List<String>.from(json['completedScenarios'] ?? const []),
      averageScore: (json['averageScore'] as num?)?.toDouble() ?? 0.0,
      totalInvestigations: (json['totalInvestigations'] as num?)?.toInt() ?? 0,
      badges: List<String>.from(json['badges'] ?? const ['SOC Beginner']),
      fcmToken: json['fcmToken'] as String?,
      isOnline: (json['isOnline'] as bool?) ?? true,
    );
  }

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserModel.fromJson({...data, 'uid': doc.id});
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'photoUrl': photoUrl,
      'role': role.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'xp': xp,
      'level': level,
      'completedScenarios': completedScenarios,
      'averageScore': averageScore,
      'totalInvestigations': totalInvestigations,
      'badges': badges,
      'fcmToken': fcmToken,
      'isOnline': isOnline,
    };
  }

  UserModel copyWith({
    String? fullName,
    String? photoUrl,
    int? xp,
    int? level,
    List<String>? completedScenarios,
    double? averageScore,
    int? totalInvestigations,
    List<String>? badges,
    String? fcmToken,
    bool? isOnline,
  }) {
    return UserModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role,
      createdAt: createdAt,
      xp: xp ?? this.xp,
      level: level ?? this.level,
      completedScenarios: completedScenarios ?? this.completedScenarios,
      averageScore: averageScore ?? this.averageScore,
      totalInvestigations: totalInvestigations ?? this.totalInvestigations,
      badges: badges ?? this.badges,
      fcmToken: fcmToken ?? this.fcmToken,
      isOnline: isOnline ?? this.isOnline,
    );
  }
}
