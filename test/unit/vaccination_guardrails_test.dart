import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('D17 wording guardrails hold for status/count labels', () {
    final Map<String, dynamic> arb =
        jsonDecode(File('lib/l10n/app_es.arb').readAsStringSync())
            as Map<String, dynamic>;
    expect(
      arb['moduleVaccinationDescription'],
      'Calendario, dosis registradas y estados por revisar.',
    );

    final List<String> forbiddenStems = <String>[
      'puede vacun',
      'no vacune',
      'espere',
      'atrasad',
      'vencid',
      'inválid',
      'protegid',
      'inmun',
      'listo para',
      'ya toca',
    ];
    final RegExp labelKeyPattern = RegExp(
      r'^(vaccinationStatus|vaccinationBucket|vaccinationCalendarFilter)',
    );

    for (final MapEntry<String, dynamic> entry in arb.entries) {
      final String key = entry.key;
      if (key.startsWith('@') ||
          key == 'vaccinationProgressDisclaimer' ||
          key.endsWith('Explanation') ||
          !labelKeyPattern.hasMatch(key)) {
        continue;
      }
      final String value = (entry.value as String).toLowerCase();
      for (final String stem in forbiddenStems) {
        expect(
          value,
          isNot(contains(stem)),
          reason: 'Forbidden stem "$stem" found in label key $key',
        );
      }
    }

    expect(
      arb['vaccinationStatusCompletedNeedsReview'],
      'Registrada · datos por revisar',
    );
    expect(
      arb['vaccinationStatusRequiresProfessionalReview'],
      'Requiere revisión profesional',
    );
  });

  test('D15 manifest keeps backup disabled and adds no permissions', () {
    final String manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, isNot(contains('uses-permission')));
  });
}
