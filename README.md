# Semáforo Respiratorio

**Crecer protegido.**

Semáforo Respiratorio is an Android-first pediatric respiratory health education
and prevention application for families in Bolivia. It is designed for parents
and legal guardians of children from birth to 59 months.

The product is built as an offline-first Flutter application with Spanish as the
default language. Quechua is planned as an additional language after professional
linguistic and medical validation.

> **Medical safety**
>
> The application is educational. It does not diagnose pneumonia, does not rule
> out disease, and does not replace assessment by a healthcare professional.
> Clinical content and thresholds will only be added after validating official
> sources in later phases.

---

## Current status

**Phase 1 — Foundation and premium design**

Implemented in this phase:

- Feature-first Flutter architecture.
- Centralized design system with light and dark themes.
- Bundled Plus Jakarta Sans typography.
- Reusable buttons, cards, badges, fields, dialogs, loaders, empty states,
  error states, page headers, and navigation components.
- Three-step onboarding with an educational acknowledgment.
- Responsive application shell: bottom navigation on phones, navigation rail on
  wider screens.
- Initial dashboard with custom vector illustrations.
- Educational traffic-light preview without diagnostic claims.
- Educational library preview.
- Family module preview.
- Clear “in preparation” module screens.
- Settings for appearance, language, privacy, scope, and app information.
- Spanish localization through generated ARB resources.
- Local persistence of onboarding, theme, and language preferences.
- Unit and widget tests.
- Android display name and branded splash background.

Not implemented yet:

- Child and guardian profiles.
- SQLite database.
- Vaccination calendar and digital vaccination card.
- Validated clinical content and emergency guidance.
- Parent education articles.
- Household risk assessment.
- Growth tracking and WHO charts.
- Local notifications.
- Healthcare facility directory and maps.
- PDF preventive passport.
- Multimedia downloads.
- Official educational search.
- Quechua UI activation.

These modules are visible only as clearly labeled previews. No placeholder screen
simulates records or clinical functionality.

---

## Privacy implemented in Phase 1

Only the following values are stored locally with `shared_preferences`:

- Whether onboarding was completed.
- Selected appearance mode.
- Selected language.

No account is required. No child or guardian data is collected in this phase.
No data is sent to external servers. The Android release manifest does not request
network, notification, camera, storage, or location permissions.

Uninstalling the application removes locally stored preferences unless the
Android backup system restores them.

---

## Architecture

```text
lib/
  main.dart
  app/
    app.dart
    router.dart
  core/
    constants/
    l10n/
    services/
    theme/
    widgets/
      illustrations/
  features/
    dashboard/
    onboarding/
    shell/
    traffic_light/
    learn/
    family/
    module_preview/
    settings/
    error/
  l10n/
    app_es.arb
    generated/
test/
  helpers/
  unit/
  widget/
```

Key decisions:

- **Riverpod 3** for state management, with small focused providers.
- **GoRouter** with `StatefulShellRoute.indexedStack` for persistent tab state.
- **Generated ARB localization**; all user-facing strings live in `app_es.arb`.
- **Design tokens** for color, status, spacing, radii, shadows, and typography.
- **ThemeExtension** for semantic green, amber, and red educational states.
- **CustomPainter illustrations** to avoid unverified stock imagery.
- **No premature data layers**: repositories and database code will be introduced
  in Phase 2 when real child data exists.

---

## Requirements

- Flutter `3.47.4` stable or compatible.
- Dart `3.13.3` or compatible.
- Android SDK `36`.
- JDK 17 or newer.
- Android device or emulator with API 24+.

## Commands

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run -d emulator-5554
flutter build apk --debug
```

If Android SDK licenses have not been accepted:

```powershell
flutter doctor --android-licenses
```

This command opens the Android license prompt and records acceptance in the
local Android SDK installation. It does not modify this project.

---

## Localization

- Source language: Latin American Spanish (`lib/l10n/app_es.arb`).
- Quechua remains disabled in Settings as “Quechua — en validación”.
- Activation requires reviewed translations by qualified Quechua speakers and
  healthcare professionals, as planned for Phase 11.

---

## Fonts

The application bundles **Plus Jakarta Sans** under the SIL Open Font License.
The license text is available at `assets/fonts/OFL.txt`.

---

## Planned phases

1. Foundation and premium design — **completed**
2. Family and child profiles
3. Vaccination
4. Respiratory traffic light
5. Parent education and risk factors
6. Growth monitoring
7. Multimedia and offline content
8. Healthcare facility directory
9. Official educational search
10. Preventive passport
11. Localization and accessibility validation
12. Final testing and release preparation

Phase 2 requires explicit authorization before work begins.

---

## License and institutional use

Application code is private and unpublished. Medical and educational content must
retain its official source, publication date, version, and licensing information
when added. No government integration or official endorsement is implied.
