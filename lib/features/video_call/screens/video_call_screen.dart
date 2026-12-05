import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/comms_provider.dart';

class VideoCallScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> params;

  const VideoCallScreen({super.key, required this.params});

  @override
  ConsumerState<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends ConsumerState<VideoCallScreen> {
  final _localRenderer = RTCVideoRenderer();
  final _remoteRenderer = RTCVideoRenderer();

  String? _callId;
  String _status = 'Initializing WebRTC...';
  bool _micOn = true;
  bool _camOn = true;
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    _initAndConnect();
  }

  Future<void> _initAndConnect() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();

    final perms = await [Permission.camera, Permission.microphone].request();
    final granted = perms[Permission.camera]?.isGranted == true &&
        perms[Permission.microphone]?.isGranted == true;

    if (!granted) {
      if (mounted) {
        setState(() => _status = 'Camera & Microphone permissions denied.');
      }
      return;
    }

    final webrtc = ref.read(webrtcServiceProvider);
    final me = ref.read(currentUserProfileProvider).value;
    final mode = widget.params['mode'] as String? ?? 'outgoing';
    final isVideo = widget.params['isVideo'] as bool? ?? true;

    try {
      if (mode == 'outgoing') {
        if (mounted) setState(() => _status = 'Calling ${widget.params['peerName']}...');
        _callId = await webrtc.startCall(
          callerId: me?.uid ?? 'caller',
          callerName: me?.fullName ?? 'Analyst',
          receiverId: widget.params['peerUid'] as String,
          receiverName: widget.params['peerName'] as String,
          localRenderer: _localRenderer,
          remoteRenderer: _remoteRenderer,
          isVideo: isVideo,
          onRemoteStatusChanged: _handleStatusChange,
        );
      } else {
        _callId = widget.params['callId'] as String;
        if (mounted) setState(() => _status = 'Connecting call...');
        await webrtc.answerCall(
          callId: _callId!,
          localRenderer: _localRenderer,
          remoteRenderer: _remoteRenderer,
          isVideo: isVideo,
          onRemoteStatusChanged: _handleStatusChange,
        );
        if (mounted) setState(() => _status = 'Connected');
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'Call failed: $e');
    }
  }

  void _handleStatusChange(String status) {
    if (!mounted) return;
    if (status == 'accepted') {
      setState(() => _status = 'Connected');
    } else if (status == 'rejected' || status == 'ended') {
      _hangUp(popScreen: true);
    }
  }

  Future<void> _hangUp({bool popScreen = true}) async {
    if (_ended) return;
    _ended = true;
    await ref.read(webrtcServiceProvider).endCall(_callId);
    if (popScreen && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    ref.read(webrtcServiceProvider).disposeMedia();
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final peerName = widget.params['peerName'] as String? ?? 'Analyst';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: RTCVideoView(
                _remoteRenderer,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              ),
            ),
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Text(
                      peerName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _status,
                      style: const TextStyle(
                        color: AppColors.lime,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 110,
              width: 115,
              height: 160,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    border: Border.all(color: AppColors.lime, width: 1.5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: RTCVideoView(
                    _localRenderer,
                    mirror: true,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CallControlButton(
                    icon: _micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
                    color: _micOn ? AppColors.navSurface : AppColors.warning,
                    onTap: () {
                      setState(() => _micOn = !_micOn);
                      ref.read(webrtcServiceProvider).toggleMic(_micOn);
                    },
                  ),
                  _CallControlButton(
                    icon: _camOn
                        ? Icons.videocam_rounded
                        : Icons.videocam_off_rounded,
                    color: _camOn ? AppColors.navSurface : AppColors.warning,
                    onTap: () {
                      setState(() => _camOn = !_camOn);
                      ref.read(webrtcServiceProvider).toggleCamera(_camOn);
                    },
                  ),
                  _CallControlButton(
                    icon: Icons.cameraswitch_rounded,
                    color: AppColors.navSurface,
                    onTap: () =>
                        ref.read(webrtcServiceProvider).switchCamera(),
                  ),
                  _CallControlButton(
                    icon: Icons.call_end_rounded,
                    color: AppColors.thmRed,
                    onTap: () => _hangUp(popScreen: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CallControlButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CallControlButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 28,
      backgroundColor: color,
      child: IconButton(
        icon: Icon(icon, color: AppColors.textPrimary),
        onPressed: onTap,
      ),
    );
  }
}
