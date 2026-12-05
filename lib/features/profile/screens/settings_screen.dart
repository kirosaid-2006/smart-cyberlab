import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/auth_provider.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/cyber_text_field.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _geminiCtrl = TextEditingController();
  final _nvdCtrl = TextEditingController();
  bool _hasGeminiKey = false;
  bool _obscureKey = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final svc = ref.read(secureKeyServiceProvider);
    final gemini = await svc.getGeminiApiKey();
    final nvd = await svc.getNvdApiKey();
    if (!mounted) return;
    setState(() {
      _hasGeminiKey = gemini != null && gemini.isNotEmpty;
      if (gemini != null) _geminiCtrl.text = gemini;
      if (nvd != null) _nvdCtrl.text = nvd;
    });
  }

  Future<void> _saveKeys() async {
    setState(() => _saving = true);
    final svc = ref.read(secureKeyServiceProvider);
    if (_geminiCtrl.text.trim().isNotEmpty) {
      await svc.saveGeminiApiKey(_geminiCtrl.text);
    } else {
      await svc.clearGeminiApiKey();
    }
    if (_nvdCtrl.text.trim().isNotEmpty) {
      await svc.saveNvdApiKey(_nvdCtrl.text);
    }
    await _loadStatus();
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API credentials saved in encrypted device storage.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _geminiCtrl.dispose();
    _nvdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security & API Settings')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CyberCard(
                borderColor:
                    _hasGeminiKey ? AppColors.lime : AppColors.warning,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _hasGeminiKey
                              ? Icons.verified_user_rounded
                              : Icons.vpn_key_off_rounded,
                          color: _hasGeminiKey
                              ? AppColors.lime
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _hasGeminiKey
                                ? 'Gemini AI Key Configured (Encrypted)'
                                : 'Gemini API Key Not Set',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Keys are stored locally with Android EncryptedSharedPreferences / iOS Keychain — never committed to GitHub.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    CyberTextField(
                      controller: _geminiCtrl,
                      label: 'Google Gemini API Key',
                      hint: 'AIza...',
                      prefixIcon: Icons.key_rounded,
                      obscureText: _obscureKey,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureKey ? Icons.visibility_off : Icons.visibility,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                    const SizedBox(height: 14),
                    CyberTextField(
                      controller: _nvdCtrl,
                      label: 'NIST NVD API Key (Optional)',
                      hint: 'Leave empty to use public rate-limited tier',
                      prefixIcon: Icons.shield_outlined,
                      obscureText: _obscureKey,
                    ),
                    const SizedBox(height: 16),
                    CyberButton(
                      label: 'Save Encrypted Credentials',
                      icon: Icons.lock_rounded,
                      isLoading: _saving,
                      onPressed: _saveKeys,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              CyberCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cybersecurity & Privacy Guarantee',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '• All attack simulations run on isolated synthetic events.\n'
                      '• Logs are sanitized to redact bearer tokens/keys before AI analysis.\n'
                      '• Role-based access is enforced by Firestore Security Rules.\n'
                      '• On-device TFLite inference works 100% offline.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.5,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
