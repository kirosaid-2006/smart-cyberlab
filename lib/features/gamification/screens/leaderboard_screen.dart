import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/comms_provider.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lbAsync = ref.watch(leaderboardProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('SOC Leaderboard')),
      body: lbAsync.when(
        loading: () =>
            const CyberLoadingView(message: 'Loading analyst rankings...'),
        error: (e, _) => CyberErrorRetryView(
          message: e.toString(),
          onRetry: () => ref.invalidate(leaderboardProvider),
        ),
        data: (users) {
          if (users.isEmpty) {
            return const CyberEmptyView(
              icon: Icons.emoji_events_outlined,
              title: 'No Rankings Yet',
              subtitle: 'Complete SOC labs to earn XP and appear on the board.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final u = users[index];
              final isTop = index == 0;
              return CyberCard(
                borderColor: isTop ? AppColors.lime : AppColors.border,
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          isTop ? AppColors.lime : AppColors.navSurface,
                      child: Text(
                        '#${index + 1}',
                        style: TextStyle(
                          color: isTop
                              ? AppColors.background
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u.fullName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'LVL ${u.level} • ${u.completedScenarios.length} Labs • ${u.averageScore.toStringAsFixed(0)}% Avg',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      label: '${u.xp} XP',
                      color: isTop ? AppColors.lime : AppColors.info,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
