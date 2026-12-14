import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import '../../core/models/user_role.dart';
import '../../core/providers/app_providers.dart';

/// SUP-1: Student sign-up & hostel invite code onboarding.
class HostelCodeOnboardingScreen extends ConsumerStatefulWidget {
  const HostelCodeOnboardingScreen({super.key});

  @override
  ConsumerState<HostelCodeOnboardingScreen> createState() =>
      _HostelCodeOnboardingScreenState();
}

class _HostelCodeOnboardingScreenState
    extends ConsumerState<HostelCodeOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final auth = ref.read(authRepositoryProvider);
      if (auth.currentUserId == null) {
        await auth.signUp(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          fullName: _nameCtrl.text,
        );
        if (!mounted) return;
        if (auth.currentUserId == null || !auth.isEmailVerified) {
          context.go('/auth/verify-email');
          return;
        }
      }
      await ref
          .read(profileMembershipRepositoryProvider)
          .joinWithHostelCode(_codeCtrl.text);
      ref.invalidate(currentMembershipProvider);
      if (!mounted) return;
      context.go('/onboarding/pending');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(authRepositoryProvider).currentUserId != null;

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Join with hostel code')),
      body: Center(
        child: SingleChildScrollView(
          padding: HmSpacing.screenPadding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: HmCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Hostel onboarding',
                      style: HmTypography.base(
                        size: 20,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter the expiring hostel code issued by your hostel administration. Membership remains pending until approved.',
                      style: HmTypography.base(
                        size: 13,
                        color: HmColors.textSecondary,
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      HmErrorView(title: 'Onboarding failed', message: _error!),
                    ],
                    const SizedBox(height: 16),
                    if (!signedIn) ...[
                      HmTextField(
                        controller: _nameCtrl,
                        label: 'Full name',
                        hintText: 'Enter your full name',
                        prefixIcon: HmIcon.profile,
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'Full name is required.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      HmTextField(
                        controller: _emailCtrl,
                        label: 'Institutional email',
                        hintText: 'name@university.edu',
                        prefixIcon: HmIcon.mail,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => !(v ?? '').contains('@')
                            ? 'Enter a valid email.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      HmTextField(
                        controller: _passwordCtrl,
                        label: 'Password',
                        hintText: 'Minimum 8 characters',
                        prefixIcon: HmIcon.lock,
                        obscureText: true,
                        validator: (v) => (v ?? '').length < 8
                            ? 'Minimum 8 characters required.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    HmTextField(
                      controller: _codeCtrl,
                      label: 'Hostel invite code',
                      hintText: 'Enter issued code',
                      prefixIcon: HmIcon.qrCode,
                      validator: (v) => (v ?? '').trim().length < 6
                          ? 'Enter the valid code from your hostel office.'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    HmPrimaryButton(
                      label: 'Submit residency request',
                      isLoading: _submitting,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () =>
                          context.go('/onboarding/setup-organization'),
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

/// SUP-2: Pending Approval Screen.
class PendingApprovalScreen extends ConsumerWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membershipAsync = ref.watch(currentMembershipProvider);
    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Membership status')),
      body: Center(
        child: Padding(
          padding: HmSpacing.screenPadding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: membershipAsync.when(
              loading: () => const HmLoadingView(),
              error: (e, _) => HmErrorView(
                title: 'Unable to load status',
                message: e.toString(),
                onRetry: () => ref.invalidate(currentMembershipProvider),
              ),
              data: (membership) {
                final status = membership?.status ?? MembershipStatus.pending;
                return HmCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: HmStatusPill(
                          label: status.label,
                          tone: status == MembershipStatus.active
                              ? HmPillTone.success
                              : status == MembershipStatus.suspended ||
                                    status == MembershipStatus.revoked
                              ? HmPillTone.error
                              : HmPillTone.amber,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        status == MembershipStatus.active
                            ? 'Your residency is active'
                            : status == MembershipStatus.pending
                            ? 'Waiting for hostel approval'
                            : 'Account access restricted',
                        textAlign: TextAlign.center,
                        style: HmTypography.base(
                          size: 20,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        status == MembershipStatus.pending
                            ? 'Your warden or super admin must review your hostel code request before room and service modules unlock.'
                            : status == MembershipStatus.active
                            ? 'You can now proceed to your HostelMate dashboard.'
                            : 'Contact your hostel administration for membership assistance.',
                        textAlign: TextAlign.center,
                        style: HmTypography.base(
                          size: 13,
                          color: HmColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      HmPrimaryButton(
                        label: status == MembershipStatus.active
                            ? 'Continue'
                            : 'Refresh status',
                        onPressed: () async {
                          ref.invalidate(currentMembershipProvider);
                          final latest = await ref.read(
                            currentMembershipProvider.future,
                          );
                          if (context.mounted &&
                              latest != null &&
                              latest.status == MembershipStatus.active) {
                            context.go(latest.role.homeRoute);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      HmOutlinedButton(
                        label: 'Sign out',
                        icon: HmIcon.signOut,
                        onPressed: () async {
                          await ref.read(authRepositoryProvider).signOut();
                          if (context.mounted) context.go('/sign-in');
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// SUP-5: First Organization Setup for an authorized, server-bootstrapped Super Admin.
class SetupOrganizationScreen extends ConsumerStatefulWidget {
  const SetupOrganizationScreen({super.key});

  @override
  ConsumerState<SetupOrganizationScreen> createState() =>
      _SetupOrganizationScreenState();
}

class _SetupOrganizationScreenState
    extends ConsumerState<SetupOrganizationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _orgNameCtrl = TextEditingController();
  final _orgCodeCtrl = TextEditingController();
  final _timezoneCtrl = TextEditingController(text: 'Asia/Kolkata');
  final _currencyCodeCtrl = TextEditingController(text: 'INR');
  final _currencySymbolCtrl = TextEditingController(text: '₹');
  final _hostelNameCtrl = TextEditingController();
  final _hostelCodeCtrl = TextEditingController();
  final _hostelLocationCtrl = TextEditingController();
  final _blockNameCtrl = TextEditingController(text: 'Block A');
  final _floorsCtrl = TextEditingController(text: '2');
  final _roomsCtrl = TextEditingController(text: '4');
  final _bedsCtrl = TextEditingController(text: '2');
  final _wardenPhoneCtrl = TextEditingController();
  final _officePhoneCtrl = TextEditingController();
  final _bootstrapTokenCtrl = TextEditingController();
  bool _claimingToken = false;
  bool _bootstrapClaimed = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _orgNameCtrl,
      _orgCodeCtrl,
      _timezoneCtrl,
      _currencyCodeCtrl,
      _currencySymbolCtrl,
      _hostelNameCtrl,
      _hostelCodeCtrl,
      _hostelLocationCtrl,
      _blockNameCtrl,
      _floorsCtrl,
      _roomsCtrl,
      _bedsCtrl,
      _wardenPhoneCtrl,
      _officePhoneCtrl,
      _bootstrapTokenCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _claimBootstrap() async {
    final token = _bootstrapTokenCtrl.text.trim();
    if (token.length < 16) {
      setState(() => _error = 'Enter a valid one-time bootstrap token.');
      return;
    }
    setState(() {
      _claimingToken = true;
      _error = null;
    });
    try {
      await ref
          .read(profileMembershipRepositoryProvider)
          .claimBootstrapToken(token);
      if (mounted) {
        setState(() => _bootstrapClaimed = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Administrator bootstrap authorized. Complete organization details below.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _claimingToken = false);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(profileMembershipRepositoryProvider)
          .bootstrapOrganization(
            name: _orgNameCtrl.text,
            code: _orgCodeCtrl.text,
            timezone: _timezoneCtrl.text,
            currencyCode: _currencyCodeCtrl.text,
            currencySymbol: _currencySymbolCtrl.text,
            firstHostelName: _hostelNameCtrl.text,
            firstHostelCode: _hostelCodeCtrl.text,
            firstHostelLocation: _hostelLocationCtrl.text,
            firstBlockName: _blockNameCtrl.text,
            floorCount: int.tryParse(_floorsCtrl.text) ?? 2,
            roomsPerFloor: int.tryParse(_roomsCtrl.text) ?? 4,
            bedsPerRoom: int.tryParse(_bedsCtrl.text) ?? 2,
            wardenPhone: _wardenPhoneCtrl.text,
            officePhone: _officePhoneCtrl.text,
          );
      ref.invalidate(currentMembershipProvider);
      if (!mounted) return;
      context.go('/admin/overview');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(authRepositoryProvider).currentUserId;

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Initial organization setup')),
      body: Center(
        child: SingleChildScrollView(
          padding: HmSpacing.screenPadding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: HmCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Configure institution & first hostel',
                      style: HmTypography.base(
                        size: 20,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Only a server-authorized administrator account can complete initial campus setup. First public sign-up never grants admin privileges.',
                      style: HmTypography.base(
                        size: 13,
                        color: HmColors.textSecondary,
                      ),
                    ),
                    if (userId == null) ...[
                      const SizedBox(height: 16),
                      const HmUnavailableBanner(
                        title: 'Sign in required',
                        message:
                            'Sign in with your verified institutional email before redeeming a bootstrap token and creating the organization.',
                      ),
                    ] else ...[
                      const SizedBox(height: 16),
                      HmCard(
                        color: HmColors.surfaceMuted,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Step 1: Redeem one-time bootstrap token',
                              style: HmTypography.base(
                                size: 14,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'If your account has not yet consumed the server-side bootstrap token, enter it below. Skip if already authorized via CLI.',
                              style: HmTypography.base(
                                size: 12,
                                color: HmColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            HmTextField(
                              controller: _bootstrapTokenCtrl,
                              label: 'One-time bootstrap token',
                              hintText: 'Paste operator-issued secret',
                              prefixIcon: HmIcon.shield,
                              obscureText: true,
                            ),
                            const SizedBox(height: 10),
                            HmOutlinedButton(
                              label: _bootstrapClaimed
                                  ? 'Bootstrap Authorized'
                                  : _claimingToken
                                  ? 'Authorizing...'
                                  : 'Authorize Super Admin',
                              icon: HmIcon.shield,
                              onPressed: _claimingToken || _bootstrapClaimed
                                  ? null
                                  : _claimBootstrap,
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      HmErrorView(title: 'Setup rejected', message: _error!),
                    ],
                    const SizedBox(height: 16),
                    HmTextField(
                      controller: _orgNameCtrl,
                      label: 'Organization / Institution name',
                      hintText: 'Enter institution name',
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Required.' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: HmTextField(
                            controller: _orgCodeCtrl,
                            label: 'Institution code',
                            hintText: 'INST01',
                            validator: (v) =>
                                (v ?? '').trim().isEmpty ? 'Required.' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: HmTextField(
                            controller: _timezoneCtrl,
                            label: 'Timezone',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: HmTextField(
                            controller: _currencyCodeCtrl,
                            label: 'Currency code',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: HmTextField(
                            controller: _currencySymbolCtrl,
                            label: 'Currency symbol',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                    HmTextField(
                      controller: _hostelNameCtrl,
                      label: 'First hostel name',
                      hintText: 'Enter hostel name',
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Required.' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: HmTextField(
                            controller: _hostelCodeCtrl,
                            label: 'Hostel code',
                            hintText: 'H1',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: HmTextField(
                            controller: _blockNameCtrl,
                            label: 'First block name',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    HmTextField(
                      controller: _hostelLocationCtrl,
                      label: 'Campus zone / location',
                      hintText: 'Campus location',
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: HmTextField(
                            controller: _floorsCtrl,
                            label: 'Floors',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: HmTextField(
                            controller: _roomsCtrl,
                            label: 'Rooms / floor',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: HmTextField(
                            controller: _bedsCtrl,
                            label: 'Beds / room',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: HmTextField(
                            controller: _wardenPhoneCtrl,
                            label: 'Warden emergency phone',
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: HmTextField(
                            controller: _officePhoneCtrl,
                            label: 'Hostel office phone',
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    HmPrimaryButton(
                      label: 'Create organization & hostel',
                      isLoading: _submitting,
                      onPressed: userId == null ? null : _submit,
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
