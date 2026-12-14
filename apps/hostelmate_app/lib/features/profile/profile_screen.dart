import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/models/organization_models.dart';
import '../../core/models/user_role.dart';
import '../../core/providers/app_providers.dart';

/// Anchored to Board 01 Screen 4 (Student Profile), Board 06 Screen 4 (Manager),
/// and Board 07 (Warden / Maintenance / Mess Manager / Super Admin Mobile Profiles).
class MobileProfileScreen extends ConsumerStatefulWidget {
  const MobileProfileScreen({super.key});

  @override
  ConsumerState<MobileProfileScreen> createState() =>
      _MobileProfileScreenState();
}

class _MobileProfileScreenState extends ConsumerState<MobileProfileScreen> {
  bool _uploadingAvatar = false;

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 720,
      imageQuality: 80,
    );
    if (picked == null) return;
    setState(() => _uploadingAvatar = true);
    try {
      final bytes = await picked.readAsBytes();
      final mime =
          picked.mimeType ??
          (picked.name.endsWith('.png') ? 'image/png' : 'image/jpeg');
      await ref
          .read(profileMembershipRepositoryProvider)
          .uploadAvatar(bytes, mime);
      ref.invalidate(currentProfileProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Avatar upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _editPersonalDetails(Profile profile) async {
    final nameCtrl = TextEditingController(text: profile.fullName);
    final phoneCtrl = TextEditingController(text: profile.phone ?? '');
    final programCtrl = TextEditingController(text: profile.program ?? '');
    final rollCtrl = TextEditingController(text: profile.studentRollNo ?? '');
    final batchCtrl = TextEditingController(text: profile.batch ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Personal details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HmTextField(controller: nameCtrl, label: 'Full name'),
              const SizedBox(height: 10),
              HmTextField(
                controller: phoneCtrl,
                label: 'Contact phone',
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 10),
              HmTextField(controller: rollCtrl, label: 'Roll / ID number'),
              const SizedBox(height: 10),
              HmTextField(
                controller: programCtrl,
                label: 'Program / Role title',
              ),
              const SizedBox(height: 10),
              HmTextField(controller: batchCtrl, label: 'Batch'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      try {
        await ref
            .read(profileMembershipRepositoryProvider)
            .updateMyProfile(
              fullName: nameCtrl.text,
              phone: phoneCtrl.text,
              program: programCtrl.text,
              studentRollNo: rollCtrl.text,
              batch: batchCtrl.text,
            );
        ref.invalidate(currentProfileProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Profile update failed: $e')));
        }
      }
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
    programCtrl.dispose();
    rollCtrl.dispose();
    batchCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    final membershipAsync = ref.watch(currentMembershipProvider);

    return profileAsync.when(
      loading: () => const HmLoadingView(message: 'Loading profile...'),
      error: (e, _) => Padding(
        padding: HmSpacing.screenPadding,
        child: HmErrorView(
          title: 'Could not load profile',
          message: e.toString(),
          onRetry: () => ref.invalidate(currentProfileProvider),
        ),
      ),
      data: (profile) {
        final membership = membershipAsync.valueOrNull;
        final role = membership?.role ?? UserRole.student;

        if (profile == null) {
          return Padding(
            padding: HmSpacing.screenPadding,
            child: HmEmptyState(
              title: 'Profile unavailable',
              message: 'Sign in again to load your profile record.',
              actionLabel: 'Sign out',
              onAction: () async {
                await ref.read(authRepositoryProvider).signOut();
                if (context.mounted) context.go('/sign-in');
              },
            ),
          );
        }

        if (role.isStaff) {
          return _StaffMobileProfileBody(
            profile: profile,
            membership: membership!,
            onEditDetails: () => _editPersonalDetails(profile),
            onSignOut: () => _signOut(context),
          );
        }

        return ListView(
          padding: HmSpacing.screenPadding,
          children: [
            Text(
              'My Profile',
              style: HmTypography.base(size: 20, weight: FontWeight.w700),
            ),
            const SizedBox(height: 18),
            Center(
              child: Stack(
                children: [
                  HmAvatar(
                    fullName: profile.fullName,
                    imageUrl: profile.avatarUrl,
                    size: 96,
                    showBorder: true,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: InkWell(
                      onTap: _uploadingAvatar ? null : _pickAndUploadAvatar,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: HmColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: HmColors.surface, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: _uploadingAvatar
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: HmColors.textOnPrimary,
                                ),
                              )
                            : const HmSvgIcon(
                                HmIcon.camera,
                                size: 16,
                                color: HmColors.textOnPrimary,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              profile.fullName,
              textAlign: TextAlign.center,
              style: HmTypography.base(size: 20, weight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                HmStatusPill(
                  label: role.displayLabel,
                  leading: const HmSvgIcon(HmIcon.profile, size: 14),
                ),
                if (membership?.roomNumber != null)
                  HmStatusPill(
                    label: membership!.roomNumber!,
                    leading: const HmSvgIcon(HmIcon.bed, size: 14),
                  ),
                if (profile.program != null && profile.program!.isNotEmpty)
                  HmStatusPill(label: profile.program!),
              ],
            ),
            const SizedBox(height: 18),
            HmCard(
              borderColor: HmColors.primary,
              onTap: () => context.push('/student/id'),
              child: Row(
                children: [
                  const HmSvgIcon(HmIcon.digitalId, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'View digital ID',
                      style: HmTypography.base(
                        size: 15,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const HmSvgIcon(
                    HmIcon.chevronRight,
                    size: 18,
                    color: HmColors.textPrimary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            HmCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                children: [
                  HmListRow(
                    icon: HmIcon.profile,
                    title: 'Personal details',
                    subtitle: 'Name, roll number, contact, program',
                    onTap: () => _editPersonalDetails(profile),
                  ),
                  const Divider(),
                  HmListRow(
                    icon: HmIcon.bell,
                    title: 'Notifications',
                    subtitle: 'Notice and service updates',
                    onTap: () => context.go('/inbox'),
                  ),
                  const Divider(),
                  HmListRow(
                    icon: HmIcon.bed,
                    title: 'Room details',
                    subtitle: membership?.roomNumber != null
                        ? 'Room ${membership!.roomNumber}'
                        : 'Pending room assignment',
                    onTap: () => context.push('/student/room'),
                  ),
                  const Divider(),
                  HmListRow(
                    icon: HmIcon.settings,
                    title: 'Settings',
                    subtitle: 'Password reset, account & app preferences',
                    onTap: () => _openSettingsDialog(profile),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            HmCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: HmListRow(
                icon: HmIcon.signOut,
                title: 'Sign out',
                iconColor: HmColors.error,
                iconBackgroundColor: HmColors.errorSoft,
                titleColor: HmColors.error,
                onTap: () => _signOut(context),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openSettingsDialog(Profile profile) async {
    final authRepo = ref.read(authRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Account Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HmListRow(
              icon: HmIcon.mail,
              title: 'Email',
              subtitle: profile.email,
            ),
            const Divider(),
            HmListRow(
              icon: HmIcon.shield,
              title: 'Email Verification',
              subtitle: authRepo.isEmailVerified
                  ? 'Verified'
                  : 'Pending verification',
            ),
            const Divider(),
            HmListRow(
              icon: HmIcon.lock,
              title: 'Send Password Reset Email',
              subtitle: 'Receive a secure password reset link',
              onTap: () async {
                Navigator.of(ctx).pop();
                try {
                  await authRepo.sendPasswordReset(profile.email);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        'Password reset email sent to ${profile.email}.',
                      ),
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Could not send reset email: $e')),
                  );
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    await ref.read(authRepositoryProvider).signOut();
    if (context.mounted) context.go('/sign-in');
  }
}

class _StaffMobileProfileBody extends StatelessWidget {
  const _StaffMobileProfileBody({
    required this.profile,
    required this.membership,
    required this.onEditDetails,
    required this.onSignOut,
  });

  final Profile profile;
  final Membership membership;
  final VoidCallback onEditDetails;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final shortcuts = switch (membership.role) {
      UserRole.warden => [
        ('Leave Approvals', HmIcon.leave, '/warden/requests'),
        ('Attendance', HmIcon.users, '/warden/students'),
        ('Rooms', HmIcon.bed, '/warden/home'),
        ('Notices', HmIcon.notice, '/warden/home'),
      ],
      UserRole.maintenance => [
        ('My Jobs', HmIcon.repair, '/maintenance/jobs'),
        ('History', HmIcon.history, '/maintenance/history'),
        ('Shift Overview', HmIcon.calendar, '/maintenance/home'),
        ('Inbox', HmIcon.inbox, '/inbox'),
      ],
      UserRole.messManager => [
        ('Menu', HmIcon.mess, '/mess/menu'),
        ('Stock', HmIcon.stock, '/mess/stock'),
        ('Forecast', HmIcon.kitchenHat, '/mess/overview'),
        ('Waste Log', HmIcon.waste, '/mess/overview'),
      ],
      UserRole.superAdmin => [
        ('Hostels', HmIcon.building, '/admin/hostels'),
        ('Overview', HmIcon.polls, '/admin/overview'),
        ('Permissions', HmIcon.shield, '/admin/people'),
        ('Users', HmIcon.users, '/admin/people'),
      ],
      UserRole.student => const <(String, HmIcon, String)>[],
    };

    return ListView(
      padding: HmSpacing.screenPadding,
      children: [
        HmHeroBanner(
          title: profile.fullName,
          subtitle: membership.role.displayLabel,
          leading: HmAvatar(
            fullName: profile.fullName,
            imageUrl: profile.avatarUrl,
            size: 56,
            showBorder: true,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Task Shortcuts',
          style: HmTypography.base(size: 16, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < shortcuts.length; i++) ...[
              Expanded(
                child: HmQuickActionTile(
                  icon: shortcuts[i].$2,
                  label: shortcuts[i].$1,
                  compact: true,
                  onTap: () => context.go(shortcuts[i].$3),
                ),
              ),
              if (i < shortcuts.length - 1) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Duty Details',
          style: HmTypography.base(size: 16, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        HmCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            children: [
              HmListRow(
                icon: HmIcon.building,
                title: 'Assigned Scope',
                subtitle:
                    membership.hostelName ??
                    membership.organizationName ??
                    'Organization-wide',
              ),
              const Divider(),
              HmListRow(
                icon: HmIcon.clock,
                title: 'Duty Shift',
                subtitle: profile.dutyShift ?? 'Configured by administration',
              ),
              const Divider(),
              HmListRow(
                icon: HmIcon.shield,
                title: 'Membership Status',
                subtitle: membership.status.label,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Settings',
          style: HmTypography.base(size: 16, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        HmCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            children: [
              HmListRow(
                icon: HmIcon.settings,
                title: 'Profile & Role Details',
                subtitle: 'Update contact details and shift metadata',
                onTap: onEditDetails,
              ),
              const Divider(),
              HmListRow(
                icon: HmIcon.signOut,
                title: 'Sign out',
                iconColor: HmColors.error,
                iconBackgroundColor: HmColors.errorSoft,
                titleColor: HmColors.error,
                onTap: onSignOut,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
