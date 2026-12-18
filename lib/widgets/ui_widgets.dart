import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers.dart';
import 'app_core.dart';

class CyberCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  const CyberCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.backgroundColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      child: child,
    );
    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: body),
    );
  }
}

class CyberButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool outlined;
  final Color? color;

  const CyberButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.outlined = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppColors.lime;
    final fg = outlined ? accent : (accent == AppColors.lime ? AppColors.background : AppColors.textPrimary);
    final child = isLoading
        ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    return outlined
        ? OutlinedButton(
            onPressed: isLoading ? null : onPressed,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: accent.withValues(alpha: 0.7)),
              foregroundColor: accent,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: child,
          )
        : ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: fg,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: child,
          );
  }
}

class CyberTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final ValueChanged<String>? onSubmitted;

  const CyberTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.maxLines = 1,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: validator,
        maxLines: obscureText ? 1 : maxLines,
        onFieldSubmitted: onSubmitted,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 14.5),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: AppColors.textSecondary, size: 20) : null,
          suffixIcon: suffixIcon,
        ),
      );
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusBadge({super.key, required this.label, required this.color, this.icon});

  factory StatusBadge.severity(String severity) => switch (severity.toLowerCase()) {
        'critical' => const StatusBadge(label: 'CRITICAL', color: AppColors.criticalBright, icon: Icons.gpp_bad_outlined),
        'high' => const StatusBadge(label: 'HIGH', color: AppColors.highRisk, icon: Icons.warning_amber_rounded),
        'medium' => const StatusBadge(label: 'MEDIUM', color: AppColors.warning, icon: Icons.shield_outlined),
        'low' => const StatusBadge(label: 'LOW', color: AppColors.info, icon: Icons.info_outline),
        _ => const StatusBadge(label: 'SAFE / INFO', color: AppColors.lime, icon: Icons.verified_user_outlined),
      };

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 5)],
            Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
          ],
        ),
      );
}

class CyberLoadingView extends StatelessWidget {
  final String message;
  const CyberLoadingView({super.key, this.message = 'Analyzing telemetry...'});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 36, height: 36, child: CircularProgressIndicator(color: AppColors.lime, strokeWidth: 3)),
              const SizedBox(height: 14),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
}

class CyberEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const CyberEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CyberCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 40, color: AppColors.lime.withValues(alpha: 0.85)),
                const SizedBox(height: 10),
                Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 14),
                  CyberButton(label: actionLabel!, onPressed: onAction),
                ],
              ],
            ),
          ),
        ),
      );
}

class CyberErrorRetryView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const CyberErrorRetryView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CyberCard(
            borderColor: AppColors.thmRed,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 38, color: AppColors.criticalBright),
                const SizedBox(height: 10),
                Text('Operation Failed', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 14),
                CyberButton(label: 'Retry', icon: Icons.refresh_rounded, onPressed: onRetry),
              ],
            ),
          ),
        ),
      );
}

class MainShellScreen extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  const MainShellScreen({super.key, required this.navigationShell});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  final _seenConvTime = <String, DateTime>{};
  String? _notifiedCallId;
  bool _convLoaded = false;

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final isOffline = ref.watch(isOfflineProvider).value ?? false;
    final incomingCall = ref.watch(incomingCallProvider).value;

    ref.listen(incomingCallProvider, (_, next) {
      final call = next.value;
      if (call != null && call.callId != _notifiedCallId) {
        _notifiedCallId = call.callId;
        ref.read(notificationServiceProvider).show(
              id: call.callId.hashCode,
              title: 'Incoming Video Call',
              body: '${call.callerName} is calling you on Smart CYBERLAB',
            );
      }
    });

    ref.listen(conversationsProvider, (_, next) {
      final list = next.value;
      if (list == null) return;
      if (!_convLoaded) {
        for (final c in list) {
          _seenConvTime[c.id] = c.lastMessageAt;
        }
        _convLoaded = true;
        return;
      }
      for (final c in list) {
        final prev = _seenConvTime[c.id];
        if (prev == null || c.lastMessageAt.isAfter(prev)) {
          _seenConvTime[c.id] = c.lastMessageAt;
          if (ModalRoute.of(context)?.isCurrent == true) {
            ref.read(notificationServiceProvider).show(
                  id: c.id.hashCode,
                  title: c.title,
                  body: c.lastMessage,
                );
          }
        }
      }
    });

    return Scaffold(
      body: Column(
        children: [
          if (isOffline)
            Material(
              color: AppColors.thmRed,
              child: SafeArea(
                bottom: false,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off_rounded, color: AppColors.textPrimary, size: 15),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Offline Mode • Cached Firestore & TFLite ML active',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (incomingCall != null)
            Material(
              color: AppColors.navSurface,
              child: SafeArea(
                bottom: false,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.lime, width: 1.5))),
                  child: Row(
                    children: [
                      const Icon(Icons.ring_volume_rounded, color: AppColors.lime, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Incoming call from ${incomingCall.callerName}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref.read(webrtcServiceProvider).rejectCall(incomingCall.callId),
                        child: const Text('Decline', style: TextStyle(color: AppColors.criticalBright)),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(minimumSize: const Size(74, 34), padding: const EdgeInsets.symmetric(horizontal: 12)),
                        onPressed: () => context.push('/video-call', extra: {
                          'mode': 'incoming',
                          'callId': incomingCall.callId,
                          'peerName': incomingCall.callerName,
                          'isVideo': incomingCall.isVideo,
                        }),
                        child: const Text('Join'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'SOC'),
          NavigationDestination(icon: Icon(Icons.shield_outlined), selectedIcon: Icon(Icons.shield_rounded), label: 'Labs'),
          NavigationDestination(icon: Icon(Icons.psychology_outlined), selectedIcon: Icon(Icons.psychology_rounded), label: 'AI & CVE'),
          NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum_rounded), label: 'Comms'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
