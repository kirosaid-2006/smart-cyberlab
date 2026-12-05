import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/scenario_model.dart';
import '../../../providers/soc_provider.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/status_badge.dart';

class AttackSimulatorScreen extends ConsumerWidget {
  final AttackScenario scenario;

  const AttackSimulatorScreen({super.key, required this.scenario});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sim = ref.watch(simulationProvider);
    final isCurrentScenario = sim.scenario?.id == scenario.id;
    final events = isCurrentScenario ? sim.emittedEvents : const [];
    final progress = isCurrentScenario ? sim.progress : 0.0;
    final running = isCurrentScenario && sim.isRunning;
    final alert = isCurrentScenario ? sim.generatedAlert : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Attack Simulator')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CyberCard(
              borderColor: AppColors.lime.withValues(alpha: 0.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          scenario.title,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      StatusBadge(
                        label: '${scenario.xpReward} XP',
                        color: AppColors.lime,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    scenario.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusBadge(
                        label: scenario.category,
                        color: AppColors.info,
                      ),
                      StatusBadge(
                        label: scenario.mitreTechnique,
                        color: AppColors.warning,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Detection Rule (${scenario.ruleId}): ${scenario.ruleConditionSummary}',
                    style: const TextStyle(
                      color: AppColors.lime,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            CyberCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Learning Objectives',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...scenario.learningObjectives.map(
                    (obj) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.lime,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              obj,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: CyberButton(
                    label: running
                        ? 'Simulating Events...'
                        : events.isEmpty
                            ? 'Start Attack Simulation'
                            : 'Restart Simulation',
                    icon: running
                        ? Icons.sensors_rounded
                        : Icons.play_arrow_rounded,
                    isLoading: running,
                    onPressed: () => ref
                        .read(simulationProvider.notifier)
                        .startSimulation(scenario),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (isCurrentScenario) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Live Telemetry Stream (${events.length}/${scenario.syntheticEvents.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${(progress * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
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
                  value: progress,
                  minHeight: 7,
                  backgroundColor: AppColors.navSurface,
                  color: AppColors.lime,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF060A12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: events
                      .map(
                        (ev) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            ev.toLogLine(),
                            style: AppTheme.monoStyle(
                              fontSize: 11.5,
                              color: ev.isSuspicious
                                  ? AppColors.criticalBright
                                  : AppColors.lime,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
            if (alert != null) ...[
              const SizedBox(height: 16),
              CyberCard(
                borderColor: AppColors.thmRed,
                backgroundColor: AppColors.thmRed.withValues(alpha: 0.14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.gpp_maybe_rounded,
                          color: AppColors.criticalBright,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'ALERT TRIGGERED: ${alert.ruleId}',
                            style: const TextStyle(
                              color: AppColors.criticalBright,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        StatusBadge.severity(alert.severity),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(alert.description),
                    const SizedBox(height: 14),
                    CyberButton(
                      label: 'Investigate Alert & Respond',
                      icon: Icons.manage_search_rounded,
                      onPressed: () =>
                          context.push('/investigate', extra: alert),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
