import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';

/// Anchored to Board 01 Screen 1: Welcome Screen.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HmColors.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  const Center(child: HmBrandLogo(iconSize: 30, fontSize: 22)),
                  const SizedBox(height: 18),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        HmAssets.campusWelcome,
                        fit: BoxFit.cover,
                        semanticLabel: 'University campus hostel building',
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Hostel life,\nsimplified',
                    style: HmTypography.base(
                      size: 30,
                      weight: FontWeight.w700,
                      color: HmColors.textPrimary,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Manage your stay, services, mess, and notices — all in one place for a better hostel experience.',
                    style: HmTypography.base(
                      size: 14,
                      color: HmColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  HmPrimaryButton(
                    label: 'Get started',
                    onPressed: () => context.go('/sign-in'),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
