import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/auth_provider.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final authUser = ref.watch(authStateProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analyst Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings & API Keys',
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const CyberLoadingView(message: 'Loading profile...'),
        error: (err, _) => CyberErrorRetryView(
          message: err.toString(),
          onRetry: () => ref.invalidate(currentUserProfileProvider),
        ),
        data: (user) {
          if (user == null) {
            return CyberEmptyView(
              icon: Icons.person_off_outlined,
              title: 'No Profile Loaded',
              subtitle: 'Sign in with a configured Firebase project to view your SOC stats.',
              actionLabel: 'Go to Settings',
              onAction: () => context.push('/settings'),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CyberCard(
                  borderColor: AppColors.lime.withValues(alpha: 0.4),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: AppColors.navSurface,
                        child: Text(
                          user.fullName.isNotEmpty
                              ? user.fullName[0].toUpperCase()
                              : 'A',
                          style: const TextStyle(
                            color: AppColors.lime,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user.fullName,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.email,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          StatusBadge(
                            label: user.role.displayName.toUpperCase(),
                            color: user.isInstructor
                                ? AppColors.warning
                                : AppColors.lime,
                            icon: user.isInstructor
                                ? Icons.admin_panel_settings
                                : Icons.security,
                          ),
                          StatusBadge(
                            label: 'LVL ${user.level} • ${user.rankTitle}',
                            color: AppColors.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'XP Progress (${user.xp} XP)',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            'Next: ${user.xpForNextLevel} XP',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.lime,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: user.levelProgress,
                          minHeight: 8,
                          backgroundColor: AppColors.navSurface,
                          color: AppColors.lime,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Scenarios',
                        value: '${user.completedScenarios.length}',
                        icon: Icons.flag_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Investigations',
                        value: '${user.totalInvestigations}',
                        icon: Icons.manage_search_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Avg Score',
                        value: '${user.averageScore.toStringAsFixed(0)}%',
                        icon: Icons.track_changes_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                CyberCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unlocked Badges',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: user.badges
                            .map(
                              (b) => StatusBadge(
                                label: b,
                                color: AppColors.lime,
                                icon: Icons.workspace_premium_rounded,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (authUser != null && !authUser.emailVerified)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: CyberCard(
                      borderColor: AppColors.warning,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mark_email_unread_outlined,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Email not verified yet (optional for lab demo).',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              await ref
                                  .read(authServiceProvider)
                                  .sendEmailVerification();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Verification email sent!'),
                                  ),
                                );
                              }
                            },
                            child: const Text('Verify'),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (user.isInstructor) ...[
                  CyberButton(
                    label: 'Open Instructor Console',
                    icon: Icons.admin_panel_settings_rounded,
                    onPressed: () => context.push('/instructor'),
                  ),
                  const SizedBox(height: 10),
                ],
                CyberButton(
                  label: 'Leaderboard & Ranks',
                  icon: Icons.leaderboard_rounded,
                  outlined: true,
                  onPressed: () => context.push('/leaderboard'),
                ),
                const SizedBox(height: 10),
                CyberButton(
                  label: 'Security & API Settings',
                  icon: Icons.vpn_key_outlined,
                  outlined: true,
                  onPressed: () => context.push('/settings'),
                ),
                const SizedBox(height: 12),
                CyberButton(
                  label: 'Logout',
                  icon: Icons.logout_rounded,
                  color: AppColors.thmRed,
                  onPressed: () async {
                    await ref.read(authActionProvider.notifier).signOut();
                    if (context.mounted) context.go('/login');
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return CyberCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        children: [
          Icon(icon, color: AppColors.lime, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
