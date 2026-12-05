import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/ai_intel_provider.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';

class AiIntelHubScreen extends ConsumerStatefulWidget {
  const AiIntelHubScreen({super.key});

  @override
  ConsumerState<AiIntelHubScreen> createState() => _AiIntelHubScreenState();
}

class _AiIntelHubScreenState extends ConsumerState<AiIntelHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Tab 1: AI Mentor chat
  final _chatCtrl = TextEditingController();
  final List<({bool isUser, String text})> _mentorMessages = [
    (
      isUser: false,
      text:
          'Hello Analyst! Ask me anything about SOC logs, MITRE ATT&CK, or incident response.',
    ),
  ];
  bool _mentorLoading = false;

  // Tab 2: Hybrid Log + OCR + TFLite Scanner
  final _logsCtrl = TextEditingController(
    text:
        '[02:14:04] AUTH_FAIL src=185.220.101.42 user=admin | SSH invalid password attempt #12\n'
        '[02:14:19] IDS_TRIGGER src=185.220.101.42 | Threshold exceeded: 12 consecutive SSH failures',
  );
  String? _scannedImagePath;
  int? _ocrLineCount;
  bool _scanningOcr = false;

  // Tab 3: NIST NVD Search
  final _cveCtrl = TextEditingController(text: 'OpenSSL');

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _chatCtrl.dispose();
    _logsCtrl.dispose();
    _cveCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendMentorPrompt() async {
    final q = _chatCtrl.text.trim();
    if (q.isEmpty || _mentorLoading) return;
    _chatCtrl.clear();
    setState(() {
      _mentorMessages.add((isUser: true, text: q));
      _mentorLoading = true;
    });

    try {
      final reply =
          await ref.read(geminiServiceProvider).askAssistant(question: q);
      if (mounted) {
        setState(() {
          _mentorMessages.add((isUser: false, text: reply));
          _mentorLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mentorMessages.add((isUser: false, text: 'Error: $e'));
          _mentorLoading = false;
        });
      }
    }
  }

  Future<void> _scanWithOcr(ImageSource source) async {
    setState(() => _scanningOcr = true);
    try {
      final result = await ref
          .read(ocrServiceProvider)
          .pickAndRecognizeText(source: source);
      if (result != null && mounted) {
        setState(() {
          _logsCtrl.text = result.text;
          _scannedImagePath = result.imagePath;
          _ocrLineCount = result.lineCount;
        });
        await ref
            .read(aiAnalysisProvider.notifier)
            .runLocalMlOnly(rawLogs: result.text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'OCR extracted ${result.lineCount} lines & ran TFLite scan!',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _scanningOcr = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aiState = ref.watch(aiAnalysisProvider);
    final nvdState = ref.watch(nvdSearchProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Analyst & Threat Intel'),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppColors.lime,
          labelColor: AppColors.lime,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(text: 'AI Mentor'),
            Tab(text: 'ML + OCR'),
            Tab(text: 'NIST NVD'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // Tab 1: Gemini AI Assistant
          Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _mentorMessages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final msg = _mentorMessages[index];
                    return Align(
                      alignment: msg.isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.82,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: msg.isUser
                              ? AppColors.lime.withValues(alpha: 0.16)
                              : AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: msg.isUser
                                ? AppColors.lime.withValues(alpha: 0.5)
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          msg.text,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13.5,
                            height: 1.45,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_mentorLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: LinearProgressIndicator(
                    color: AppColors.lime,
                    backgroundColor: AppColors.navSurface,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatCtrl,
                        onSubmitted: (_) => _sendMentorPrompt(),
                        decoration: const InputDecoration(
                          hintText: 'Ask Gemini about any threat or CVE...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.lime,
                        foregroundColor: AppColors.background,
                      ),
                      onPressed: _sendMentorPrompt,
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Tab 2: Hybrid TFLite + ML Kit OCR + Gemini Log Scanner
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CyberCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'On-Device ML + OCR Scanner',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Scan any phishing email, SMS, or log screenshot with ML Kit OCR, classify offline with TensorFlow Lite, or compare with Gemini AI.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CyberButton(
                            label: 'Camera OCR',
                            icon: Icons.camera_alt_outlined,
                            outlined: true,
                            isLoading: _scanningOcr,
                            onPressed: () => _scanWithOcr(ImageSource.camera),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: CyberButton(
                            label: 'Gallery OCR',
                            icon: Icons.photo_library_outlined,
                            outlined: true,
                            isLoading: _scanningOcr,
                            onPressed: () => _scanWithOcr(ImageSource.gallery),
                          ),
                        ),
                      ],
                    ),
                    if (_scannedImagePath != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(_scannedImagePath!),
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 64,
                                height: 64,
                                color: AppColors.navSurface,
                                child: const Icon(
                                  Icons.image_outlined,
                                  color: AppColors.lime,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Image scanned successfully (${_ocrLineCount ?? 0} text lines extracted). Review the text below:',
                              style: const TextStyle(
                                color: AppColors.lime,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _logsCtrl,
                      maxLines: 5,
                      style: AppTheme.monoStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'Extracted OCR Text / Logs',
                      ),
                    ),
                    const SizedBox(height: 12),
                    CyberButton(
                      label: 'Classify Offline (TFLite Only)',
                      icon: Icons.memory_rounded,
                      outlined: true,
                      onPressed: () => ref
                          .read(aiAnalysisProvider.notifier)
                          .runLocalMlOnly(rawLogs: _logsCtrl.text),
                    ),
                    const SizedBox(height: 10),
                    CyberButton(
                      label: 'Run TFLite + Gemini AI Analysis',
                      icon: Icons.auto_awesome_rounded,
                      isLoading: aiState.isLoading,
                      onPressed: () => ref
                          .read(aiAnalysisProvider.notifier)
                          .runHybridAnalysis(
                            title: 'Manual / OCR Inspection',
                            rawLogs: _logsCtrl.text,
                          ),
                    ),
                  ],
                ),
              ),
              if (aiState.mlError != null) ...[
                const SizedBox(height: 14),
                CyberCard(
                  borderColor: AppColors.thmRed,
                  child: Text(
                    aiState.mlError!,
                    style: const TextStyle(color: AppColors.criticalBright),
                  ),
                ),
              ],
              if (aiState.mlResult != null) ...[
                const SizedBox(height: 14),
                CyberCard(
                  borderColor: AppColors.info,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'TensorFlow Lite (Offline On-Device)',
                            style: TextStyle(
                              color: AppColors.info,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          StatusBadge(
                            label:
                                '${(aiState.mlResult!.confidence * 100).toStringAsFixed(1)}% Conf',
                            color: AppColors.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        aiState.mlResult!.isUncertain
                            ? '${aiState.mlResult!.predictedClass} (Uncertain)'
                            : aiState.mlResult!.predictedClass,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: aiState.mlResult!.predictedClass ==
                                      'Normal Activity'
                                  ? AppColors.lime
                                  : AppColors.criticalBright,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        aiState.mlResult!.plainExplanation,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Recommended Next Step: ${aiState.mlResult!.recommendedAction}',
                        style: const TextStyle(
                          color: AppColors.lime,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Divider(height: 20),
                      const Text(
                        'Class Probabilities:',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...aiState.mlResult!.probabilities.entries.map((entry) {
                        final pct = (entry.value * 100).toStringAsFixed(1);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    entry.key,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  Text(
                                    '$pct%',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.info,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: entry.value.clamp(0.0, 1.0),
                                  minHeight: 5,
                                  backgroundColor: AppColors.navSurface,
                                  color: entry.key ==
                                          aiState.mlResult!.predictedClass
                                      ? AppColors.lime
                                      : AppColors.info.withValues(alpha: 0.45),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: aiState.mlResult!.featureSignals.entries
                            .map(
                              (f) => StatusBadge(
                                label:
                                    '${f.key}: ${(f.value * 100).toInt()}%',
                                color: f.value >= 0.5
                                    ? AppColors.warning
                                    : AppColors.textSecondary,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
              if (aiState.error != null) ...[
                const SizedBox(height: 14),
                CyberErrorRetryView(
                  message: aiState.error!,
                  onRetry: () => ref
                      .read(aiAnalysisProvider.notifier)
                      .runHybridAnalysis(
                        title: 'Manual / OCR Inspection',
                        rawLogs: _logsCtrl.text,
                      ),
                ),
              ],
              if (aiState.geminiResult != null) ...[
                const SizedBox(height: 14),
                CyberCard(
                  borderColor: AppColors.lime,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Gemini AI Assessment',
                            style: TextStyle(
                              color: AppColors.lime,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          StatusBadge.severity(aiState.geminiResult!.riskLevel),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(aiState.geminiResult!.incidentSummary),
                      const SizedBox(height: 10),
                      Text(
                        'Recommended Steps:',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      ...aiState.geminiResult!.recommendedSteps
                          .map((s) => Text('• $s')),
                      const SizedBox(height: 8),
                      const Text(
                        'Note: AI guidance only — verify against raw logs.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),

          // Tab 3: Live NIST NVD CVE Search
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _cveCtrl,
                        onSubmitted: (_) => ref
                            .read(nvdSearchProvider.notifier)
                            .search(_cveCtrl.text),
                        decoration: const InputDecoration(
                          hintText: 'CVE-2024-3094 or keyword (e.g. OpenSSL)',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(84, 50),
                      ),
                      onPressed: () => ref
                          .read(nvdSearchProvider.notifier)
                          .search(_cveCtrl.text),
                      child: const Text('Query'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: nvdState.isLoading
                    ? const CyberLoadingView(
                        message: 'Querying live NIST NVD database...',
                      )
                    : nvdState.error != null
                        ? CyberErrorRetryView(
                            message: nvdState.error!,
                            onRetry: () =>
                                ref.read(nvdSearchProvider.notifier).retry(),
                          )
                        : nvdState.results.isEmpty
                            ? CyberEmptyView(
                                icon: Icons.security_update_good_rounded,
                                title: nvdState.lastQuery.isEmpty
                                    ? 'Live NIST NVD Lookup'
                                    : 'No CVEs Found',
                                subtitle: nvdState.lastQuery.isEmpty
                                    ? 'Search real CVE identifiers or software packages from NIST NVD.'
                                    : 'No vulnerabilities matched "${nvdState.lastQuery}".',
                                actionLabel: 'Search "Log4j"',
                                onAction: () {
                                  _cveCtrl.text = 'Log4j';
                                  ref
                                      .read(nvdSearchProvider.notifier)
                                      .search('Log4j');
                                },
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                itemCount: nvdState.results.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final cve = nvdState.results[index];
                                  return CyberCard(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              cve.cveId,
                                              style: AppTheme.monoStyle(
                                                fontSize: 14,
                                                color: AppColors.lime,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            StatusBadge.severity(
                                              cve.cvssSeverity,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          cve.description,
                                          maxLines: 4,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'CVSS: ${cve.cvssScore?.toStringAsFixed(1) ?? 'N/A'} • Published: ${cve.publishedDate}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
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
