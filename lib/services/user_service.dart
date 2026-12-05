import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/errors/app_failure.dart';
import '../models/user_model.dart';

class UserService {
  final FirebaseFirestore _firestore;

  UserService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Future<void> createUserProfile(UserModel user) async {
    try {
      await _users.doc(user.uid).set(user.toJson());
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Stream<UserModel?> watchUserProfile(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _users.doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  /// Updates only safe editable profile fields (never role or raw arbitrary XP).
  Future<void> updateProfile({
    required String uid,
    String? fullName,
    String? photoUrl,
    String? fcmToken,
    bool? isOnline,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (fullName != null) updates['fullName'] = fullName.trim();
      if (photoUrl != null) updates['photoUrl'] = photoUrl;
      if (fcmToken != null) updates['fcmToken'] = fcmToken;
      if (isOnline != null) updates['isOnline'] = isOnline;
      if (updates.isNotEmpty) {
        await _users.doc(uid).update(updates);
      }
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  /// Updates progression after completing a verified investigation.
  Future<void> recordScenarioCompletion({
    required String uid,
    required String scenarioId,
    required int earnedXp,
    required double investigationScore,
    List<String> newBadges = const [],
  }) async {
    try {
      await _firestore.runTransaction((tx) async {
        final ref = _users.doc(uid);
        final snap = await tx.get(ref);
        if (!snap.exists) return;

        final user = UserModel.fromFirestore(snap);
        final updatedXp = user.xp + earnedXp;
        final updatedLevel = (updatedXp ~/ 250) + 1;
        final completed = {...user.completedScenarios, scenarioId}.toList();
        final totalInv = user.totalInvestigations + 1;
        final newAvg =
            ((user.averageScore * user.totalInvestigations) + investigationScore) /
                totalInv;
        final mergedBadges = {...user.badges, ...newBadges}.toList();

        tx.update(ref, {
          'xp': updatedXp,
          'level': updatedLevel,
          'completedScenarios': completed,
          'totalInvestigations': totalInv,
          'averageScore': double.parse(newAvg.toStringAsFixed(1)),
          'badges': mergedBadges,
        });
      });
    } catch (e) {
      throw AppFailure.fromException(e);
    }
  }

  Stream<List<UserModel>> watchLeaderboard({int limit = 25}) {
    return _users
        .orderBy('xp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(UserModel.fromFirestore).toList());
  }

  Stream<List<UserModel>> watchAllUsers() {
    return _users
        .orderBy('fullName')
        .snapshots()
        .map((snap) => snap.docs.map(UserModel.fromFirestore).toList());
  }
}
