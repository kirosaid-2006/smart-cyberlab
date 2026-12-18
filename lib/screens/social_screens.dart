import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/app_models.dart';
import '../providers.dart';
import '../widgets/app_core.dart';
import '../widgets/ui_widgets.dart';

class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});
  @override
  ConsumerState<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  bool _openingGroup = false;

  Future<void> _openGroupRoom() async {
    final uid = ref.read(currentUserProfileProvider).value?.uid ?? ref.read(authStateProvider).value?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in first.')));
      return;
    }
    setState(() => _openingGroup = true);
    try {
      final room = await ref.read(chatServiceProvider).ensureGroupRoom(uid);
      if (mounted) context.push('/chat-room', extra: room);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open Group Room: $e')));
    } finally {
      if (mounted) setState(() => _openingGroup = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider).value;
    final auth = ref.watch(authStateProvider).value;
    final myUid = profile?.uid ?? auth?.uid;
    final myName = profile?.fullName ?? auth?.displayName ?? 'Analyst';
    final convs = ref.watch(conversationsProvider).value ?? [];
    final analysts = ref.watch(allAnalystsProvider);
    final call = ref.watch(incomingCallProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('SOC Comms & Calls')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (call != null) ...[
          CyberCard(
            borderColor: AppColors.lime,
            backgroundColor: AppColors.navSurface,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [const Icon(Icons.ring_volume_rounded, color: AppColors.lime), const SizedBox(width: 8), Expanded(child: Text('Incoming Video Call from ${call.callerName}', style: Theme.of(context).textTheme.titleMedium))]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: CyberButton(label: 'Decline', color: AppColors.thmRed, onPressed: () => ref.read(webrtcServiceProvider).rejectCall(call.callId))),
                const SizedBox(width: 10),
                Expanded(child: CyberButton(label: 'Accept', icon: Icons.videocam_rounded, onPressed: () => context.push('/video-call', extra: {'mode': 'incoming', 'callId': call.callId, 'peerName': call.callerName, 'isVideo': call.isVideo}))),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
        ],
        CyberCard(
          borderColor: AppColors.lime.withValues(alpha: 0.45),
          onTap: _openingGroup ? null : _openGroupRoom,
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.lime.withValues(alpha: 0.14), shape: BoxShape.circle),
              child: _openingGroup
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.lime))
                  : const Icon(Icons.groups_rounded, color: AppColors.lime),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('SOC Analysts Group Room', style: Theme.of(context).textTheme.titleMedium),
                Text('Join live threat discussions with trainees & instructors', style: Theme.of(context).textTheme.bodyMedium),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lime),
          ]),
        ),
        const SizedBox(height: 18),
        Text('Team & Analysts (Direct Chat / Video Call)', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        analysts.when(
          loading: () => const CyberLoadingView(message: 'Loading analysts...'),
          error: (e, _) => CyberErrorRetryView(message: e.toString(), onRetry: () => ref.invalidate(allAnalystsProvider)),
          data: (users) {
            final peers = users.where((u) => u.uid != myUid).toList();
            if (peers.isEmpty) {
              return const CyberEmptyView(icon: Icons.people_outline_rounded, title: 'No Other Analysts Yet', subtitle: 'Register on a second phone for 1-on-1 chat and WebRTC calls.');
            }
            return Column(
              children: peers
                  .map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: CyberCard(
                          child: Row(children: [
                            Stack(children: [
                              CircleAvatar(backgroundColor: AppColors.navSurface, child: Text(p.fullName.isNotEmpty ? p.fullName[0].toUpperCase() : 'A', style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700))),
                              Positioned(right: 0, bottom: 0, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: p.isOnline ? AppColors.lime : AppColors.textSecondary, shape: BoxShape.circle, border: Border.all(color: AppColors.cardSurface, width: 2)))),
                            ]),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(p.fullName, style: Theme.of(context).textTheme.titleMedium),
                                Text('${p.role.displayName} • LVL ${p.level}', style: Theme.of(context).textTheme.bodyMedium),
                              ]),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.lime),
                              onPressed: myUid == null
                                  ? null
                                  : () async {
                                      try {
                                        final conv = await ref.read(chatServiceProvider).getOrCreateDirectChat(myUid, myName, p.uid, p.fullName);
                                        if (context.mounted) context.push('/chat-room', extra: conv);
                                      } catch (e) {
                                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                                      }
                                    },
                            ),
                            IconButton(
                              icon: const Icon(Icons.videocam_rounded, color: AppColors.info),
                              onPressed: myUid == null ? null : () => context.push('/video-call', extra: {'mode': 'outgoing', 'peerUid': p.uid, 'peerName': p.fullName, 'isVideo': true}),
                            ),
                          ]),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 14),
        Text('Recent Conversations', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (convs.isEmpty)
          Text('No active threads yet.', style: Theme.of(context).textTheme.bodyMedium)
        else
          ...convs.map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CyberCard(
                  onTap: () => context.push('/chat-room', extra: c),
                  child: Row(children: [
                    Icon(c.type == 'group' ? Icons.groups_rounded : Icons.lock_outline_rounded, color: AppColors.lime),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c.title, style: Theme.of(context).textTheme.titleMedium, overflow: TextOverflow.ellipsis),
                        Text(c.lastMessage, style: Theme.of(context).textTheme.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ]),
                    ),
                    StatusBadge(label: c.type.toUpperCase(), color: AppColors.info),
                  ]),
                ),
              )),
      ]),
    );
  }
}

