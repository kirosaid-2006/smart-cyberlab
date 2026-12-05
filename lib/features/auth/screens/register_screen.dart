import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../models/user_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../shared/widgets/cyber_button.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/cyber_text_field.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  UserRole _selectedRole = UserRole.trainee;
  bool _obscure = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref.read(authActionProvider.notifier).register(
          fullName: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passCtrl.text,
          role: _selectedRole,
        );
    if (ok && mounted) {
      context.go('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(authActionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create SOC Account'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (action.error != null) ...[
                      CyberCard(
                        borderColor: AppColors.thmRed,
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          action.error!,
                          style: const TextStyle(
                            color: AppColors.criticalBright,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    CyberTextField(
                      controller: _nameCtrl,
                      label: 'Full Name',
                      hint: 'Omar Ahmed',
                      prefixIcon: Icons.badge_outlined,
                      validator: (v) => Validators.requiredField(v, 'Full name'),
                    ),
                    const SizedBox(height: 14),
                    CyberTextField(
                      controller: _emailCtrl,
                      label: 'University / Lab Email',
                      hint: 'student@anu.edu.eg',
                      prefixIcon: Icons.alternate_email_rounded,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 14),
                    CyberTextField(
                      controller: _passCtrl,
                      label: 'Password',
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: _obscure,
                      validator: Validators.password,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    const SizedBox(height: 14),
                    CyberTextField(
                      controller: _confirmCtrl,
                      label: 'Confirm Password',
                      prefixIcon: Icons.verified_user_outlined,
                      obscureText: _obscure,
                      validator: (v) {
                        if (v != _passCtrl.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Select Role',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _RoleOptionCard(
                            title: 'Trainee',
                            subtitle: 'Practice & defend',
                            icon: Icons.shield_outlined,
                            selected: _selectedRole == UserRole.trainee,
                            onTap: () => setState(
                                () => _selectedRole = UserRole.trainee),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _RoleOptionCard(
                            title: 'Instructor',
                            subtitle: 'Publish & monitor',
                            icon: Icons.admin_panel_settings_outlined,
                            selected: _selectedRole == UserRole.instructor,
                            onTap: () => setState(
                                () => _selectedRole = UserRole.instructor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    CyberButton(
                      label: 'Register & Enter Lab',
                      icon: Icons.rocket_launch_rounded,
                      isLoading: action.isLoading,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already registered? ',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        GestureDetector(
                          onTap: () => context.go('/login'),
                          child: const Text(
                            'Sign In',
                            style: TextStyle(
                              color: AppColors.lime,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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

class _RoleOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CyberCard(
      onTap: onTap,
      borderColor: selected ? AppColors.lime : AppColors.border,
      backgroundColor: selected
          ? AppColors.lime.withValues(alpha: 0.08)
          : AppColors.cardSurface,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Icon(
            icon,
            color: selected ? AppColors.lime : AppColors.textSecondary,
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              color: selected ? AppColors.lime : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
