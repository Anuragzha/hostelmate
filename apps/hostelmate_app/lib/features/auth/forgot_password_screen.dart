import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import '../../core/providers/app_providers.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordReset(_emailController.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Reset password')),
      body: Center(
        child: SingleChildScrollView(
          padding: HmSpacing.screenPadding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: HmCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Recover your account',
                      style: HmTypography.base(
                        size: 20,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter your registered institutional email to receive a secure password reset link.',
                      style: HmTypography.base(
                        size: 13,
                        color: HmColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_sent)
                      const HmUnavailableBanner(
                        title: 'Recovery email requested',
                        message:
                            'If an account matches that address, a reset link has been dispatched.',
                      )
                    else ...[
                      if (_error != null) ...[
                        HmErrorView(title: 'Reset failed', message: _error!),
                        const SizedBox(height: 12),
                      ],
                      HmTextField(
                        controller: _emailController,
                        label: 'Institutional email',
                        hintText: 'name@university.edu',
                        prefixIcon: HmIcon.mail,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final val = (v ?? '').trim();
                          if (val.isEmpty || !val.contains('@')) {
                            return 'Enter a valid email address.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      HmPrimaryButton(
                        label: 'Send reset link',
                        isLoading: _sending,
                        onPressed: _submit,
                      ),
                    ],
                    const SizedBox(height: 12),
                    HmOutlinedButton(
                      label: 'Back to Sign in',
                      onPressed: () => context.go('/sign-in'),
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

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  bool _checking = false;
  String? _statusNote;

  Future<void> _checkStatus() async {
    setState(() {
      _checking = true;
      _statusNote = null;
    });
    try {
      final auth = ref.read(authRepositoryProvider);
      await auth.refreshSession();
      if (!mounted) return;
      if (auth.isEmailVerified) {
        context.go('/onboarding/hostel-code');
      } else {
        setState(
          () => _statusNote = 'Verification is still pending on your account.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _statusNote = e.toString());
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(authRepositoryProvider).currentEmail ?? '';
    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Verify email')),
      body: Center(
        child: Padding(
          padding: HmSpacing.screenPadding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: HmCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: HmSvgIcon(HmIcon.mail, size: 42)),
                  const SizedBox(height: 14),
                  Text(
                    'Confirm your email address',
                    textAlign: TextAlign.center,
                    style: HmTypography.base(size: 20, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    email.isEmpty
                        ? 'Open the verification link sent to your institutional inbox before continuing.'
                        : 'Open the verification link sent to $email before continuing.',
                    textAlign: TextAlign.center,
                    style: HmTypography.base(
                      size: 13,
                      color: HmColors.textSecondary,
                    ),
                  ),
                  if (_statusNote != null) ...[
                    const SizedBox(height: 14),
                    HmUnavailableBanner(
                      title: 'Verification status',
                      message: _statusNote!,
                    ),
                  ],
                  const SizedBox(height: 20),
                  HmPrimaryButton(
                    label: 'I have verified my email',
                    isLoading: _checking,
                    onPressed: _checkStatus,
                  ),
                  const SizedBox(height: 10),
                  HmOutlinedButton(
                    label: 'Resend verification email',
                    onPressed: email.isEmpty
                        ? null
                        : () async {
                            await ref
                                .read(authRepositoryProvider)
                                .resendEmailVerification(email);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Verification email sent.'),
                                ),
                              );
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

/// Processes Firebase Auth email verification & password recovery redirect callbacks.
class AuthCallbackScreen extends ConsumerStatefulWidget {
  const AuthCallbackScreen({super.key, this.callbackUri});
  final Uri? callbackUri;

  @override
  ConsumerState<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends ConsumerState<AuthCallbackScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _processCallback();
  }

  Future<void> _processCallback() async {
    final startupError = ref.read(initialAuthCallbackErrorProvider);
    if (startupError != null) {
      if (mounted) setState(() => _error = startupError);
      return;
    }
    try {
      final cb = widget.callbackUri;
      final uri =
          (cb != null &&
              (cb.fragment.isNotEmpty || cb.queryParameters.isNotEmpty))
          ? cb
          : Uri.base;
      final type = await ref
          .read(authRepositoryProvider)
          .handleAuthCallbackUri(uri);
      if (!mounted) return;
      if (type == 'recovery') {
        ref.read(pendingPasswordRecoveryProvider.notifier).state = true;
        context.go('/auth/reset-password');
        return;
      }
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
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Completing sign-in')),
      body: Center(
        child: Padding(
          padding: HmSpacing.screenPadding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: _error == null
                ? const HmLoadingView(message: 'Verifying security token...')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HmErrorView(
                        title: 'Authentication callback failed',
                        message: _error!,
                      ),
                      const SizedBox(height: 14),
                      HmPrimaryButton(
                        label: 'Back to Sign in',
                        onPressed: () {
                          ref
                                  .read(
                                    initialAuthCallbackErrorProvider.notifier,
                                  )
                                  .state =
                              null;
                          context.go('/sign-in');
                        },
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).updatePassword(_passwordCtrl.text);
      ref.read(pendingPasswordRecoveryProvider.notifier).state = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated. Please continue.')),
      );
      final membership = await ref.read(currentMembershipProvider.future);
      if (!mounted) return;
      if (membership == null) {
        context.go('/onboarding/hostel-code');
      } else {
        context.go(membership.role.homeRoute);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Set new password')),
      body: Center(
        child: SingleChildScrollView(
          padding: HmSpacing.screenPadding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: HmCard(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Choose a new password',
                      style: HmTypography.base(
                        size: 20,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_error != null) ...[
                      HmErrorView(title: 'Update failed', message: _error!),
                      const SizedBox(height: 12),
                    ],
                    HmTextField(
                      controller: _passwordCtrl,
                      label: 'New password',
                      prefixIcon: HmIcon.lock,
                      obscureText: true,
                      validator: (v) => (v ?? '').length < 8
                          ? 'Minimum 8 characters required.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    HmTextField(
                      controller: _confirmCtrl,
                      label: 'Confirm password',
                      prefixIcon: HmIcon.lock,
                      obscureText: true,
                      validator: (v) => v != _passwordCtrl.text
                          ? 'Passwords do not match.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    HmPrimaryButton(
                      label: 'Update password',
                      isLoading: _saving,
                      onPressed: _submit,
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
