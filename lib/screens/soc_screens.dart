import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/app_models.dart';
import '../providers.dart';
import '../widgets/app_core.dart';
import '../widgets/ui_widgets.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    final alerts = ref.watch(userAlertsProvider).value ?? [];
    final scenarios = ref.watch(scenariosProvider).value ?? [];
    final invs = ref.watch(userInvestigationsProvider).value ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/images/logo.jpg', height: 30, width: 30, fit: BoxFit.cover)),
          const SizedBox(width: 10),
          const Text('SOC Command'),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.leaderboard_outlined, color: AppColors.lime), onPressed: () => context.push('/leaderboard')),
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
        child: profile.when(
          loading: () => const CyberLoadingView(message: 'Loading SOC telemetry...'),
          error: (e, _) => CyberErrorRetryView(message: e.toString(), onRetry: () => ref.invalidate(currentUserProfileProvider)),
          data: (user) {
            final kpis = [
              (label: 'Completed Labs', val: '${user?.completedScenarios.length ?? 0}', icon: Icons.task_alt_rounded, color: AppColors.lime),
              (label: 'Open Alerts', val: '${alerts.where((a) => a.status == 'New').length}', icon: Icons.notification_important_outlined, color: AppColors.criticalBright),
              (label: 'Investigations', val: '${invs.length}', icon: Icons.manage_search_rounded, color: AppColors.info),
              (label: 'Accuracy', val: '${(user?.averageScore ?? 0).toStringAsFixed(0)}%', icon: Icons.track_changes_rounded, color: AppColors.warning),
            ];
            final chartVals = <double>[scenarios.length.toDouble(), alerts.length.toDouble().clamp(0.0, 15.0), invs.length.toDouble().clamp(0.0, 15.0), 2.0];
            const chartLabels = ['Labs', 'Alerts', 'Solved', 'Intel'];

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CyberCard(
                  borderColor: AppColors.lime.withValues(alpha: 0.45),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Welcome back, ${user?.fullName ?? 'Analyst'}', style: Theme.of(context).textTheme.titleLarge, overflow: TextOverflow.ellipsis),
                            Text('${user?.rankTitle ?? 'SOC Beginner'} • Level ${user?.level ?? 1}', style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w600, fontSize: 13)),
                          ]),
                        ),
                        StatusBadge(label: '${user?.xp ?? 0} XP', color: AppColors.lime, icon: Icons.bolt_rounded),
                      ]),
                      const SizedBox(height: 12),
                      ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: user?.levelProgress ?? 0, minHeight: 8, backgroundColor: AppColors.navSurface, color: AppColors.lime)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (_, c) => GridView.count(
                    crossAxisCount: c.maxWidth > 500 ? 4 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.55,
                    children: kpis
                        .map((k) => CyberCard(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                    Icon(k.icon, color: k.color, size: 20),
                                    Text(k.val, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: k.color)),
                                  ]),
                                  Text(k.label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5), overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                CyberCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Threat Category Telemetry', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 155,
                        child: BarChart(
                          BarChartData(
                            gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border)),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)))),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (v, _) => Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(chartLabels[v.toInt()], style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                                  ),
                                ),
                              ),
                            ),
                            barGroups: List.generate(
                              chartVals.length,
                              (i) => BarChartGroupData(x: i, barRods: [
                                BarChartRodData(toY: chartVals[i] == 0 ? 0.4 : chartVals[i], width: 22, borderRadius: BorderRadius.circular(6), color: i == 1 ? AppColors.criticalBright : AppColors.lime),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Recent Security Alerts', style: Theme.of(context).textTheme.titleLarge),
                  TextButton(onPressed: () => context.go('/scenarios'), child: const Text('View All', style: TextStyle(color: AppColors.lime))),
                ]),
                if (alerts.isEmpty)
                  CyberEmptyView(icon: Icons.verified_user_outlined, title: 'No Active Alerts Yet', subtitle: 'Launch an attack lab to generate synthetic logs and alerts.', actionLabel: 'Open Attack Labs', onAction: () => context.go('/scenarios'))
                else
                  ...alerts.take(4).map((a) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: CyberCard(
                          onTap: () => context.push('/investigate', extra: a),
                          borderColor: a.severity == 'Critical' ? AppColors.thmRed : AppColors.border,
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(a.title, style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text('${a.sourceIp} • ${a.status}', style: Theme.of(context).textTheme.bodyMedium),
                              ]),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge.severity(a.severity),
                          ]),
                        ),
                      )),
                if (scenarios.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  CyberButton(label: 'Quick Launch: ${scenarios.first.title}', icon: Icons.play_arrow_rounded, onPressed: () => context.push('/simulator', extra: scenarios.first)),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class ScenariosAlertsScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const ScenariosAlertsScreen({super.key, this.initialTab = 0});
  @override
  ConsumerState<ScenariosAlertsScreen> createState() => _ScenariosAlertsScreenState();
}

