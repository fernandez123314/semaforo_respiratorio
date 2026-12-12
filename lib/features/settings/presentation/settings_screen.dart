import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/services/app_settings_controller.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppSettings settings = ref.watch(appSettingsProvider);

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: goBack,
          tooltip: l10n.semanticsBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(l10n.settingsTitle),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.xxl,
              ),
              children: <Widget>[
                AppSectionHeader(
                  title: l10n.settingsAppearanceTitle,
                  subtitle: l10n.settingsAppearanceSubtitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    child: Column(
                      children: <Widget>[
                        _SettingsTile(
                          icon: Icons.brightness_auto_rounded,
                          title: l10n.settingsThemeSystem,
                          subtitle: l10n.settingsThemeSystemDescription,
                          selected: settings.themeMode == ThemeMode.system,
                          onTap: () {
                            ref
                                .read(appSettingsProvider.notifier)
                                .setThemeMode(ThemeMode.system);
                          },
                        ),
                        _SettingsDivider(color: scheme.outlineVariant),
                        _SettingsTile(
                          icon: Icons.light_mode_outlined,
                          title: l10n.settingsThemeLight,
                          subtitle: l10n.settingsThemeLightDescription,
                          selected: settings.themeMode == ThemeMode.light,
                          onTap: () {
                            ref
                                .read(appSettingsProvider.notifier)
                                .setThemeMode(ThemeMode.light);
                          },
                        ),
                        _SettingsDivider(color: scheme.outlineVariant),
                        _SettingsTile(
                          icon: Icons.dark_mode_outlined,
                          title: l10n.settingsThemeDark,
                          subtitle: l10n.settingsThemeDarkDescription,
                          selected: settings.themeMode == ThemeMode.dark,
                          onTap: () {
                            ref
                                .read(appSettingsProvider.notifier)
                                .setThemeMode(ThemeMode.dark);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppSectionHeader(
                  title: l10n.settingsLanguageTitle,
                  subtitle: l10n.settingsLanguageSubtitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    child: Column(
                      children: <Widget>[
                        _SettingsTile(
                          icon: Icons.translate_rounded,
                          title: l10n.settingsSpanish,
                          subtitle: l10n.settingsSpanishDescription,
                          selected: true,
                          onTap: () {},
                        ),
                        _SettingsDivider(color: scheme.outlineVariant),
                        _SettingsTile(
                          icon: Icons.record_voice_over_outlined,
                          title: l10n.settingsQuechua,
                          subtitle: l10n.settingsQuechuaDescription,
                          selected: false,
                          enabled: false,
                          trailing: AppBadge(
                            label: l10n.settingsQuechuaPending,
                            icon: Icons.hourglass_top_rounded,
                            tone: AppBadgeTone.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppSectionHeader(title: l10n.settingsPrivacyTitle),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  color: scheme.surfaceContainerLow,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadii.sm),
                        ),
                        child: Icon(
                          Icons.lock_outline_rounded,
                          size: 19,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.settingsPrivacyBody,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppSectionHeader(title: l10n.settingsScopeTitle),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.health_and_safety_outlined,
                        size: 22,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.settingsScopeBody,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppSectionHeader(title: l10n.settingsAboutTitle),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          BrandMark(size: 44),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  l10n.appName,
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  l10n.appTagline,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.settingsAboutBody,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: <Widget>[
                          Text(
                            l10n.settingsVersionLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${AppConstants.appVersion} (${AppConstants.appBuildNumber})',
                            style: theme.textTheme.labelMedium,
                          ),
                          const Spacer(),
                          Text(
                            l10n.settingsNoAccount,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    this.enabled = true,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color foreground = enabled
        ? scheme.onSurface
        : scheme.onSurface.withValues(alpha: 0.45);

    return Semantics(
      selected: selected,
      enabled: enabled,
      button: true,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 2,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: enabled
                      ? scheme.surfaceContainerLow
                      : scheme.surfaceContainerLow.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: enabled ? scheme.primary : foreground,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: enabled
                            ? scheme.onSurfaceVariant
                            : scheme.onSurfaceVariant.withValues(alpha: 0.55),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              trailing ??
                  (selected
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: scheme.primary,
                          size: 22,
                        )
                      : const SizedBox(width: 22)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: AppSpacing.md + 38 + AppSpacing.sm,
      endIndent: AppSpacing.md,
      color: color,
    );
  }
}
