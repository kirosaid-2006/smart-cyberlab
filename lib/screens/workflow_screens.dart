import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/app_models.dart';
import '../providers.dart';
import '../services/firebase_services.dart';
import '../widgets/app_core.dart';
import '../widgets/ui_widgets.dart';

class IncidentInvestigationScreen extends ConsumerStatefulWidget {
  final SecurityAlert alert;
  const IncidentInvestigationScreen({super.key, required this.alert});
  @override
  ConsumerState<IncidentInvestigationScreen> createState() => _IncidentInvestigationScreenState();
}

class _IncidentInvestigationScreenState extends ConsumerState<IncidentInvestigationScreen> {
  final _notes = TextEditingController();
  late String _severity = widget.alert.severity;
  String _conclusion = 'True Positive';
  String _action = _actions.first;
  String? _report;
  bool _submitting = false, _drafting = false;

  static const _severities = ['Low', 'Medium', 'High', 'Critical'];
  static const _conclusions = ['True Positive', 'False Positive', 'Benign Activity', 'Requires Escalation'];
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
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(aiAnalysisProvider.notifier).clear());
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  AttackScenario? _findScenario() {
    final list = ref.read(scenariosProvider).value ?? ScenarioBank.defaultScenarios;
    return list.where((s) => s.id == widget.alert.scenarioId).firstOrNull;
  }

  Future<void> _draftReport() async {
    setState(() => _drafting = true);
    try {
      final text = await ref.read(geminiServiceProvider).generateIncidentReport(
            scenarioTitle: widget.alert.title,
            conclusion: _conclusion,
            responseAction: _action,
            analystNotes: _notes.text.isEmpty ? 'Confirmed suspicious telemetry from ${widget.alert.sourceIp}.' : _notes.text,
            logs: widget.alert.relatedLogs,
          );
      if (mounted) setState(() => _report = text);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _drafting = false);
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final scn = _findScenario();
    final user = ref.read(currentUserProfileProvider).value;
    final uid = user?.uid ?? ref.read(authServiceProvider).currentUser?.uid ?? 'local';

    double score = 20;
    final fb = <String>[];
    final expSev = scn?.defaultSeverity ?? widget.alert.severity;
    final expConc = scn?.expectedConclusion ?? 'True Positive';
    final expAct = scn?.expectedResponse ?? _actions.first;

    if (_severity == expSev) { score += 25; fb.add('✓ Correct severity ($expSev).'); } else { fb.add('• Expected severity: $expSev.'); }
    if (_conclusion == expConc) { score += 25; fb.add('✓ Accurate conclusion ($expConc).'); } else { fb.add('• Expected conclusion: $expConc.'); }
    if (_action == expAct) { score += 20; fb.add('✓ Optimal containment action.'); } else { fb.add('• Recommended: $expAct.'); }
    if (_notes.text.trim().length >= 15) { score += 10; fb.add('✓ Evidence notes documented.'); } else { fb.add('• Tip: Add detailed evidence notes.'); }

    final xp = ((score / 100.0) * (scn?.xpReward ?? 120)).round();
    final status = _conclusion == 'False Positive' ? 'False Positive' : (_conclusion == 'Requires Escalation' ? 'Escalated' : 'Resolved');
    final badges = ['Alert Hunter', if (score >= 80) 'Incident Responder', if (ref.read(aiAnalysisProvider).geminiResult != null) 'AI Threat Analyst'];

    final rec = InvestigationRecord(
      incidentId: 'inc_${const Uuid().v4().substring(0, 8)}',
      alertId: widget.alert.alertId,
      scenarioId: widget.alert.scenarioId,
      userId: uid,
      userName: user?.fullName ?? 'Trainee',
      scenarioTitle: widget.alert.title,
      category: scn?.category ?? 'SOC Incident',
      selectedSeverity: _severity,
      conclusion: _conclusion,
      responseAction: _action,
      notes: _notes.text.trim(),
      aiSummary: _report ?? ref.read(aiAnalysisProvider).geminiResult?.incidentSummary,
      score: score,
      earnedXp: xp,
      feedback: fb.join('\n'),
      createdAt: DateTime.now(),
    );

    if (ref.read(firebaseReadyProvider)) {
      try {
        await ref.read(socServiceProvider).submitInvestigation(rec);
        await ref.read(socServiceProvider).updateAlertStatus(widget.alert.alertId, status);
        await ref.read(userServiceProvider).recordScenarioCompletion(uid: uid, scenarioId: widget.alert.scenarioId, earnedXp: xp, investigationScore: score, newBadges: badges);
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _submitting = false);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.lime)),
        title: Text('Investigation Complete • ${score.toInt()}%', style: const TextStyle(color: AppColors.lime)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Earned +$xp XP (Simulated: $_action)', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text(rec.feedback, style: const TextStyle(fontSize: 13, height: 1.5)),
        ]),
        actions: [
          TextButton(onPressed: () { Navigator.pop(ctx); Navigator.pop(context); }, child: const Text('Done', style: TextStyle(color: AppColors.lime))),
        ],
      ),
    );
  }

  DropdownButtonFormField<String> _dropdown(String label, String value, List<String> items, ValueChanged<String> onChanged) =>
      DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        dropdownColor: AppColors.cardSurface,
        decoration: InputDecoration(labelText: label),
        items: items.map((x) => DropdownMenuItem(value: x, child: Text(x, overflow: TextOverflow.ellipsis))).toList(),
        onChanged: (v) { if (v != null) onChanged(v); },
      );

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiAnalysisProvider);
    final a = widget.alert;

    return Scaffold(
      appBar: AppBar(title: const Text('Incident Investigation')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          CyberCard(
            borderColor: AppColors.thmRed,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(a.title, style: Theme.of(context).textTheme.titleLarge)), StatusBadge.severity(a.severity)]),
              const SizedBox(height: 6),
              Text(a.description, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                StatusBadge(label: 'Rule: ${a.ruleId}', color: AppColors.info),
                StatusBadge(label: 'Src: ${a.sourceIp}', color: AppColors.warning),
                if (a.username != null) StatusBadge(label: 'User: ${a.username}', color: AppColors.lime),
                StatusBadge(label: a.mitreTechnique, color: AppColors.textSecondary),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          CyberCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Related Telemetry Logs', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFF060A12), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                child: Text(a.relatedLogs.join('\n'), style: AppTheme.monoStyle(fontSize: 11, color: AppColors.lime)),
              ),
              const SizedBox(height: 12),
              CyberButton(
                label: 'Analyze with TFLite + Gemini AI',
                icon: Icons.psychology_alt_rounded,
                isLoading: ai.isLoading,
                onPressed: () => ref.read(aiAnalysisProvider.notifier).runHybridAnalysis(title: a.title, rawLogs: a.relatedLogs.join('\n'), knownFeatures: a.mlFeatures),
              ),
            ]),
          ),
          if (ai.mlResult != null) ...[
            const SizedBox(height: 12),
            CyberCard(
              borderColor: AppColors.info,
              child: Text('On-Device TFLite: ${ai.mlResult!.predictedClass} (${(ai.mlResult!.confidence * 100).toStringAsFixed(1)}%)\n${ai.mlResult!.plainExplanation}',
                  style: const TextStyle(color: AppColors.info, fontWeight: FontWeight.w600, height: 1.4)),
            ),
          ],
          if (ai.error != null) ...[
            const SizedBox(height: 10),
            CyberCard(borderColor: AppColors.warning, child: Text('Gemini Note: ${ai.error}', style: const TextStyle(color: AppColors.warning, fontSize: 12.5))),
          ],
          if (ai.geminiResult != null) ...[
            const SizedBox(height: 12),
            CyberCard(
              borderColor: AppColors.lime,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Gemini AI Analyst Guidance', style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(ai.geminiResult!.incidentSummary),
                const SizedBox(height: 6),
                ...ai.geminiResult!.investigationQuestions.map((q) => Text('• $q', style: const TextStyle(fontSize: 12.5))),
              ]),
            ),
          ],
          const SizedBox(height: 12),
          CyberCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Analyst Decision & Simulated Response', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              _dropdown('Severity Assessment', _severity, _severities, (v) => setState(() => _severity = v)),
              const SizedBox(height: 12),
              _dropdown('Conclusion', _conclusion, _conclusions, (v) => setState(() => _conclusion = v)),
              const SizedBox(height: 12),
              _dropdown('Simulated Response Action', _action, _actions, (v) => setState(() => _action = v)),
              const SizedBox(height: 12),
              TextField(controller: _notes, maxLines: 3, decoration: const InputDecoration(labelText: 'Investigation Notes', hintText: 'Summarize IOCs and containment rationale...')),
              const SizedBox(height: 12),
              CyberButton(label: 'Draft Report with Gemini', icon: Icons.description_outlined, outlined: true, isLoading: _drafting, onPressed: _draftReport),
              if (_report != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                  child: Text(_report!, style: const TextStyle(fontSize: 12.5, height: 1.45)),
                ),
              ],
              const SizedBox(height: 14),
              CyberButton(label: 'Submit Investigation & Claim XP', icon: Icons.check_circle_outline_rounded, isLoading: _submitting, onPressed: _submit),
            ]),
          ),
        ]),
      ),
    );
  }
}

