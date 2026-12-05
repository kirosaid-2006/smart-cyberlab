import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/scenario_model.dart';
import '../../../models/security_event_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/soc_provider.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/cyber_text_field.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';

final allInvestigationsProvider = StreamProvider((ref) {
  final ready = ref.watch(firebaseReadyProvider);
  if (!ready) return Stream.value(const []);
  return ref.watch(socServiceProvider).watchAllInvestigations();
});

class InstructorConsoleScreen extends ConsumerStatefulWidget {
  const InstructorConsoleScreen({super.key});

  @override
  ConsumerState<InstructorConsoleScreen> createState() =>
      _InstructorConsoleScreenState();
}

class _InstructorConsoleScreenState
    extends ConsumerState<InstructorConsoleScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _ipCtrl = TextEditingController(text: '203.0.113.77');
  final _logCtrl = TextEditingController(
    text: 'Multiple unauthorized API token probes detected',
  );
  String _category = 'Brute Force';
  String _difficulty = 'Medium';
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _ipCtrl.dispose();
    _logCtrl.dispose();
    super.dispose();
  }

  Future<void> _publishScenario() async {
    if (_titleCtrl.text.trim().isEmpty || _descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and description are required.')),
      );
      return;
    }

    setState(() => _publishing = true);
    final uid = ref.read(authServiceProvider).currentUser?.uid ?? 'instructor';
    final now = DateTime.now();

    final scenario = AttackScenario(
      id: 'scn_${const Uuid().v4().substring(0, 8)}',
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      category: _category,
      difficulty: _difficulty,
      learningObjectives: const [
        'Inspect instructor-published synthetic telemetry',
        'Identify IOCs and determine proper containment',
      ],
      durationMinutes: 6,
      xpReward: _difficulty == 'Hard' ? 220 : 160,
      ruleId: 'RULE-INST-01',
      ruleConditionSummary: 'Instructor custom anomaly detection rule',
      mitreTechnique: 'T1078 - Valid Accounts',
      defaultSeverity: _difficulty == 'Hard' ? 'Critical' : 'High',
      expectedConclusion: 'True Positive',
      expectedResponse: 'Block Source IP & Enforce MFA',
      mlFeatures: const [0.85, 0.35, 0.2, 0.1, 0.1],
      createdBy: uid,
      published: true,
      syntheticEvents: List.generate(
        5,
        (i) => SecurityEvent(
          id: 'inst_ev_$i',
          timestamp: now.add(Duration(seconds: i * 4)),
          eventType: 'CUSTOM_LOG',
          sourceIp: _ipCtrl.text.trim(),
          username: 'target_user',
          message: '${_logCtrl.text.trim()} (event #${i + 1})',
          isSuspicious: i >= 1,
        ),
      ),
    );

    try {
      await ref.read(socServiceProvider).publishScenario(scenario);
      if (mounted) {
        _titleCtrl.clear();
        _descCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Scenario published to all trainees!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProfileProvider).value;
    if (user == null || !user.isInstructor) {
      return Scaffold(
        appBar: AppBar(title: const Text('Access Denied')),
        body: const CyberEmptyView(
          icon: Icons.lock_outline_rounded,
          title: 'Instructor Role Required',
          subtitle: 'Trainee accounts cannot access scenario management.',
        ),
      );
    }

    final investigationsAsync = ref.watch(allInvestigationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Instructor Console'),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppColors.lime,
          labelColor: AppColors.lime,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(text: 'Publish Scenario'),
            Tab(text: 'Trainee Performance'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CyberCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create New Training Lab',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    CyberTextField(
                      controller: _titleCtrl,
                      label: 'Scenario Title',
                      hint: 'e.g. Cloud IAM Key Abuse Lab',
                    ),
                    const SizedBox(height: 12),
                    CyberTextField(
                      controller: _descCtrl,
                      label: 'Description',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      dropdownColor: AppColors.cardSurface,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: const [
                        'Brute Force',
                        'Phishing',
                        'Suspicious Login',
                        'Privilege Escalation',
                        'Data Exfiltration',
                      ]
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _category = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _difficulty,
                      dropdownColor: AppColors.cardSurface,
                      decoration: const InputDecoration(labelText: 'Difficulty'),
                      items: const ['Easy', 'Medium', 'Hard']
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _difficulty = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    CyberTextField(
                      controller: _ipCtrl,
                      label: 'Synthetic Attacker IP',
                    ),
                    const SizedBox(height: 12),
                    CyberTextField(
                      controller: _logCtrl,
                      label: 'Synthetic Event Message',
                    ),
                    const SizedBox(height: 16),
                    CyberButton(
                      label: 'Publish Scenario',
                      icon: Icons.publish_rounded,
                      isLoading: _publishing,
                      onPressed: _publishScenario,
                    ),
                  ],
                ),
              ),
            ],
          ),
          investigationsAsync.when(
            loading: () =>
                const CyberLoadingView(message: 'Loading trainee reports...'),
            error: (e, _) => CyberErrorRetryView(
              message: e.toString(),
              onRetry: () => ref.invalidate(allInvestigationsProvider),
            ),
            data: (records) {
              if (records.isEmpty) {
                return const CyberEmptyView(
                  icon: Icons.assignment_outlined,
                  title: 'No Trainee Submissions Yet',
                  subtitle:
                      'Completed investigations submitted by trainees will appear here.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: records.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final rec = records[index];
                  return CyberCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${rec.userName} • ${rec.scenarioTitle}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            StatusBadge(
                              label: '${rec.score.toInt()}%',
                              color: rec.score >= 75
                                  ? AppColors.lime
                                  : AppColors.warning,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Conclusion: ${rec.conclusion} • Action: ${rec.responseAction}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
