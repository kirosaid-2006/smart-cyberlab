import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/call_model.dart';
import '../models/chat_models.dart';
import '../models/user_model.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';
import '../services/webrtc_service.dart';
import 'auth_provider.dart';

final chatServiceProvider = Provider<ChatService>((ref) => ChatService());

final webrtcServiceProvider = Provider<WebRtcService>((ref) => WebRtcService());

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final conversationsProvider = StreamProvider<List<ConversationModel>>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  final user = ref.watch(authStateProvider).value;
  if (!ready || user == null) return Stream.value(const []);
  return ref.watch(chatServiceProvider).watchUserConversations(user.uid);
});

final allAnalystsProvider = StreamProvider<List<UserModel>>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  if (!ready) return Stream.value(const []);
  return ref.watch(userServiceProvider).watchAllUsers();
});

final leaderboardProvider = StreamProvider<List<UserModel>>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  if (!ready) return Stream.value(const []);
  return ref.watch(userServiceProvider).watchLeaderboard();
});

final incomingCallProvider = StreamProvider<CallModel?>((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  final user = ref.watch(authStateProvider).value;
  if (!ready || user == null) return Stream.value(null);
  return ref.watch(webrtcServiceProvider).watchIncomingCall(user.uid);
});
