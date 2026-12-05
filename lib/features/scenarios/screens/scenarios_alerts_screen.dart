import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/soc_provider.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';

class ScenariosAlertsScreen extends ConsumerStatefulWidget {
  const ScenariosAlertsScreen({super.key});

  @override
  ConsumerState<ScenariosAlertsScreen> createState() =>
      _ScenariosAlertsScreenState();
}

class _ScenariosAlertsScreenState extends ConsumerState<ScenariosAlertsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  String _selectedSeverity = 'All';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scenariosAsync = ref.watch(scenariosProvider);
    final alertsAsync = ref.watch(userAlertsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SOC Labs & Alerts'),
        bottom: TabBar(
          controller: _tabCtrl,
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
        controller: _tabCtrl,
        children: [
          // Tab 1: Attack Scenario Library
          scenariosAsync.when(
            loading: () =>
                const CyberLoadingView(message: 'Loading attack scenarios...'),
            error: (e, _) => CyberErrorRetryView(
              message: e.toString(),
              onRetry: () => ref.invalidate(scenariosProvider),
            ),
            data: (scenarios) {
              if (scenarios.isEmpty) {
                return const CyberEmptyView(
                  icon: Icons.science_outlined,
                  title: 'No Scenarios Found',
                  subtitle: 'Ask an instructor to publish a training scenario.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: scenarios.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final scn = scenarios[index];
                  return CyberCard(
                    onTap: () => context.push('/simulator', extra: scn),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                scn.title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            StatusBadge(
                              label: '+${scn.xpReward} XP',
                              color: AppColors.lime,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          scn.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            StatusBadge(
                              label: scn.category,
                              color: AppColors.info,
                            ),
                            StatusBadge(
                              label: scn.difficulty,
                              color: scn.difficulty == 'Hard'
                                  ? AppColors.criticalBright
                                  : scn.difficulty == 'Medium'
                                      ? AppColors.warning
                                      : AppColors.safe,
                            ),
                            StatusBadge(
                              label: scn.mitreTechnique.split(' ').first,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),

          // Tab 2: Security Alerts Management
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      onChanged: (v) =>
                          setState(() => _searchQuery = v.trim().toLowerCase()),
                      decoration: const InputDecoration(
                        hintText: 'Search alerts by title, IP, or rule...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['All', 'Critical', 'High', 'Medium', 'Low']
                            .map((sev) {
                          final selected = _selectedSeverity == sev;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(sev),
                              selected: selected,
                              selectedColor: AppColors.lime,
                              labelStyle: TextStyle(
                                color: selected
                                    ? AppColors.background
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                              backgroundColor: AppColors.cardSurface,
                              onSelected: (_) =>
                                  setState(() => _selectedSeverity = sev),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: alertsAsync.when(
                  loading: () =>
                      const CyberLoadingView(message: 'Loading alerts...'),
                  error: (e, _) => CyberErrorRetryView(
                    message: e.toString(),
                    onRetry: () => ref.invalidate(userAlertsProvider),
                  ),
                  data: (alerts) {
                    final filtered = alerts.where((a) {
                      final matchesSev = _selectedSeverity == 'All' ||
                          a.severity.toLowerCase() ==
                              _selectedSeverity.toLowerCase();
                      final matchesSearch = _searchQuery.isEmpty ||
                          a.title.toLowerCase().contains(_searchQuery) ||
                          a.sourceIp.toLowerCase().contains(_searchQuery) ||
                          a.ruleId.toLowerCase().contains(_searchQuery);
                      return matchesSev && matchesSearch;
                    }).toList();

                    if (filtered.isEmpty) {
                      return const CyberEmptyView(
                        icon: Icons.notifications_none_rounded,
                        title: 'No Matching Alerts',
                        subtitle:
                            'Run an attack simulation from Attack Labs or clear your filters.',
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final alert = filtered[index];
                        return CyberCard(
                          onTap: () =>
                              context.push('/investigate', extra: alert),
                          borderColor: alert.severity == 'Critical'
                              ? AppColors.thmRed
                              : AppColors.border,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      alert.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                  StatusBadge.severity(alert.severity),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                alert.description,
                                style: Theme.of(context).textTheme.bodyMedium,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'IP: ${alert.sourceIp} • ${alert.ruleId}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  StatusBadge(
                                    label: alert.status,
                                    color: alert.status == 'Resolved'
                                        ? AppColors.lime
                                        : AppColors.info,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
