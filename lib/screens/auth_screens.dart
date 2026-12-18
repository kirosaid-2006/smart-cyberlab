import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/app_models.dart';
import '../providers.dart';
import '../widgets/app_core.dart';
import '../widgets/ui_widgets.dart';

class SplashOnboardingScreen extends ConsumerStatefulWidget {
  const SplashOnboardingScreen({super.key});
  @override
  ConsumerState<SplashOnboardingScreen> createState() => _SplashOnboardingScreenState();
}

class _SplashOnboardingScreenState extends ConsumerState<SplashOnboardingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  final _pages = PageController();
  int _pageIdx = 0;
  bool _showWelcome = true;
  Timer? _timer;

  static const _slides = [
    (icon: Icons.security_rounded, title: 'Practice Real SOC Operations', sub: 'Run safe synthetic attacks, inspect live logs, and triage alerts like a Tier-1 analyst.'),
    (icon: Icons.psychology_alt_rounded, title: 'AI + On-Device ML Defense', sub: 'Combine offline TensorFlow Lite, ML Kit OCR, and Google Gemini investigation reports.'),
    (icon: Icons.video_call_rounded, title: 'Live Threat Intel & Comms', sub: 'Query live NIST NVD CVEs, chat in real time, and join WebRTC training video calls.'),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2400), _advance);
  }

  void _advance() {
    if (!mounted) return;
    _timer?.cancel();
    if (ref.read(authStateProvider).value != null) {
      context.go('/dashboard');
    } else {
      setState(() => _showWelcome = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = ref.watch(firebaseReadyProvider);

    if (_showWelcome) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: FadeTransition(
                opacity: CurvedAnimation(parent: _anim, curve: Curves.easeOut),
                child: ScaleTransition(
                  scale: Tween(begin: 0.88, end: 1.0).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutBack)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [BoxShadow(color: AppColors.lime.withValues(alpha: 0.25), blurRadius: 32, spreadRadius: 2)],
                        ),
                        child: Hero(
                          tag: 'app_logo',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: Image.asset('assets/images/logo.jpg', height: 185, width: 185, fit: BoxFit.cover),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text('Welcome to Smart CYBERLAB', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: AppColors.lime)),
                      const SizedBox(height: 10),
                      Text(
                        'Your AI-Powered SOC Analyst Training Lab.\nDetect threats, analyze logs, and defend in real time.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary, height: 1.5),
                      ),
                      const SizedBox(height: 30),
                      const SizedBox(width: 120, child: LinearProgressIndicator(color: AppColors.lime, backgroundColor: AppColors.navSurface, minHeight: 4)),
                      const SizedBox(height: 16),
                      TextButton(onPressed: _advance, child: const Text('Continue →', style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Hero(
                tag: 'app_logo',
                child: ClipRRect(borderRadius: BorderRadius.circular(24), child: Image.asset('assets/images/logo.jpg', height: 120, width: 120, fit: BoxFit.cover)),
              ),
              const SizedBox(height: 8),
              Text('Welcome, Future SOC Analyst', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.lime)),
              if (!ready) ...[
                const SizedBox(height: 8),
                const CyberCard(
                  borderColor: AppColors.warning,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Text('Firebase not connected yet.', style: TextStyle(fontSize: 12, color: AppColors.warning)),
                ),
              ],
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _pageIdx = i),
                  itemBuilder: (_, i) {
                    final s = _slides[i];
                    return Center(
                      child: SingleChildScrollView(
                        child: CyberCard(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(radius: 32, backgroundColor: AppColors.lime.withValues(alpha: 0.12), child: Icon(s.icon, size: 34, color: AppColors.lime)),
                              const SizedBox(height: 16),
                              Text(s.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                              const SizedBox(height: 8),
                              Text(s.sub, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _pageIdx == i ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(color: _pageIdx == i ? AppColors.lime : AppColors.border, borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              CyberButton(label: 'Enter SOC Console', icon: Icons.login_rounded, onPressed: () => context.go('/login')),
              const SizedBox(height: 10),
              CyberButton(label: 'Create Analyst Account', outlined: true, onPressed: () => context.go('/register')),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (await ref.read(authActionProvider.notifier).signIn(_email.text, _pass.text) && mounted) {
      context.go('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(authActionProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Hero(
                        tag: 'app_logo',
                        child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Image.asset('assets/images/logo.jpg', height: 110, width: 110, fit: BoxFit.cover)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Authenticate to CYBERLAB', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 6),
                    Text('Sign in to access SOC labs and AI tools', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 22),
                    if (action.error != null) ...[
                      CyberCard(borderColor: AppColors.thmRed, padding: const EdgeInsets.all(12), child: Text(action.error!, style: const TextStyle(color: AppColors.criticalBright, fontSize: 13))),
                      const SizedBox(height: 14),
                    ],
                    CyberTextField(controller: _email, label: 'Email', hint: 'analyst@cyberlab.edu', prefixIcon: Icons.alternate_email_rounded, keyboardType: TextInputType.emailAddress, validator: Validators.email),
                    const SizedBox(height: 14),
                    CyberTextField(
                      controller: _pass,
                      label: 'Password',
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: _obscure,
                      validator: Validators.password,
                      onSubmitted: (_) => _submit(),
                      suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: AppColors.textSecondary), onPressed: () => setState(() => _obscure = !_obscure)),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: () => context.push('/forgot-password'), child: const Text('Forgot Password?', style: TextStyle(color: AppColors.lime))),
                    ),
                    CyberButton(label: 'Sign In', icon: Icons.terminal_rounded, isLoading: action.isLoading, onPressed: _submit),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('New to Smart CYBERLAB? ', style: Theme.of(context).textTheme.bodyMedium),
                        GestureDetector(
                          onTap: () {
                            ref.read(authActionProvider.notifier).clearError();
                            context.go('/register');
                          },
                          child: const Text('Create Account', style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  UserRole _role = UserRole.trainee;
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (await ref.read(authActionProvider.notifier).register(_name.text, _email.text, _pass.text, _role) && mounted) {
      context.go('/dashboard');
    }
  }

  Widget _roleTile(UserRole role, String label, String sub, IconData icon) {
    final selected = _role == role;
    return Expanded(
      child: CyberCard(
        onTap: () => setState(() => _role = role),
        borderColor: selected ? AppColors.lime : AppColors.border,
        backgroundColor: selected ? AppColors.lime.withValues(alpha: 0.08) : AppColors.cardSurface,
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Icon(icon, color: selected ? AppColors.lime : AppColors.textSecondary),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: selected ? AppColors.lime : AppColors.textPrimary, fontWeight: FontWeight.w700)),
          Text(sub, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(authActionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Create SOC Account'), leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.go('/login'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (action.error != null) ...[
                      CyberCard(borderColor: AppColors.thmRed, padding: const EdgeInsets.all(12), child: Text(action.error!, style: const TextStyle(color: AppColors.criticalBright, fontSize: 13))),
                      const SizedBox(height: 14),
                    ],
                    CyberTextField(controller: _name, label: 'Full Name', hint: 'Omar Ahmed', prefixIcon: Icons.badge_outlined, validator: (v) => Validators.requiredField(v, 'Full name')),
                    const SizedBox(height: 14),
                    CyberTextField(controller: _email, label: 'University / Lab Email', hint: 'student@anu.edu.eg', prefixIcon: Icons.alternate_email_rounded, keyboardType: TextInputType.emailAddress, validator: Validators.email),
                    const SizedBox(height: 14),
                    CyberTextField(
                      controller: _pass,
                      label: 'Password',
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: _obscure,
                      validator: Validators.password,
                      suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: AppColors.textSecondary), onPressed: () => setState(() => _obscure = !_obscure)),
                    ),
                    const SizedBox(height: 14),
                    CyberTextField(controller: _confirm, label: 'Confirm Password', prefixIcon: Icons.verified_user_outlined, obscureText: _obscure, validator: (v) => v == _pass.text ? null : 'Passwords do not match'),
                    const SizedBox(height: 18),
                    Text('Select Role', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Row(children: [
                      _roleTile(UserRole.trainee, 'Trainee', 'Practice & defend', Icons.shield_outlined),
                      const SizedBox(width: 12),
                      _roleTile(UserRole.instructor, 'Instructor', 'Publish & monitor', Icons.admin_panel_settings_outlined),
                    ]),
                    const SizedBox(height: 20),
                    CyberButton(label: 'Register & Enter Lab', icon: Icons.rocket_launch_rounded, isLoading: action.isLoading, onPressed: _submit),
                    const SizedBox(height: 14),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('Already registered? ', style: Theme.of(context).textTheme.bodyMedium),
                      GestureDetector(onTap: () => context.go('/login'), child: const Text('Sign In', style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700))),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(authActionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: CyberCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account Recovery', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text('Enter your registered email to receive a password reset link.', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  CyberTextField(controller: _email, label: 'Email', prefixIcon: Icons.email_outlined, keyboardType: TextInputType.emailAddress, validator: Validators.email),
                  const SizedBox(height: 14),
                  if (action.error != null) Text(action.error!, style: const TextStyle(color: AppColors.criticalBright, fontSize: 13)),
                  if (_sent) const Text('Reset email sent! Check your inbox.', style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  CyberButton(
                    label: 'Send Reset Link',
                    icon: Icons.send_rounded,
                    isLoading: action.isLoading,
                    onPressed: () async {
                      if (!_form.currentState!.validate()) return;
                      if (await ref.read(authActionProvider.notifier).resetPassword(_email.text) && mounted) {
                        setState(() => _sent = true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
