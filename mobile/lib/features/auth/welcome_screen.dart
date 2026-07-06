import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/deployment_choice_card.dart';
import '../../shared/widgets/sprout_wordmark.dart';

/// Step 0 — Sprout Cloud vs Connect to my server (DESIGN.md §10 screen 0).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              const SproutWordmark(),
              const SizedBox(height: 36),
              Text(
                'How do you want to run Sprout?',
                textAlign: TextAlign.center,
                style: SproutFonts.body(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 16),
              DeploymentChoiceCard(
                title: 'Sprout Cloud',
                subtitle: 'We host your budget — same app, no server setup.',
                icon: Icons.cloud_outlined,
                iconBackground: colors.incomeTint,
                iconForeground: colors.income,
                onTap: () => context.push('/auth/cloud'),
              ),
              const SizedBox(height: 12),
              DeploymentChoiceCard(
                title: 'Connect to my server',
                subtitle: 'Your data stays on your NAS, VM, or homelab.',
                icon: Icons.dns_outlined,
                iconBackground: colors.slateTint,
                iconForeground: colors.slate,
                onTap: () => context.push('/auth/self-host'),
              ),
              const Spacer(flex: 3),
              GestureDetector(
                onTap: () => context.push('/auth/cloud?mode=signin'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text.rich(
                    TextSpan(
                      style: SproutFonts.body(
                        fontSize: 13,
                        color: colors.inkSoft,
                      ),
                      children: [
                        const TextSpan(text: 'Already have an account? '),
                        TextSpan(
                          text: 'Sign in',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: colors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