class InstructorConsoleScreen extends ConsumerStatefulWidget {
  const InstructorConsoleScreen({super.key});
  @override
  ConsumerState<InstructorConsoleScreen> createState() => _InstructorConsoleScreenState();
}

class _InstructorConsoleScreenState extends ConsumerState<InstructorConsoleScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _ip = TextEditingController(text: '203.0.113.77');
  final _log = TextEditingController(text: 'Multiple unauthorized API token probes detected');
  String _cat = 'Brute Force', _diff = 'Medium';
  bool _publishing = false;

  @override
  void dispose() {
    _tabs.dispose();
    _title.dispose();
    _desc.dispose();
    _ip.dispose();
    _log.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (_title.text.trim().isEmpty || _desc.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Title and description are required.')));
      return;
    }
    setState(() => _publishing = true);
    final uid = ref.read(authServiceProvider).currentUser?.uid ?? 'instructor';
    final now = DateTime.now();
    final scn = AttackScenario(
      id: 'scn_${const Uuid().v4().substring(0, 8)}',
      title: _title.text.trim(),
      description: _desc.text.trim(),
      category: _cat,
      difficulty: _diff,
      learningObjectives: const ['Inspect synthetic telemetry', 'Identify IOCs and containment'],
      durationMinutes: 6,
      xpReward: _diff == 'Hard' ? 220 : 160,
      ruleId: 'RULE-INST-01',
      ruleConditionSummary: 'Instructor custom detection rule',
      mitreTechnique: 'T1078 - Valid Accounts',
      defaultSeverity: _diff == 'Hard' ? 'Critical' : 'High',
      expectedConclusion: 'True Positive',
      expectedResponse: 'Block Source IP & Enforce MFA',
      mlFeatures: const [0.85, 0.35, 0.2, 0.1, 0.1],
      createdBy: uid,
      syntheticEvents: List.generate(
        5,
        (i) => SecurityEvent(id: 'inst_$i', timestamp: now.add(Duration(seconds: i * 4)), eventType: 'CUSTOM_LOG', sourceIp: _ip.text.trim(), username: 'target_user', message: '${_log.text.trim()} (event #${i + 1})', isSuspicious: i >= 1),
      ),
    );
    try {
      await ref.read(socServiceProvider).publishScenario(scn);
      if (mounted) {
        _title.clear();
        _desc.clear();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Scenario published!')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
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
        body: const CyberEmptyView(icon: Icons.lock_outline_rounded, title: 'Instructor Role Required', subtitle: 'Trainee accounts cannot manage scenarios.'),
      );
    }
    final invs = ref.watch(allInvestigationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Instructor Console'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.lime,
          labelColor: AppColors.lime,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [Tab(text: 'Publish Scenario'), Tab(text: 'Trainee Performance')],
        ),
      ),
      body: TabBarView(controller: _tabs, children: [
        ListView(padding: const EdgeInsets.all(16), children: [
          CyberCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Create New Training Lab', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              CyberTextField(controller: _title, label: 'Scenario Title', hint: 'e.g. Cloud IAM Key Abuse Lab'),
              const SizedBox(height: 12),
              CyberTextField(controller: _desc, label: 'Description', maxLines: 3),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _cat,
                dropdownColor: AppColors.cardSurface,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const ['Brute Force', 'Phishing', 'Suspicious Login', 'Privilege Escalation', 'Data Exfiltration'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) { if (v != null) setState(() => _cat = v); },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _diff,
                dropdownColor: AppColors.cardSurface,
                decoration: const InputDecoration(labelText: 'Difficulty'),
                items: const ['Easy', 'Medium', 'Hard'].map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) { if (v != null) setState(() => _diff = v); },
              ),
              const SizedBox(height: 12),
              CyberTextField(controller: _ip, label: 'Synthetic Attacker IP'),
              const SizedBox(height: 12),
              CyberTextField(controller: _log, label: 'Synthetic Event Message'),
              const SizedBox(height: 16),
              CyberButton(label: 'Publish Scenario', icon: Icons.publish_rounded, isLoading: _publishing, onPressed: _publish),
            ]),
          ),
        ]),
        invs.when(
          loading: () => const CyberLoadingView(message: 'Loading trainee reports...'),
          error: (e, _) => CyberErrorRetryView(message: e.toString(), onRetry: () => ref.invalidate(allInvestigationsProvider)),
          data: (list) => list.isEmpty
              ? const CyberEmptyView(icon: Icons.assignment_outlined, title: 'No Submissions Yet', subtitle: 'Completed trainee investigations appear here.')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final r = list[i];
                    return CyberCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Expanded(child: Text('${r.userName} • ${r.scenarioTitle}', style: Theme.of(context).textTheme.titleMedium)),
                          StatusBadge(label: '${r.score.toInt()}%', color: r.score >= 75 ? AppColors.lime : AppColors.warning),
                        ]),
                        const SizedBox(height: 6),
                        Text('Conclusion: ${r.conclusion} • Action: ${r.responseAction}', style: Theme.of(context).textTheme.bodyMedium),
                      ]),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
