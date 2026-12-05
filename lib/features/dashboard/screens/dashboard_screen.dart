import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/soc_provider.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final alertsAsync = ref.watch(userAlertsProvider);
    final scenariosAsync = ref.watch(scenariosProvider);
    final investigationsAsync = ref.watch(userInvestigationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/logo.jpg',
                height: 30,
                width: 30,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Text('SOC Command'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.leaderboard_outlined, color: AppColors.lime),
            tooltip: 'Leaderboard',
            onPressed: () => context.push('/leaderboard'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.lime,
        onRefresh: () async {
          ref.invalidate(currentUserProfileProvider);
          ref.invalidate(userAlertsProvider);
          ref.invalidate(scenariosProvider);
          ref.invalidate(userInvestigationsProvider);
        },
        child: profileAsync.when(
          loading: () =>
              const CyberLoadingView(message: 'Loading SOC telemetry...'),
          error: (e, _) => CyberErrorRetryView(
            message: e.toString(),
            onRetry: () => ref.invalidate(currentUserProfileProvider),
          ),
          data: (user) {
            final alerts = alertsAsync.value ?? [];
            final scenarios = scenariosAsync.value ?? [];
            final investigations = investigationsAsync.value ?? [];

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CyberCard(
                  borderColor: AppColors.lime.withValues(alpha: 0.45),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome back, ${user?.fullName ?? 'Analyst'}',
                                  style: Theme.of(context).textTheme.titleLarge,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${user?.rankTitle ?? 'SOC Beginner'} • Level ${user?.level ?? 1}',
                                  style: const TextStyle(
                                    color: AppColors.lime,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(
                            label: '${user?.xp ?? 0} XP',
                            color: AppColors.lime,
                            icon: Icons.bolt_rounded,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: user?.levelProgress ?? 0.0,
                          minHeight: 8,
                          backgroundColor: AppColors.navSurface,
                          color: AppColors.lime,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 500;
                    final cards = [
                      _KpiCard(
                        label: 'Completed Labs',
                        value: '${user?.completedScenarios.length ?? 0}',
                        icon: Icons.task_alt_rounded,
                        color: AppColors.lime,
                      ),
                      _KpiCard(
                        label: 'Open Alerts',
                        value:
                            '${alerts.where((a) => a.status == 'New').length}',
                        icon: Icons.notification_important_outlined,
                        color: AppColors.criticalBright,
                      ),
                      _KpiCard(
                        label: 'Investigations',
                        value: '${investigations.length}',
                        icon: Icons.manage_search_rounded,
                        color: AppColors.info,
                      ),
                      _KpiCard(
                        label: 'Accuracy',
                        value:
                            '${(user?.averageScore ?? 0).toStringAsFixed(0)}%',
                        icon: Icons.track_changes_rounded,
                        color: AppColors.warning,
                      ),
                    ];

                    return GridView.count(
                      crossAxisCount: isWide ? 4 : 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.55,
                      children: cards,
                    );
                  },
                ),
                const SizedBox(height: 16),
                CyberCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Threat Category Telemetry',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Investigations & alert distribution across SOC categories',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 160,
                        child: _CategoryChart(
                          investigationsCount: investigations.length,
                          alertsCount: alerts.length,
                          scenariosCount: scenarios.length,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Security Alerts',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    TextButton(
                      onPressed: () => context.go('/scenarios'),
                      child: const Text(
                        'View All',
                        style: TextStyle(color: AppColors.lime),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (alerts.isEmpty)
                  CyberEmptyView(
                    icon: Icons.verified_user_outlined,
                    title: 'No Active Alerts Yet',
                    subtitle:
                        'Launch an attack simulation in the Labs tab to generate synthetic logs and alerts.',
                    actionLabel: 'Open Attack Labs',
                    onAction: () => context.go('/scenarios'),
                  )
                else
                  ...alerts.take(4).map(
                        (alert) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: CyberCard(
                            onTap: () =>
                                context.push('/investigate', extra: alert),
                            borderColor: alert.severity == 'Critical'
                                ? AppColors.thmRed
                                : AppColors.border,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        alert.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${alert.sourceIp} • ${alert.status}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge.severity(alert.severity),
                              ],
                            ),
                          ),
                        ),
                      ),
                const SizedBox(height: 10),
                if (scenarios.isNotEmpty)
                  CyberButton(
                    label: 'Quick Launch: ${scenarios.first.title}',
                    icon: Icons.play_arrow_rounded,
                    onPressed: () =>
                        context.push('/simulator', extra: scenarios.first),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return CyberCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 20),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: color,
                    ),
              ),
            ],
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _CategoryChart extends StatelessWidget {
  final int investigationsCount;
  final int alertsCount;
  final int scenariosCount;

  const _CategoryChart({
    required this.investigationsCount,
    required this.alertsCount,
    required this.scenariosCount,
  });

  @override
  Widget build(BuildContext context) {
    final values = <double>[
      scenariosCount.toDouble(),
      alertsCount.toDouble().clamp(0.0, 15.0),
      investigationsCount.toDouble().clamp(0.0, 15.0),
      2.0,
    ];
    const labels = ['Labs', 'Alerts', 'Solved', 'Intel'];

    return BarChart(
      BarChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (v, _) => Text(
                v.toInt().toString(),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= labels.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    labels[idx],
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(values.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i] == 0 ? 0.4 : values[i],
                width: 22,
                borderRadius: BorderRadius.circular(6),
                color: i == 1 ? AppColors.criticalBright : AppColors.lime,
              ),
            ],
          );
        }),
      ),
    );
  }
}
