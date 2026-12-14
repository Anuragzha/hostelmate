import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import '../../core/providers/app_providers.dart';

/// Anchored to Board 01 Screen 2: Sign In Screen.
/// Never ships demo credentials, prefilled emails, or bypass login.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(_emailController.text, _passwordController.text);
      if (!mounted) return;
      ref.invalidate(currentProfileProvider);
      ref.invalidate(currentMembershipProvider);
      final membership = await ref.read(currentMembershipProvider.future);
      if (!mounted) return;
      if (membership == null) {
        context.go('/onboarding/hostel-code');
      } else {
        context.go(membership.role.homeRoute);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);

    return Scaffold(
      backgroundColor: HmColors.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: HmBrandLogo(iconSize: 30, fontSize: 22),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Welcome back',
                      style: HmTypography.base(
                        size: 26,
                        weight: FontWeight.w700,
                        color: HmColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sign in with your university account to access your hostel services.',
                      style: HmTypography.base(
                        size: 14,
                        color: HmColors.textSecondary,
                      ),
                    ),
                    if (!config.isFirebaseConfigured) ...[
                      const SizedBox(height: 16),
                      const HmUnavailableBanner(
                        title: 'Backend environment not configured',
                        message:
                            'Run with firebase_options.dart or --dart-define-from-file=.env supplying FIREBASE_API_KEY and FIREBASE_PROJECT_ID.',
                      ),
                    ],
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      HmErrorView(
                        title: 'Sign in failed',
                        message: _errorMessage!,
                      ),
                    ],
                    const SizedBox(height: 22),
                    HmTextField(
                      controller: _emailController,
                      label: 'Institutional email',
                      hintText: 'name@university.edu',
                      prefixIcon: HmIcon.mail,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) {
                        final val = (v ?? '').trim();
                        if (val.isEmpty || !val.contains('@')) {
                          return 'Enter a valid institutional email address.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    HmTextField(
                      controller: _passwordController,
                      label: 'Password',
                      hintText: 'Enter your password',
                      prefixIcon: HmIcon.lock,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(),
                      suffix: IconButton(
                        tooltip: _obscurePassword
                            ? 'Show password'
                            : 'Hide password',
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: HmSvgIcon(
                          _obscurePassword ? HmIcon.eye : HmIcon.eyeOff,
                          size: 20,
                          color: HmColors.textMuted,
                        ),
                      ),
                      validator: (v) {
                        if ((v ?? '').length < 8) {
                          return 'Password must be at least 8 characters.';
                        }
                        return null;
                      },
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.push('/auth/forgot-password'),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    HmPrimaryButton(
                      label: 'Sign in',
                      isLoading: _isSubmitting,
                      onPressed: config.isFirebaseConfigured ? _submit : null,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or',
                            style: HmTypography.base(
                              size: 13,
                              color: HmColors.textMuted,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 18),
                    HmOutlinedButton(
                      label: 'Join with hostel code',
                      icon: HmIcon.qrCode,
                      onPressed: () => context.push('/onboarding/hostel-code'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () =>
                          context.push('/onboarding/setup-organization'),
                      child: const Text('Authorized administrator setup'),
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
