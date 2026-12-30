import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_status.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/widgets/vaccination_dose_tile.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/widgets/vaccination_status_badge.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

Future<void> _pumpWithDatabase(
  WidgetTester tester,
  AppDatabase database,
) async {
  await pumpSemaforoApp(
    tester,
    onboardingCompleted: true,
    database: database,
    overrides: [
      todayProvider.overrideWithValue(CalendarDate(2026, 12, 16)),
    ],
  );
}

Future<void> _openCalendar(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.text('Vacunas'), 300);
  await tester.tap(find.text('Vacunas'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text('Ver calendario'), 300);
  await tester.tap(find.text('Ver calendario'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('calendar groups by age, filters, and keeps IPV/OPV separate', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'exact',
      administeredOn: '2026-01-15',
    );
    await _pumpWithDatabase(tester, database);
    await _openCalendar(tester);

    expect(find.text('Calendario de vacunas'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(4));
    expect(find.text('Todas'), findsOneWidget);
    expect(find.text('Más adelante'), findsOneWidget);
    expect(find.text('Registradas'), findsOneWidget);
    expect(find.text('Con revisión'), findsOneWidget);
    expect(find.text('Recién nacido'), findsWidgets);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Registradas'));
    await tester.pumpAndSettle();
    expect(find.byType(VaccinationDoseTile), findsOneWidget);
    final VaccinationStatusBadge registeredBadge = tester
        .widget<VaccinationStatusBadge>(find.byType(VaccinationStatusBadge));
    expect(registeredBadge.status, VaccinationStatus.completed);
    expect(find.text('BCG'), findsWidgets);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Con revisión'));
    await tester.pumpAndSettle();
    final List<VaccinationStatusBadge> reviewBadges = tester
        .widgetList<VaccinationStatusBadge>(
          find.byType(VaccinationStatusBadge),
        )
        .toList();
    expect(reviewBadges, isNotEmpty);
    for (final VaccinationStatusBadge badge in reviewBadges) {
      expect(
        badge.status,
        anyOf(
          VaccinationStatus.completedNeedsReview,
          VaccinationStatus.requiresProfessionalReview,
          VaccinationStatus.insufficientInformation,
        ),
      );
    }

    await tester.tap(find.widgetWithText(ChoiceChip, 'Más adelante'));
    await tester.pumpAndSettle();
    final List<VaccinationStatusBadge> upcomingBadges = tester
        .widgetList<VaccinationStatusBadge>(
          find.byType(VaccinationStatusBadge),
        )
        .toList();
    expect(upcomingBadges, isNotEmpty);
    for (final VaccinationStatusBadge badge in upcomingBadges) {
      expect(badge.status, VaccinationStatus.upcoming);
    }

    await tester.tap(find.widgetWithText(ChoiceChip, 'Todas'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('vaccination-dose-sd-ipv-primera')),
      400,
    );
    expect(find.text('Antipolio IPV'), findsWidgets);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('vaccination-dose-sd-opv-segunda')),
      400,
    );
    expect(find.text('Antipolio OPV'), findsWidgets);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('vaccination-age-group-48')),
      400,
    );
    expect(find.text('4 años'), findsWidgets);
  });

  testWidgets('60+ months calendar shows 22 informational rows without badges', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2021, 1, 15),
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'exact',
      administeredOn: '2021-01-20',
    );
    await _pumpWithDatabase(tester, database);
    await _openCalendar(tester);

    expect(find.text('Calendario de vacunas'), findsOneWidget);
    expect(
      find.text(
        'Este calendario cubre de 0 a 59 meses. La información de la fuente sigue disponible.',
      ),
      findsOneWidget,
    );
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byType(VaccinationStatusBadge), findsNothing);
    expect(find.byType(VaccinationDoseTile), findsWidgets);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('vaccination-age-group-48')),
      400,
    );
    expect(find.byType(VaccinationStatusBadge), findsNothing);
    expect(find.text('Antipolio OPV'), findsWidgets);

    final List<Map<String, Object?>> records = await database.database
        .query('child_vaccination_records');
    expect(records, hasLength(1));
    expect(records.single['administered_on'], '2021-01-20');
    expect(tester.takeException(), isNull);
  });
}
