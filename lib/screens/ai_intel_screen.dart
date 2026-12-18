import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../providers.dart';
import '../widgets/app_core.dart';
import '../widgets/ui_widgets.dart';

class AiIntelHubScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const AiIntelHubScreen({super.key, this.initialTab = 0});
  @override
  ConsumerState<AiIntelHubScreen> createState() => _AiIntelHubScreenState();
}

class _AiIntelHubScreenState extends ConsumerState<AiIntelHubScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
  final _chatCtrl = TextEditingController();
  final _logsCtrl = TextEditingController(
    text: '[02:14:04] AUTH_FAIL src=185.220.101.42 user=admin | SSH invalid password attempt #12\n'
        '[02:14:19] IDS_TRIGGER src=185.220.101.42 | Threshold exceeded: 12 consecutive SSH failures',
  );
  final _cveCtrl = TextEditingController(text: 'OpenSSL');
  final _msgs = <({bool isUser, String text})>[(isUser: false, text: 'Hello Analyst! Ask me anything about SOC logs, MITRE ATT&CK, or incident response.')];
  bool _mentorLoading = false, _ocrLoading = false;
  String? _imagePath;
  int? _lineCount;

  @override
  void dispose() {
    _tabs.dispose();
    _chatCtrl.dispose();
    _logsCtrl.dispose();
    _cveCtrl.dispose();
    super.dispose();
  }

  Future<void> _askMentor() async {
    final q = _chatCtrl.text.trim();
    if (q.isEmpty || _mentorLoading) return;
    _chatCtrl.clear();
    setState(() {
      _msgs.add((isUser: true, text: q));
      _mentorLoading = true;
    });
    try {
      final reply = await ref.read(geminiServiceProvider).askAssistant(question: q);
      if (mounted) setState(() => _msgs.add((isUser: false, text: reply)));
    } catch (e) {
      if (mounted) setState(() => _msgs.add((isUser: false, text: 'Error: $e')));
    } finally {
      if (mounted) setState(() => _mentorLoading = false);
    }
  }

  Future<void> _scanOcr(ImageSource src) async {
    setState(() => _ocrLoading = true);
    try {
      final r = await ref.read(ocrServiceProvider).pickAndRecognizeText(source: src);
      if (r != null && mounted) {
        setState(() {
          _logsCtrl.text = r.text;
          _imagePath = r.imagePath;
          _lineCount = r.lineCount;
        });
        await ref.read(aiAnalysisProvider.notifier).runLocalMlOnly(rawLogs: r.text);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('OCR extracted ${r.lineCount} lines & ran TFLite!')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _ocrLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiAnalysisProvider);
    final nvd = ref.watch(nvdSearchProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Analyst & Threat Intel'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.lime,
          labelColor: AppColors.lime,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [Tab(text: 'AI Mentor'), Tab(text: 'ML + OCR'), Tab(text: 'NIST NVD')],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          // Tab 1: Gemini Mentor Chat
          Column(children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _msgs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final m = _msgs[i];
                  return Align(
                    alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: m.isUser ? AppColors.lime.withValues(alpha: 0.16) : AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: m.isUser ? AppColors.lime.withValues(alpha: 0.5) : AppColors.border),
                      ),
                      child: Text(m.text, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5, height: 1.45)),
                    ),
                  );
                },
              ),
            ),
            if (_mentorLoading) const LinearProgressIndicator(color: AppColors.lime, backgroundColor: AppColors.navSurface),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(child: TextField(controller: _chatCtrl, onSubmitted: (_) => _askMentor(), decoration: const InputDecoration(hintText: 'Ask Gemini about any threat or CVE...'))),
                const SizedBox(width: 8),
                IconButton.filled(style: IconButton.styleFrom(backgroundColor: AppColors.lime, foregroundColor: AppColors.background), onPressed: _askMentor, icon: const Icon(Icons.send_rounded)),
              ]),
            ),
          ]),

          // Tab 2: ML + OCR Scanner
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CyberCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('On-Device ML + OCR Scanner', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text('Scan suspicious screenshots via ML Kit OCR, classify offline with TensorFlow Lite, or compare with Gemini AI.', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: CyberButton(label: 'Camera OCR', icon: Icons.camera_alt_outlined, outlined: true, isLoading: _ocrLoading, onPressed: () => _scanOcr(ImageSource.camera))),
                    const SizedBox(width: 10),
                    Expanded(child: CyberButton(label: 'Gallery OCR', icon: Icons.photo_library_outlined, outlined: true, isLoading: _ocrLoading, onPressed: () => _scanOcr(ImageSource.gallery))),
                  ]),
                  if (_imagePath != null) ...[
                    const SizedBox(height: 12),
                    Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(_imagePath!),
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(width: 60, height: 60, color: AppColors.navSurface, child: const Icon(Icons.image_outlined, color: AppColors.lime)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text('Image scanned (${_lineCount ?? 0} lines extracted).', style: const TextStyle(color: AppColors.lime, fontSize: 12.5, fontWeight: FontWeight.w600))),
                    ]),
                  ],
                  const SizedBox(height: 12),
                  TextField(controller: _logsCtrl, maxLines: 5, style: AppTheme.monoStyle(fontSize: 12), decoration: const InputDecoration(labelText: 'Extracted OCR Text / Logs')),
                  const SizedBox(height: 12),
                  CyberButton(label: 'Classify Offline (TFLite Only)', icon: Icons.memory_rounded, outlined: true, onPressed: () => ref.read(aiAnalysisProvider.notifier).runLocalMlOnly(rawLogs: _logsCtrl.text)),
                  const SizedBox(height: 10),
                  CyberButton(label: 'Run TFLite + Gemini AI Analysis', icon: Icons.auto_awesome_rounded, isLoading: ai.isLoading, onPressed: () => ref.read(aiAnalysisProvider.notifier).runHybridAnalysis(title: 'Manual / OCR Inspection', rawLogs: _logsCtrl.text)),
                ]),
              ),
              if (ai.mlError != null) ...[
                const SizedBox(height: 12),
                CyberCard(borderColor: AppColors.thmRed, child: Text(ai.mlError!, style: const TextStyle(color: AppColors.criticalBright))),
              ],
              if (ai.mlResult != null) ...[
                const SizedBox(height: 14),
                CyberCard(
                  borderColor: AppColors.info,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('TensorFlow Lite (Offline On-Device)', style: TextStyle(color: AppColors.info, fontWeight: FontWeight.w700)),
                      StatusBadge(label: '${(ai.mlResult!.confidence * 100).toStringAsFixed(1)}% Conf', color: AppColors.info),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                      ai.mlResult!.isUncertain ? '${ai.mlResult!.predictedClass} (Uncertain)' : ai.mlResult!.predictedClass,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: ai.mlResult!.predictedClass == 'Normal Activity' ? AppColors.lime : AppColors.criticalBright),
                    ),
                    const SizedBox(height: 6),
                    Text(ai.mlResult!.plainExplanation, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 6),
                    Text('Recommended Next Step: ${ai.mlResult!.recommendedAction}', style: const TextStyle(color: AppColors.lime, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    const Divider(height: 18),
                    const Text('Class Probabilities:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    ...ai.mlResult!.probabilities.entries.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Column(children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Text(e.key, style: const TextStyle(fontSize: 12)),
                              Text('${(e.value * 100).toStringAsFixed(1)}%', style: const TextStyle(fontSize: 12, color: AppColors.info, fontWeight: FontWeight.w700)),
                            ]),
                            const SizedBox(height: 3),
                            ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: e.value.clamp(0.0, 1.0), minHeight: 5, backgroundColor: AppColors.navSurface, color: e.key == ai.mlResult!.predictedClass ? AppColors.lime : AppColors.info.withValues(alpha: 0.45))),
                          ]),
                        )),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: ai.mlResult!.featureSignals.entries
                          .map((f) => StatusBadge(label: '${f.key}: ${(f.value * 100).toInt()}%', color: f.value >= 0.5 ? AppColors.warning : AppColors.textSecondary))
                          .toList(),
                    ),
                  ]),
                ),
              ],
              if (ai.error != null) ...[
                const SizedBox(height: 12),
                CyberErrorRetryView(message: ai.error!, onRetry: () => ref.read(aiAnalysisProvider.notifier).runHybridAnalysis(title: 'Manual / OCR Inspection', rawLogs: _logsCtrl.text)),
              ],
              if (ai.geminiResult != null) ...[
                const SizedBox(height: 14),
                CyberCard(
                  borderColor: AppColors.lime,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Gemini AI Assessment', style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700)),
                      StatusBadge.severity(ai.geminiResult!.riskLevel),
                    ]),
                    const SizedBox(height: 8),
                    Text(ai.geminiResult!.incidentSummary),
                    const SizedBox(height: 8),
                    ...ai.geminiResult!.recommendedSteps.map((s) => Text('• $s')),
                    const SizedBox(height: 6),
                    const Text('AI guidance only — verify against raw logs.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
                  ]),
                ),
              ],
            ],
          ),

          // Tab 3: Live NIST NVD CVE Lookup
          Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(child: TextField(controller: _cveCtrl, onSubmitted: (_) => ref.read(nvdSearchProvider.notifier).search(_cveCtrl.text), decoration: const InputDecoration(hintText: 'CVE-2024-3094 or keyword', prefixIcon: Icon(Icons.search_rounded)))),
                const SizedBox(width: 8),
                ElevatedButton(style: ElevatedButton.styleFrom(minimumSize: const Size(84, 50)), onPressed: () => ref.read(nvdSearchProvider.notifier).search(_cveCtrl.text), child: const Text('Query')),
              ]),
            ),
            Expanded(
              child: nvd.isLoading
                  ? const CyberLoadingView(message: 'Querying live NIST NVD...')
                  : nvd.error != null
                      ? CyberErrorRetryView(message: nvd.error!, onRetry: () => ref.read(nvdSearchProvider.notifier).retry())
                      : nvd.results.isEmpty
                          ? CyberEmptyView(
                              icon: Icons.security_update_good_rounded,
                              title: nvd.lastQuery.isEmpty ? 'Live NIST NVD Lookup' : 'No CVEs Found',
                              subtitle: nvd.lastQuery.isEmpty ? 'Search real CVE IDs or packages.' : 'No matches for "${nvd.lastQuery}".',
                              actionLabel: 'Search "Log4j"',
                              onAction: () {
                                _cveCtrl.text = 'Log4j';
                                ref.read(nvdSearchProvider.notifier).search('Log4j');
                              },
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              itemCount: nvd.results.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final c = nvd.results[i];
                                return CyberCard(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                      Text(c.cveId, style: AppTheme.monoStyle(fontSize: 14, color: AppColors.lime, fontWeight: FontWeight.w700)),
                                      StatusBadge.severity(c.cvssSeverity),
                                    ]),
                                    const SizedBox(height: 6),
                                    Text(c.description, maxLines: 4, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium),
                                    const SizedBox(height: 6),
                                    Text('CVSS: ${c.cvssScore?.toStringAsFixed(1) ?? 'N/A'} • Published: ${c.publishedDate}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  ]),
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
