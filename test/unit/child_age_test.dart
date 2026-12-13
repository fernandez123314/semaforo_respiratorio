import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/domain/child_presentation.dart';
import 'package:semaforo_respiratorio/l10n/generated/app_localizations.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('es'));
  });

  final DateTime now = DateTime(2026, 6, 15);

  test('formats newborns and days', () {
    expect(
      formatChildAge(DateTime(2026, 6, 15), l10n, now: now),
      'Recién nacido',
    );
    expect(formatChildAge(DateTime(2026, 6, 10), l10n, now: now), '5 días');
    expect(formatChildAge(DateTime(2026, 5, 20), l10n, now: now), '26 días');
  });

  test('formats months below two years', () {
    expect(
      formatChildAge(DateTime(2026, 5, 1), l10n, now: now),
      '1 mes',
    );
    expect(
      formatChildAge(DateTime(2024, 7, 15), l10n, now: now),
      '23 meses',
    );
  });

  test('formats years and combined years with months', () {
    expect(formatChildAge(DateTime(2024, 6, 15), l10n, now: now), '2 años');
    expect(
      formatChildAge(DateTime(2024, 3, 15), l10n, now: now),
      '2 años y 3 meses',
    );
    expect(
      formatChildAge(DateTime(2023, 5, 15), l10n, now: now),
      '3 años y 1 mes',
    );
  });

  test('uses a safe newborn label for a future date', () {
    expect(
      formatChildAge(DateTime(2026, 6, 16), l10n, now: now),
      'Recién nacido',
    );
  });

  test('localizes sex labels', () {
    expect(childSexLabel(l10n, ChildSex.female), 'Femenino');
    expect(childSexLabel(l10n, ChildSex.male), 'Masculino');
    expect(childSexLabel(l10n, ChildSex.unspecified), 'No especificado');
  });
}
