import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/errors/app_failure.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/secure_key_service.dart';
import '../services/user_service.dart';

final firebaseReadyProvider = NotifierProvider<FirebaseReadyNotifier, bool>(
  FirebaseReadyNotifier.new,
);

class FirebaseReadyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void markReady(bool ready) => state = ready;
}

final secureKeyServiceProvider = Provider<SecureKeyService>((ref) {
  return SecureKeyService();
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

final userServiceProvider = Provider<UserService>((ref) {
  return UserService();
});

final authStateProvider = StreamProvider<User?>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  if (!ready) return Stream.value(null);
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentUserProfileProvider = StreamProvider<UserModel?>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  if (!ready) return Stream.value(null);
  final authUser = ref.watch(authStateProvider).value;
  if (authUser == null) return Stream.value(null);
  return ref.watch(userServiceProvider).watchUserProfile(authUser.uid);
});

class AuthActionState {
  final bool isLoading;
  final String? error;

  const AuthActionState({this.isLoading = false, this.error});
}

final authActionProvider =
    NotifierProvider<AuthActionNotifier, AuthActionState>(
  AuthActionNotifier.new,
);

class AuthActionNotifier extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(authServiceProvider).signIn(
            email: email,
            password: password,
          );
      state = const AuthActionState();
      return true;
    } catch (e) {
      state = AuthActionState(error: AppFailure.fromException(e).message);
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    state = const AuthActionState(isLoading: true);
    try {
      final cred = await ref.read(authServiceProvider).register(
            email: email,
            password: password,
            fullName: fullName,
          );
      final uid = cred.user?.uid;
      if (uid != null) {
        final profile = UserModel(
          uid: uid,
          fullName: fullName.trim(),
          email: email.trim(),
          role: role,
          createdAt: DateTime.now(),
        );
        await ref.read(userServiceProvider).createUserProfile(profile);
      }
      state = const AuthActionState();
      return true;
    } catch (e) {
      state = AuthActionState(error: AppFailure.fromException(e).message);
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(authServiceProvider).sendPasswordResetEmail(email);
      state = const AuthActionState();
      return true;
    } catch (e) {
      state = AuthActionState(error: AppFailure.fromException(e).message);
      return false;
    }
  }

  Future<void> signOut() async {
    final uid = ref.read(authServiceProvider).currentUser?.uid;
    if (uid != null) {
      try {
        await ref.read(userServiceProvider).updateProfile(
              uid: uid,
              isOnline: false,
            );
      } catch (_) {}
    }
    await ref.read(authServiceProvider).signOut();
  }

  void clearError() => state = const AuthActionState();
}
