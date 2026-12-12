import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/services/app_settings_controller.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/illustrations/breathing_illustration.dart';
import '../../../core/widgets/illustrations/family_protection_illustration.dart';
import '../../../core/widgets/illustrations/semaphore_illustration.dart';
import '../../../l10n/generated/app_localizations.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _pageCount = 3;

  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _acknowledged = false;
  bool _isCompleting = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_currentPage < _pageCount - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    await _finish();
  }

  Future<void> _back() async {
    if (_currentPage == 0) {
      return;
    }
    await _pageController.previousPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish() async {
    if (!_acknowledged) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.onboardingAcknowledgmentRequired),
          ),
        );
      return;
    }

    setState(() => _isCompleting = true);
    try {
      await ref
          .read(appSettingsProvider.notifier)
          .completeOnboarding();
      if (!mounted) {
        return;
      }
      context.go(AppRoutes.home);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _isCompleting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.onboardingSaveError)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: BrandLockup(
                          title: l10n.appName,
                          subtitle: l10n.appTagline,
                          markSize: 40,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          l10n.onboardingStepLabel(
                            _currentPage + 1,
                            _pageCount,
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: (int page) {
                        setState(() => _currentPage = page);
                      },
                      children: <Widget>[
                        _OnboardingPage(
                          eyebrow: l10n.onboardingWelcomeEyebrow,
                          title: l10n.onboardingWelcomeTitle,
                          body: l10n.onboardingWelcomeBody,
                          illustration: BreathingIllustration(
                            semanticLabel:
                                l10n.onboardingWelcomeIllustrationSemantics,
                          ),
                        ),
                        _OnboardingPage(
                          eyebrow: l10n.onboardingSemaphoreEyebrow,
                          title: l10n.onboardingSemaphoreTitle,
                          body: l10n.onboardingSemaphoreBody,
                          illustration: SemaphoreIllustration(
                            semanticLabel:
                                l10n.onboardingSemaphoreIllustrationSemantics,
                          ),
                          extra: Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: <Widget>[
                              AppBadge(
                                label: l10n.dashboardSemaphoreGreen,
                                tone: AppBadgeTone.success,
                                icon: Icons.check_circle_outline_rounded,
                              ),
                              AppBadge(
                                label: l10n.dashboardSemaphoreYellow,
                                tone: AppBadgeTone.warning,
                                icon: Icons.visibility_outlined,
                              ),
                              AppBadge(
                                label: l10n.dashboardSemaphoreRed,
                                tone: AppBadgeTone.danger,
                                icon: Icons.priority_high_rounded,
                              ),
                            ],
                          ),
                        ),
                        _OnboardingPage(
                          eyebrow: l10n.onboardingPrivacyEyebrow,
                          title: l10n.onboardingPrivacyTitle,
                          body: l10n.onboardingPrivacyBody,
                          illustration: FamilyProtectionIllustration(
                            semanticLabel:
                                l10n.onboardingPrivacyIllustrationSemantics,
                          ),
                          extra: _AcknowledgmentTile(
                            value: _acknowledged,
                            onChanged: (bool value) {
                              setState(() => _acknowledged = value);
                            },
                            text: l10n.onboardingAcknowledgment,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _ProgressDots(
                    count: _pageCount,
                    current: _currentPage,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: <Widget>[
                      if (_currentPage > 0)
                        IconButton(
                          onPressed: _isCompleting ? null : _back,
                          tooltip: l10n.actionBack,
                          icon: const Icon(Icons.arrow_back_rounded),
                          style: IconButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surfaceContainer,
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            minimumSize: const Size(48, 48),
                          ),
                        )
                      else
                        const SizedBox(width: 48, height: 48),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: AppButton(
                            label: _currentPage == _pageCount - 1
                                ? l10n.actionStart
                                : l10n.actionContinue,
                            onPressed: _isCompleting ? null : _next,
                            isLoading: _isCompleting,
                            icon: _currentPage == _pageCount - 1
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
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
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.illustration,
    this.extra,
  });

  final String eyebrow;
  final String title;
  final String body;
  final Widget illustration;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: illustration,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            eyebrow,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.primary,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(title, style: theme.textTheme.displaySmall),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (extra != null) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            extra!,
          ],
        ],
      ),
    );
  }
}

class _AcknowledgmentTile extends StatelessWidget {
  const _AcknowledgmentTile({
    required this.value,
    required this.onChanged,
    required this.text,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(
          color: value
              ? scheme.primary.withValues(alpha: 0.4)
              : scheme.outlineVariant,
        ),
      ),
      child: CheckboxListTile(
        value: value,
        onChanged: (bool? next) => onChanged(next ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        title: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      label: context.l10n.onboardingStepLabel(current + 1, count),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          for (int index = 0; index < count; index++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: index == current ? 26 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: index == current
                    ? scheme.primary
                    : scheme.outlineVariant,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
        ],
      ),
    );
  }
}
