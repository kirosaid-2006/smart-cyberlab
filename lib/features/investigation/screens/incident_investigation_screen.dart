import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/alert_model.dart';
import '../../../models/scenario_model.dart';
import '../../../models/simulation_model.dart';
import '../../../providers/ai_intel_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/soc_provider.dart';
import '../../../services/scenario_bank.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/status_badge.dart';

class IncidentInvestigationScreen extends ConsumerStatefulWidget {
  final SecurityAlert alert;

  const IncidentInvestigationScreen({super.key, required this.alert});

  @override
  ConsumerState<IncidentInvestigationScreen> createState() =>
      _IncidentInvestigationScreenState();
}

class _IncidentInvestigationScreenState
    extends ConsumerState<IncidentInvestigationScreen> {
  final _notesCtrl = TextEditingController();
  late String _selectedSeverity;
  String _selectedConclusion = 'True Positive';
  String _selectedAction = 'Block Source IP & Enforce MFA';
  String? _generatedReport;
  bool _submitting = false;
  bool _draftingReport = false;

  static const _severities = ['Low', 'Medium', 'High', 'Critical'];
  static const _conclusions = [
    'True Positive',
    'False Positive',
    'Benign Activity',
    'Requires Escalation',
  ];
  static const _actions = [
    'Block Source IP & Enforce MFA',
    'Quarantine Email & Reset Password',
    'Disable Account & Revoke Sessions',
    'Disable Account & Escalate to Tier-2',
    'Block Destination IP & Isolate Host',
    'Close as False Positive',
  ];

  @override
  void initState() {
    super.initState();
    _selectedSeverity = widget.alert.severity;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(aiAnalysisProvider.notifier).clear();
    });
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  AttackScenario? _findScenario() {
    final scenarios =
        ref.read(scenariosProvider).value ?? ScenarioBank.defaultScenarios;
    for (final s in scenarios) {
      if (s.id == widget.alert.scenarioId) return s;
    }
    return null;
  }

  Future<void> _draftReport() async {
    setState(() => _draftingReport = true);
    try {
      final report = await ref.read(geminiServiceProvider).generateIncidentReport(
            scenarioTitle: widget.alert.title,
            conclusion: _selectedConclusion,
            responseAction: _selectedAction,
            analystNotes: _notesCtrl.text.isEmpty
                ? 'Confirmed suspicious telemetry from ${widget.alert.sourceIp}.'
                : _notesCtrl.text,
            logs: widget.alert.relatedLogs,
          );
      if (mounted) {
        setState(() {
          _generatedReport = report;
          _draftingReport = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _draftingReport = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _submitInvestigation() async {
    setState(() => _submitting = true);
    final scenario = _findScenario();
    final user = ref.read(currentUserProfileProvider).value;
    final uid = user?.uid ?? ref.read(authServiceProvider).currentUser?.uid ?? 'local';

    // Evaluate analyst decision accuracy (0..100)
    double score = 20; // base effort
    final notesFeedback = <String>[];

    final expectedSeverity = scenario?.defaultSeverity ?? widget.alert.severity;
    if (_selectedSeverity == expectedSeverity) {
      score += 25;
      notesFeedback.add('✓ Correct severity ($expectedSeverity).');
    } else {
      notesFeedback.add('• Expected severity was $expectedSeverity.');
    }

    final expectedConc = scenario?.expectedConclusion ?? 'True Positive';
    if (_selectedConclusion == expectedConc) {
      score += 25;
      notesFeedback.add('✓ Accurate incident conclusion ($expectedConc).');
    } else {
      notesFeedback.add('• Expected conclusion: $expectedConc.');
    }

    final expectedAction = scenario?.expectedResponse ?? _actions.first;
    if (_selectedAction == expectedAction) {
      score += 20;
      notesFeedback.add('✓ Optimal containment action selected.');
    } else {
      notesFeedback.add('• Recommended containment: $expectedAction.');
    }

    if (_notesCtrl.text.trim().length >= 15) {
      score += 10;
      notesFeedback.add('✓ Clear investigation notes documented.');
    } else {
      notesFeedback.add('• Tip: Add detailed evidence notes in real SOC tickets.');
    }

    final baseXp = scenario?.xpReward ?? 120;
    final earnedXp = ((score / 100.0) * baseXp).round();
    final feedbackText = notesFeedback.join('\n');

    final newStatus = _selectedConclusion == 'False Positive'
        ? 'False Positive'
        : _selectedConclusion == 'Requires Escalation'
            ? 'Escalated'
            : 'Resolved';

    final newBadges = <String>['Alert Hunter'];
    if (score >= 80) newBadges.add('Incident Responder');
    if (ref.read(aiAnalysisProvider).geminiResult != null) {
      newBadges.add('AI Threat Analyst');
    }

    final record = InvestigationRecord(
      incidentId: 'inc_${const Uuid().v4().substring(0, 8)}',
      alertId: widget.alert.alertId,
      scenarioId: widget.alert.scenarioId,
      userId: uid,
      userName: user?.fullName ?? 'Trainee',
      scenarioTitle: widget.alert.title,
      category: scenario?.category ?? 'SOC Incident',
      selectedSeverity: _selectedSeverity,
      conclusion: _selectedConclusion,
      responseAction: _selectedAction,
      notes: _notesCtrl.text.trim(),
      aiSummary: _generatedReport ??
          ref.read(aiAnalysisProvider).geminiResult?.incidentSummary,
      score: score,
      earnedXp: earnedXp,
      feedback: feedbackText,
      createdAt: DateTime.now(),
    );

    if (ref.read(firebaseReadyProvider)) {
      try {
        await ref.read(socServiceProvider).submitInvestigation(record);
        await ref
            .read(socServiceProvider)
            .updateAlertStatus(widget.alert.alertId, newStatus);
        await ref.read(userServiceProvider).recordScenarioCompletion(
              uid: uid,
              scenarioId: widget.alert.scenarioId,
              earnedXp: earnedXp,
              investigationScore: score,
              newBadges: newBadges,
            );
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _submitting = false);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.lime),
        ),
        title: Text(
          'Investigation Complete • ${score.toInt()}%',
          style: const TextStyle(color: AppColors.lime),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Earned +$earnedXp XP (Simulated Containment: $_selectedAction)',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Text(feedbackText, style: const TextStyle(fontSize: 13, height: 1.5)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Done', style: TextStyle(color: AppColors.lime)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aiState = ref.watch(aiAnalysisProvider);
    final a = widget.alert;

    return Scaffold(
      appBar: AppBar(title: const Text('Incident Investigation')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CyberCard(
              borderColor: AppColors.thmRed,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          a.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      StatusBadge.severity(a.severity),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(a.description, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      StatusBadge(label: 'Rule: ${a.ruleId}', color: AppColors.info),
                      StatusBadge(label: 'Src: ${a.sourceIp}', color: AppColors.warning),
                      if (a.username != null)
                        StatusBadge(label: 'User: ${a.username}', color: AppColors.lime),
                      StatusBadge(label: a.mitreTechnique, color: AppColors.textSecondary),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            CyberCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Related Telemetry Logs',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF060A12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      a.relatedLogs.join('\n'),
                      style: AppTheme.monoStyle(fontSize: 11, color: AppColors.lime),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CyberButton(
                    label: 'Analyze with TFLite + Gemini AI',
                    icon: Icons.psychology_alt_rounded,
                    isLoading: aiState.isLoading,
                    onPressed: () =>
                        ref.read(aiAnalysisProvider.notifier).runHybridAnalysis(
                              title: a.title,
                              rawLogs: a.relatedLogs.join('\n'),
                              knownFeatures: a.mlFeatures,
                            ),
                  ),
                ],
              ),
            ),
            if (aiState.mlResult != null) ...[
              const SizedBox(height: 12),
              CyberCard(
                borderColor: AppColors.info,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'On-Device TFLite Classification: ${aiState.mlResult!.predictedClass} (${(aiState.mlResult!.confidence * 100).toStringAsFixed(1)}%)',
                      style: const TextStyle(
                        color: AppColors.info,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (aiState.error != null) ...[
              const SizedBox(height: 12),
              CyberCard(
                borderColor: AppColors.warning,
                child: Text(
                  'Gemini Assistant Note: ${aiState.error}',
                  style: const TextStyle(color: AppColors.warning, fontSize: 12.5),
                ),
              ),
            ],
            if (aiState.geminiResult != null) ...[
              const SizedBox(height: 12),
              CyberCard(
                borderColor: AppColors.lime,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gemini AI Analyst Guidance',
                      style: TextStyle(
                        color: AppColors.lime,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(aiState.geminiResult!.incidentSummary),
                    const SizedBox(height: 8),
                    const Text(
                      'Investigation Questions:',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    ...aiState.geminiResult!.investigationQuestions
                        .map((q) => Text('• $q', style: const TextStyle(fontSize: 12.5))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            CyberCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Analyst Decision & Simulated Response',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSeverity,
                    decoration: const InputDecoration(labelText: 'Severity Assessment'),
                    dropdownColor: AppColors.cardSurface,
                    items: _severities
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedSeverity = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedConclusion,
                    decoration: const InputDecoration(labelText: 'Conclusion'),
                    dropdownColor: AppColors.cardSurface,
                    items: _conclusions
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedConclusion = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedAction,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Simulated Response Action',
                    ),
                    dropdownColor: AppColors.cardSurface,
                    items: _actions
                        .map((act) => DropdownMenuItem(
                              value: act,
                              child: Text(act, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedAction = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Analyst Investigation Notes',
                      hintText: 'Summarize IOCs, source IP behavior, and containment rationale...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  CyberButton(
                    label: 'Draft Report with Gemini',
                    icon: Icons.description_outlined,
                    outlined: true,
                    isLoading: _draftingReport,
                    onPressed: _draftReport,
                  ),
                  if (_generatedReport != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        _generatedReport!,
                        style: const TextStyle(fontSize: 12.5, height: 1.45),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  CyberButton(
                    label: 'Submit Investigation & Claim XP',
                    icon: Icons.check_circle_outline_rounded,
                    isLoading: _submitting,
                    onPressed: _submitInvestigation,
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