class _ScenariosAlertsScreenState extends ConsumerState<ScenariosAlertsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
  String _sev = 'All';
  String _query = '';

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scenarios = ref.watch(scenariosProvider);
    final alerts = ref.watch(userAlertsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SOC Labs & Alerts'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.lime,
          labelColor: AppColors.lime,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(icon: Icon(Icons.bug_report_outlined), text: 'Attack Labs'),
            Tab(icon: Icon(Icons.warning_amber_rounded), text: 'Alerts'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          scenarios.when(
            loading: () => const CyberLoadingView(message: 'Loading scenarios...'),
            error: (e, _) => CyberErrorRetryView(message: e.toString(), onRetry: () => ref.invalidate(scenariosProvider)),
            data: (list) => list.isEmpty
                ? const CyberEmptyView(icon: Icons.science_outlined, title: 'No Scenarios', subtitle: 'Ask an instructor to publish a lab.')
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final s = list[i];
                      return CyberCard(
                        onTap: () => context.push('/simulator', extra: s),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(child: Text(s.title, style: Theme.of(context).textTheme.titleLarge)),
                            StatusBadge(label: '+${s.xpReward} XP', color: AppColors.lime),
                          ]),
                          const SizedBox(height: 6),
                          Text(s.description, style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 10),
                          Wrap(spacing: 8, runSpacing: 6, children: [
                            StatusBadge(label: s.category, color: AppColors.info),
                            StatusBadge(label: s.difficulty, color: s.difficulty == 'Hard' ? AppColors.criticalBright : s.difficulty == 'Medium' ? AppColors.warning : AppColors.safe),
                            StatusBadge(label: s.mitreTechnique.split(' ').first, color: AppColors.textSecondary),
                          ]),
                        ]),
                      );
                    },
                  ),
          ),
          Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(children: [
                TextField(onChanged: (v) => setState(() => _query = v.trim().toLowerCase()), decoration: const InputDecoration(hintText: 'Search alerts by title, IP, or rule...', prefixIcon: Icon(Icons.search_rounded))),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'Critical', 'High', 'Medium', 'Low'].map((sv) {
                      final sel = _sev == sv;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(sv),
                          selected: sel,
                          selectedColor: AppColors.lime,
                          backgroundColor: AppColors.cardSurface,
                          labelStyle: TextStyle(color: sel ? AppColors.background : AppColors.textPrimary, fontWeight: FontWeight.w600),
                          onSelected: (_) => setState(() => _sev = sv),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ]),
            ),
            Expanded(
              child: alerts.when(
                loading: () => const CyberLoadingView(message: 'Loading alerts...'),
                error: (e, _) => CyberErrorRetryView(message: e.toString(), onRetry: () => ref.invalidate(userAlertsProvider)),
                data: (list) {
                  final filtered = list
                      .where((a) => (_sev == 'All' || a.severity.toLowerCase() == _sev.toLowerCase()) &&
                          (_query.isEmpty || a.title.toLowerCase().contains(_query) || a.sourceIp.toLowerCase().contains(_query) || a.ruleId.toLowerCase().contains(_query)))
                      .toList();
                  if (filtered.isEmpty) {
                    return const CyberEmptyView(icon: Icons.notifications_none_rounded, title: 'No Matching Alerts', subtitle: 'Run an attack simulation or adjust filters.');
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final a = filtered[i];
                      return CyberCard(
                        onTap: () => context.push('/investigate', extra: a),
                        borderColor: a.severity == 'Critical' ? AppColors.thmRed : AppColors.border,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [Expanded(child: Text(a.title, style: Theme.of(context).textTheme.titleMedium)), StatusBadge.severity(a.severity)]),
                          const SizedBox(height: 6),
                          Text(a.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 8),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text('IP: ${a.sourceIp} • ${a.ruleId}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                            StatusBadge(label: a.status, color: a.status == 'Resolved' ? AppColors.lime : AppColors.info),
                          ]),
                        ]),
                      );
                    },
                  );
                },
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class AttackSimulatorScreen extends ConsumerWidget {
  final AttackScenario scenario;
  const AttackSimulatorScreen({super.key, required this.scenario});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sim = ref.watch(simulationProvider);
    final active = sim.scenario?.id == scenario.id;
    final events = active ? sim.emittedEvents : const <SecurityEvent>[];
    final running = active && sim.isRunning;
    final alert = active ? sim.generatedAlert : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Attack Simulator')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CyberCard(
              borderColor: AppColors.lime.withValues(alpha: 0.4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text(scenario.title, style: Theme.of(context).textTheme.headlineMedium)), StatusBadge(label: '${scenario.xpReward} XP', color: AppColors.lime)]),
                const SizedBox(height: 6),
                Text(scenario.description, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  StatusBadge(label: scenario.category, color: AppColors.info),
                  StatusBadge(label: scenario.mitreTechnique, color: AppColors.warning),
                ]),
                const SizedBox(height: 10),
                Text('Rule (${scenario.ruleId}): ${scenario.ruleConditionSummary}', style: const TextStyle(color: AppColors.lime, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 12),
            CyberCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Learning Objectives', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                ...scenario.learningObjectives.map((o) => Text('• $o', style: Theme.of(context).textTheme.bodyMedium)),
              ]),
            ),
            const SizedBox(height: 14),
            CyberButton(
              label: running ? 'Simulating Events...' : (events.isEmpty ? 'Start Attack Simulation' : 'Restart Simulation'),
              icon: running ? Icons.sensors_rounded : Icons.play_arrow_rounded,
              isLoading: running,
              onPressed: () => ref.read(simulationProvider.notifier).startSimulation(scenario),
            ),
            if (active) ...[
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Live Telemetry (${events.length}/${scenario.syntheticEvents.length})', style: Theme.of(context).textTheme.titleMedium),
                Text('${(sim.progress * 100).toInt()}%', style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: sim.progress, minHeight: 7, backgroundColor: AppColors.navSurface, color: AppColors.lime)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFF060A12), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: events
                      .map((e) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(e.toLogLine(), style: AppTheme.monoStyle(fontSize: 11.5, color: e.isSuspicious ? AppColors.criticalBright : AppColors.lime)),
                          ))
                      .toList(),
                ),
              ),
            ],
            if (alert != null) ...[
              const SizedBox(height: 16),
              CyberCard(
                borderColor: AppColors.thmRed,
                backgroundColor: AppColors.thmRed.withValues(alpha: 0.14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.gpp_maybe_rounded, color: AppColors.criticalBright),
                    const SizedBox(width: 8),
                    Expanded(child: Text('ALERT TRIGGERED: ${alert.ruleId}', style: const TextStyle(color: AppColors.criticalBright, fontWeight: FontWeight.w800))),
                    StatusBadge.severity(alert.severity),
                  ]),
                  const SizedBox(height: 8),
                  Text(alert.description),
                  const SizedBox(height: 12),
                  CyberButton(label: 'Investigate Alert & Respond', icon: Icons.manage_search_rounded, onPressed: () => context.push('/investigate', extra: alert)),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
