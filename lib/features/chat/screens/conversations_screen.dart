import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/call_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/comms_provider.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';

class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  bool _openingGroup = false;

  Future<void> _openGroupRoom() async {
    final uid = ref.read(currentUserProfileProvider).value?.uid ??
        ref.read(authStateProvider).value?.uid;
    if (uid == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in first to join SOC chat.')),
        );
      }
      return;
    }

    setState(() => _openingGroup = true);
    try {
      final room = await ref.read(chatServiceProvider).ensureGroupRoom(uid);
      if (mounted) {
        context.push('/chat-room', extra: room);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open Group Room: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _openingGroup = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProfileProvider).value;
    final authUid = ref.watch(authStateProvider).value?.uid;
    final myUid = me?.uid ?? authUid;
    final myName =
        me?.fullName ?? ref.watch(authStateProvider).value?.displayName ?? 'Analyst';

    final convsAsync = ref.watch(conversationsProvider);
    final analystsAsync = ref.watch(allAnalystsProvider);
    final incomingCall = ref.watch(incomingCallProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('SOC Comms & Calls')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (incomingCall != null) ...[
            _IncomingCallBanner(call: incomingCall),
            const SizedBox(height: 14),
          ],
          CyberCard(
            borderColor: AppColors.lime.withValues(alpha: 0.45),
            onTap: _openingGroup ? null : _openGroupRoom,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.lime.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: _openingGroup
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.lime,
                          ),
                        )
                      : const Icon(Icons.groups_rounded, color: AppColors.lime),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SOC Analysts Group Room',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tap to join live threat discussions with trainees & instructors',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.lime),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Team & Analysts (Direct Chat / Video Call)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          analystsAsync.when(
            loading: () => const CyberLoadingView(message: 'Loading analysts...'),
            error: (e, _) => CyberErrorRetryView(
              message: e.toString(),
              onRetry: () => ref.invalidate(allAnalystsProvider),
            ),
            data: (users) {
              final peers = users.where((u) => u.uid != myUid).toList();
              if (peers.isEmpty) {
                return const CyberEmptyView(
                  icon: Icons.people_outline_rounded,
                  title: 'No Other Analysts Yet',
                  subtitle:
                      'Register a second account on your second phone to test 1-on-1 chat and WebRTC video calls.',
                );
              }
              return Column(
                children: peers.map((peer) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: CyberCard(
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.navSurface,
                                child: Text(
                                  peer.fullName.isNotEmpty
                                      ? peer.fullName[0].toUpperCase()
                                      : 'A',
                                  style: const TextStyle(
                                    color: AppColors.lime,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: peer.isOnline
                                        ? AppColors.lime
                                        : AppColors.textSecondary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.cardSurface,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  peer.fullName,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  '${peer.role.displayName} • LVL ${peer.level}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: AppColors.lime,
                            ),
                            tooltip: 'Message',
                            onPressed: myUid == null
                                ? null
                                : () async {
                                    try {
                                      final conv = await ref
                                          .read(chatServiceProvider)
                                          .getOrCreateDirectChat(
                                            myUid: myUid,
                                            myName: myName,
                                            peerUid: peer.uid,
                                            peerName: peer.fullName,
                                          );
                                      if (context.mounted) {
                                        context.push('/chat-room', extra: conv);
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(content: Text(e.toString())),
                                        );
                                      }
                                    }
                                  },
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.videocam_rounded,
                              color: AppColors.info,
                            ),
                            tooltip: 'Video Call',
                            onPressed: myUid == null
                                ? null
                                : () => context.push(
                                      '/video-call',
                                      extra: {
                                        'mode': 'outgoing',
                                        'peerUid': peer.uid,
                                        'peerName': peer.fullName,
                                        'isVideo': true,
                                      },
                                    ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 14),
          Text(
            'Recent Conversations',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          convsAsync.when(
            loading: () => const SizedBox(),
            error: (_, _) => const SizedBox(),
            data: (convs) {
              if (convs.isEmpty) {
                return Text(
                  'No active threads yet. Start a conversation above.',
                  style: Theme.of(context).textTheme.bodyMedium,
                );
              }
              return Column(
                children: convs.map((c) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: CyberCard(
                      onTap: () => context.push('/chat-room', extra: c),
                      child: Row(
                        children: [
                          Icon(
                            c.type == 'group'
                                ? Icons.groups_rounded
                                : Icons.lock_outline_rounded,
                            color: AppColors.lime,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.title,
                                  style: Theme.of(context).textTheme.titleMedium,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  c.lastMessage,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(
                            label: c.type.toUpperCase(),
                            color: AppColors.info,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _IncomingCallBanner extends ConsumerWidget {
  final CallModel call;

  const _IncomingCallBanner({required this.call});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CyberCard(
      borderColor: AppColors.lime,
      backgroundColor: AppColors.navSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.ring_volume_rounded, color: AppColors.lime),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Incoming Video Call from ${call.callerName}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CyberButton(
                  label: 'Decline',
                  color: AppColors.thmRed,
                  onPressed: () =>
                      ref.read(webrtcServiceProvider).rejectCall(call.callId),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CyberButton(
                  label: 'Accept',
                  icon: Icons.videocam_rounded,
                  onPressed: () => context.push(
                    '/video-call',
                    extra: {
                      'mode': 'incoming',
                      'callId': call.callId,
                      'peerName': call.callerName,
                      'isVideo': call.isVideo,
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
