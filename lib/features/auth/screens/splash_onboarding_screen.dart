import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/auth_provider.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';

class SplashOnboardingScreen extends ConsumerStatefulWidget {
  const SplashOnboardingScreen({super.key});

  @override
  ConsumerState<SplashOnboardingScreen> createState() =>
      _SplashOnboardingScreenState();
}

class _SplashOnboardingScreenState
    extends ConsumerState<SplashOnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  final PageController _pageController = PageController();
  int _pageIndex = 0;
  bool _showWelcomeSplash = true;
  Timer? _splashTimer;

  static const _slides = [
    (
      icon: Icons.security_rounded,
      title: 'Practice Real SOC Operations',
      subtitle:
          'Run safe synthetic cyberattack simulations, inspect live logs, and triage alerts like a Tier-1 SOC Analyst.',
    ),
    (
      icon: Icons.psychology_alt_rounded,
      title: 'AI + On-Device ML Defense',
      subtitle:
          'Combine offline TensorFlow Lite threat classification, ML Kit OCR, and Google Gemini investigation reports.',
    ),
    (
      icon: Icons.video_call_rounded,
      title: 'Live Threat Intel & Collaboration',
      subtitle:
          'Query live NIST NVD CVEs, collaborate in real-time SOC chat rooms, and join WebRTC training video calls.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _splashTimer = Timer(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      final authUser = ref.read(authStateProvider).value;
      if (authUser != null) {
        context.go('/dashboard');
      } else {
        setState(() => _showWelcomeSplash = false);
      }
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _controller.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final firebaseReady = ref.watch(firebaseReadyProvider);

    if (_showWelcomeSplash) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.lime.withValues(alpha: 0.25),
                              blurRadius: 32,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Hero(
                          tag: 'app_logo',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: Image.asset(
                              'assets/images/logo.jpg',
                              height: 185,
                              width: 185,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Welcome to Smart CYBERLAB',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                              color: AppColors.lime,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Your AI-Powered SOC Analyst Training Lab.\nDetect threats, analyze logs, and defend in real time.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                      ),
                      const SizedBox(height: 32),
                      const SizedBox(
                        width: 120,
                        child: LinearProgressIndicator(
                          color: AppColors.lime,
                          backgroundColor: AppColors.navSurface,
                          minHeight: 4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextButton(
                        onPressed: () {
                          _splashTimer?.cancel();
                          final authUser = ref.read(authStateProvider).value;
                          if (authUser != null) {
                            context.go('/dashboard');
                          } else {
                            setState(() => _showWelcomeSplash = false);
                          }
                        },
                        child: const Text(
                          'Continue →',
                          style: TextStyle(
                            color: AppColors.lime,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Hero(
                tag: 'app_logo',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    'assets/images/logo.jpg',
                    height: 130,
                    width: 130,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Welcome, Future SOC Analyst',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.lime,
                    ),
              ),
              const SizedBox(height: 8),
              if (!firebaseReady)
                CyberCard(
                  borderColor: AppColors.warning,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: AppColors.warning,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Firebase not connected yet.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _pageIndex = i),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Center(
                      child: SingleChildScrollView(
                        child: CyberCard(
                          borderColor: AppColors.border,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.lime.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.lime.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Icon(
                                  slide.icon,
                                  size: 36,
                                  color: AppColors.lime,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                slide.title,
                                textAlign: TextAlign.center,
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                slide.subtitle,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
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
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _pageIndex == i ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color:
                          _pageIndex == i ? AppColors.lime : AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              CyberButton(
                label: 'Enter SOC Console',
                icon: Icons.login_rounded,
                onPressed: () => context.go('/login'),
              ),
              const SizedBox(height: 10),
              CyberButton(
                label: 'Create Analyst Account',
                outlined: true,
                onPressed: () => context.go('/register'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