class ChatRoomScreen extends ConsumerStatefulWidget {
  final ConversationModel conversation;
  const ChatRoomScreen({super.key, required this.conversation});
  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _msg = TextEditingController();
  final _picker = ImagePicker();
  bool _sendingImg = false;

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  ({String? uid, String name}) _identity() {
    final p = ref.read(currentUserProfileProvider).value;
    final a = ref.read(authStateProvider).value;
    return (uid: p?.uid ?? a?.uid, name: p?.fullName ?? a?.displayName ?? 'Analyst');
  }

  Future<void> _sendText() async {
    final id = _identity();
    if (id.uid == null || _msg.text.trim().isEmpty) return;
    final text = _msg.text;
    _msg.clear();
    try {
      await ref.read(chatServiceProvider).sendTextMessage(widget.conversation.id, id.uid!, id.name, text);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _sendImage() async {
    final id = _identity();
    if (id.uid == null) return;
    final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 900, imageQuality: 65);
    if (picked == null) return;
    setState(() => _sendingImg = true);
    try {
      await ref.read(chatServiceProvider).sendImageMessage(widget.conversation.id, id.uid!, id.name, File(picked.path));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _sendingImg = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = ref.watch(currentUserProfileProvider).value?.uid ?? ref.watch(authStateProvider).value?.uid;
    return Scaffold(
      appBar: AppBar(title: Text(widget.conversation.title)),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<List<ChatMessageModel>>(
            stream: ref.watch(chatServiceProvider).watchMessages(widget.conversation.id),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting && !snap.hasData) return const CyberLoadingView(message: 'Syncing messages...');
              if (snap.hasError) return CyberErrorRetryView(message: snap.error.toString(), onRetry: () => setState(() {}));
              final msgs = snap.data ?? [];
              if (myUid != null && msgs.isNotEmpty) {
                ref.read(chatServiceProvider).markMessagesRead(widget.conversation.id, myUid, msgs);
              }
              if (msgs.isEmpty) return const CyberEmptyView(icon: Icons.chat_outlined, title: 'Start the Discussion', subtitle: 'Send a message or share threat screenshots.');
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: msgs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final m = msgs[i];
                  final mine = m.senderId == myUid;
                  final read = m.readBy.length > 1;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: mine ? AppColors.lime.withValues(alpha: 0.14) : AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: mine ? AppColors.lime.withValues(alpha: 0.45) : AppColors.border),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (!mine) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(m.senderName, style: const TextStyle(color: AppColors.lime, fontSize: 11.5, fontWeight: FontWeight.w700))),
                        if (m.type == 'image') ...[
                          if (m.attachmentUrl != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(m.attachmentUrl!, height: 180, fit: BoxFit.cover))
                          else if (m.inlineImageBase64 != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(base64Decode(m.inlineImageBase64!), height: 180, fit: BoxFit.cover)),
                          const SizedBox(height: 4),
                        ],
                        Text(m.content, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                        const SizedBox(height: 4),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(DateFormat('HH:mm').format(m.createdAt), style: const TextStyle(color: AppColors.textSecondary, fontSize: 10.5)),
                          if (mine) ...[const SizedBox(width: 4), Icon(read ? Icons.done_all_rounded : Icons.done_rounded, size: 14, color: read ? AppColors.lime : AppColors.textSecondary)],
                        ]),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (_sendingImg) const LinearProgressIndicator(color: AppColors.lime, backgroundColor: AppColors.navSurface),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              IconButton(icon: const Icon(Icons.image_outlined, color: AppColors.lime), onPressed: _sendingImg ? null : _sendImage),
              Expanded(child: TextField(controller: _msg, onSubmitted: (_) => _sendText(), decoration: const InputDecoration(hintText: 'Type message...'))),
              const SizedBox(width: 8),
              IconButton.filled(style: IconButton.styleFrom(backgroundColor: AppColors.lime, foregroundColor: AppColors.background), onPressed: _sendText, icon: const Icon(Icons.send_rounded)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class VideoCallScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> params;
  const VideoCallScreen({super.key, required this.params});
  @override
  ConsumerState<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends ConsumerState<VideoCallScreen> {
  final _local = RTCVideoRenderer();
  final _remote = RTCVideoRenderer();
  String? _callId;
  String _status = 'Initializing WebRTC...';
  bool _mic = true, _cam = true, _ended = false;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  Future<void> _connect() async {
    await _local.initialize();
    await _remote.initialize();
    final perms = await [Permission.camera, Permission.microphone].request();
    if (perms[Permission.camera]?.isGranted != true || perms[Permission.microphone]?.isGranted != true) {
      if (mounted) setState(() => _status = 'Camera & Microphone permissions denied.');
      return;
    }
    final rtc = ref.read(webrtcServiceProvider);
    final me = ref.read(currentUserProfileProvider).value;
    final isVideo = widget.params['isVideo'] as bool? ?? true;
    try {
      if ((widget.params['mode'] ?? 'outgoing') == 'outgoing') {
        if (mounted) setState(() => _status = 'Calling ${widget.params['peerName']}...');
        _callId = await rtc.startCall(
          callerId: me?.uid ?? 'caller',
          callerName: me?.fullName ?? 'Analyst',
          receiverId: widget.params['peerUid'] as String,
          receiverName: widget.params['peerName'] as String,
          localRenderer: _local,
          remoteRenderer: _remote,
          isVideo: isVideo,
          onStatus: _onStatus,
        );
      } else {
        _callId = widget.params['callId'] as String;
        await rtc.answerCall(callId: _callId!, localRenderer: _local, remoteRenderer: _remote, isVideo: isVideo, onStatus: _onStatus);
        if (mounted) setState(() => _status = 'Connected');
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Call failed: $e');
    }
  }

  void _onStatus(String s) {
    if (!mounted) return;
    if (s == 'accepted') setState(() => _status = 'Connected');
    if (s == 'rejected' || s == 'ended') _hangUp();
  }

  Future<void> _hangUp() async {
    if (_ended) return;
    _ended = true;
    await ref.read(webrtcServiceProvider).endCall(_callId);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    ref.read(webrtcServiceProvider).disposeMedia();
    _local.dispose();
    _remote.dispose();
    super.dispose();
  }

  Widget _ctrl(IconData icon, Color bg, VoidCallback onTap) =>
      CircleAvatar(radius: 28, backgroundColor: bg, child: IconButton(icon: Icon(icon, color: AppColors.textPrimary), onPressed: onTap));

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Stack(children: [
            Positioned.fill(child: RTCVideoView(_remote, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)),
            Positioned(
              top: 16, left: 16, right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(color: AppColors.background.withValues(alpha: 0.78), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                child: Column(children: [
                  Text('${widget.params['peerName'] ?? 'Analyst'}', style: Theme.of(context).textTheme.titleLarge),
                  Text(_status, style: const TextStyle(color: AppColors.lime, fontSize: 12.5, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
            Positioned(
              right: 16, bottom: 110, width: 115, height: 160,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(color: AppColors.cardSurface, border: Border.all(color: AppColors.lime, width: 1.5), borderRadius: BorderRadius.circular(14)),
                  child: RTCVideoView(_local, mirror: true, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
                ),
              ),
            ),
            Positioned(
              left: 20, right: 20, bottom: 24,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _ctrl(_mic ? Icons.mic_rounded : Icons.mic_off_rounded, _mic ? AppColors.navSurface : AppColors.warning, () { setState(() => _mic = !_mic); ref.read(webrtcServiceProvider).toggleMic(_mic); }),
                _ctrl(_cam ? Icons.videocam_rounded : Icons.videocam_off_rounded, _cam ? AppColors.navSurface : AppColors.warning, () { setState(() => _cam = !_cam); ref.read(webrtcServiceProvider).toggleCamera(_cam); }),
                _ctrl(Icons.cameraswitch_rounded, AppColors.navSurface, () => ref.read(webrtcServiceProvider).switchCamera()),
                _ctrl(Icons.call_end_rounded, AppColors.thmRed, _hangUp),
              ]),
            ),
          ]),
        ),
      );
}

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('SOC Leaderboard')),
        body: ref.watch(leaderboardProvider).when(
              loading: () => const CyberLoadingView(message: 'Loading rankings...'),
              error: (e, _) => CyberErrorRetryView(message: e.toString(), onRetry: () => ref.invalidate(leaderboardProvider)),
              data: (users) => users.isEmpty
                  ? const CyberEmptyView(icon: Icons.emoji_events_outlined, title: 'No Rankings Yet', subtitle: 'Complete SOC labs to earn XP.')
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: users.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final u = users[i];
                        final top = i == 0;
                        return CyberCard(
                          borderColor: top ? AppColors.lime : AppColors.border,
                          child: Row(children: [
                            CircleAvatar(backgroundColor: top ? AppColors.lime : AppColors.navSurface, child: Text('#${i + 1}', style: TextStyle(color: top ? AppColors.background : AppColors.textPrimary, fontWeight: FontWeight.w800))),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(u.fullName, style: Theme.of(context).textTheme.titleMedium),
                              Text('LVL ${u.level} • ${u.completedScenarios.length} Labs • ${u.averageScore.toStringAsFixed(0)}% Avg', style: Theme.of(context).textTheme.bodyMedium),
                            ])),
                            StatusBadge(label: '${u.xp} XP', color: top ? AppColors.lime : AppColors.info),
                          ]),
                        );
                      },
                    ),
            ),
      );
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Widget _stat(BuildContext context, String label, String val, IconData icon) => Expanded(
        child: CyberCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(children: [
            Icon(icon, color: AppColors.lime, size: 22),
            const SizedBox(height: 4),
            Text(val, style: Theme.of(context).textTheme.titleLarge),
            Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Analyst Profile'), actions: [IconButton(icon: const Icon(Icons.settings_outlined), onPressed: () => context.push('/settings'))]),
      body: ref.watch(currentUserProfileProvider).when(
            loading: () => const CyberLoadingView(message: 'Loading profile...'),
            error: (e, _) => CyberErrorRetryView(message: e.toString(), onRetry: () => ref.invalidate(currentUserProfileProvider)),
            data: (u) {
              if (u == null) return CyberEmptyView(icon: Icons.person_off_outlined, title: 'No Profile Loaded', subtitle: 'Sign in to view your SOC stats.', actionLabel: 'Settings', onAction: () => context.push('/settings'));
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  CyberCard(
                    borderColor: AppColors.lime.withValues(alpha: 0.4),
                    child: Column(children: [
                      CircleAvatar(radius: 34, backgroundColor: AppColors.navSurface, child: Text(u.fullName.isNotEmpty ? u.fullName[0].toUpperCase() : 'A', style: const TextStyle(color: AppColors.lime, fontSize: 26, fontWeight: FontWeight.w800))),
                      const SizedBox(height: 10),
                      Text(u.fullName, style: Theme.of(context).textTheme.headlineMedium),
                      Text(u.email, style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                        StatusBadge(label: u.role.displayName.toUpperCase(), color: u.isInstructor ? AppColors.warning : AppColors.lime, icon: u.isInstructor ? Icons.admin_panel_settings : Icons.security),
                        StatusBadge(label: 'LVL ${u.level} • ${u.rankTitle}', color: AppColors.info),
                      ]),
                      const SizedBox(height: 14),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('XP (${u.xp})', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                        Text('Next: ${u.xpForNextLevel} XP', style: const TextStyle(fontSize: 12.5, color: AppColors.lime, fontWeight: FontWeight.w700)),
                      ]),
                      const SizedBox(height: 6),
                      ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: u.levelProgress, minHeight: 8, backgroundColor: AppColors.navSurface, color: AppColors.lime)),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    _stat(context, 'Scenarios', '${u.completedScenarios.length}', Icons.flag_rounded),
                    const SizedBox(width: 10),
                    _stat(context, 'Investigations', '${u.totalInvestigations}', Icons.manage_search_rounded),
                    const SizedBox(width: 10),
                    _stat(context, 'Avg Score', '${u.averageScore.toStringAsFixed(0)}%', Icons.track_changes_rounded),
                  ]),
                  const SizedBox(height: 12),
                  CyberCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Unlocked Badges', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 8, children: u.badges.map((b) => StatusBadge(label: b, color: AppColors.lime, icon: Icons.workspace_premium_rounded)).toList()),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  if (auth != null && !auth.emailVerified)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: CyberCard(
                        borderColor: AppColors.warning,
                        child: Row(children: [
                          const Icon(Icons.mark_email_unread_outlined, color: AppColors.warning),
                          const SizedBox(width: 8),
                          const Expanded(child: Text('Email unverified (optional for lab demo).', style: TextStyle(fontSize: 12.5))),
                          TextButton(
                            onPressed: () async {
                              await ref.read(authServiceProvider).sendEmailVerification();
                              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Verification email sent!')));
                            },
                            child: const Text('Verify'),
                          ),
                        ]),
                      ),
                    ),
                  if (u.isInstructor) ...[CyberButton(label: 'Open Instructor Console', icon: Icons.admin_panel_settings_rounded, onPressed: () => context.push('/instructor')), const SizedBox(height: 10)],
                  CyberButton(label: 'Leaderboard & Ranks', icon: Icons.leaderboard_rounded, outlined: true, onPressed: () => context.push('/leaderboard')),
                  const SizedBox(height: 10),
                  CyberButton(label: 'Security & API Settings', icon: Icons.vpn_key_outlined, outlined: true, onPressed: () => context.push('/settings')),
                  const SizedBox(height: 12),
                  CyberButton(label: 'Logout', icon: Icons.logout_rounded, color: AppColors.thmRed, onPressed: () async { await ref.read(authActionProvider.notifier).signOut(); if (context.mounted) context.go('/login'); }),
                ]),
              );
            },
          ),
    );
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _gemini = TextEditingController();
  final _nvd = TextEditingController();
  bool _hasKey = false, _obscure = true, _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = ref.read(secureKeyServiceProvider);
    final g = await s.getGeminiApiKey();
    final n = await s.getNvdApiKey();
    if (!mounted) return;
    setState(() {
      _hasKey = g != null && g.isNotEmpty;
      if (g != null) _gemini.text = g;
      if (n != null) _nvd.text = n;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final s = ref.read(secureKeyServiceProvider);
    if (_gemini.text.trim().isNotEmpty) {
      await s.saveGeminiApiKey(_gemini.text);
    } else {
      await s.clearGeminiApiKey();
    }
    if (_nvd.text.trim().isNotEmpty) await s.saveNvdApiKey(_nvd.text);
    await _load();
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('API keys saved encrypted on-device.')));
    }
  }

  @override
  void dispose() {
    _gemini.dispose();
    _nvd.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Security & API Settings')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              CyberCard(
                borderColor: _hasKey ? AppColors.lime : AppColors.warning,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(_hasKey ? Icons.verified_user_rounded : Icons.vpn_key_off_rounded, color: _hasKey ? AppColors.lime : AppColors.warning),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_hasKey ? 'Gemini AI Key Configured (Encrypted)' : 'Gemini API Key Not Set', style: Theme.of(context).textTheme.titleMedium)),
                  ]),
                  const SizedBox(height: 6),
                  Text('Stored locally via encrypted storage — never committed to GitHub.', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 14),
                  CyberTextField(
                    controller: _gemini,
                    label: 'Google Gemini API Key',
                    hint: 'AIza...',
                    prefixIcon: Icons.key_rounded,
                    obscureText: _obscure,
                    suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: AppColors.textSecondary), onPressed: () => setState(() => _obscure = !_obscure)),
                  ),
                  const SizedBox(height: 12),
                  CyberTextField(controller: _nvd, label: 'NIST NVD API Key (Optional)', prefixIcon: Icons.shield_outlined, obscureText: _obscure),
                  const SizedBox(height: 14),
                  CyberButton(label: 'Save Encrypted Credentials', icon: Icons.lock_rounded, isLoading: _saving, onPressed: _save),
                ]),
              ),
              const SizedBox(height: 12),
              const CyberCard(
                child: Text(
                  'Privacy & Security:\n• All attack simulations use isolated synthetic events.\n• Logs redact tokens/keys before AI calls.\n• RBAC enforced by Firestore Security Rules.\n• On-device TFLite runs 100% offline.',
                  style: TextStyle(color: AppColors.textSecondary, height: 1.55, fontSize: 13),
                ),
              ),
            ]),
          ),
        ),
      );
}
