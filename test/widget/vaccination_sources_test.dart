import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      100,
      maxScrolls: 150,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  }
  await tester.pumpAndSettle();
}

Future<void> _openSources(WidgetTester tester, AppDatabase database) async {
  await seedVaccinationSchedule(database);
  await createFamilyWithChild(database, dateOfBirth: DateTime(2026, 1, 15));
  await pumpSemaforoApp(
    tester,
    onboardingCompleted: true,
    database: database,
    overrides: [
      todayProvider.overrideWithValue(CalendarDate(2026, 12, 16)),
    ],
  );
  await tester.scrollUntilVisible(find.text('Vacunas'), 300);
  await tester.tap(find.text('Vacunas'));
  await tester.pumpAndSettle();
  await _reveal(tester, find.text('Fuentes del esquema'));
  await tester.tap(find.text('Fuentes del esquema'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sources screen shows active metadata, restrictions and 2027', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await _openSources(tester, database);

    expect(find.text('Fuentes del esquema'), findsOneWidget);
    expect(
      find.text(
        'Transcripción de la Tabla N.º 3 y estado de vigencia de las versiones del esquema.',
      ),
      findsOneWidget,
    );
    expect(find.text('Versión activa'), findsOneWidget);
    expect(find.text('bo-pai-2022'), findsWidgets);
    expect(
      find.text('Ministerio de Salud y Deportes — PAI Familiar y Comunitaria'),
      findsOneWidget,
    );
    expect(find.text('3.ª'), findsOneWidget);
    expect(find.text('2022'), findsWidgets);
    expect(
      find.text(
        'R.M. N.º 0042; Serie Documental Técnico-Normativa N.º 501; Depósito Legal 4-1-24-2022 P.O.',
      ),
      findsOneWidget,
    );
    expect(find.text('docs/phase3/Manual_Tecnico_Pai_2022.pdf'), findsOneWidget);
    await _reveal(tester, find.text('Transcripción contrastada con el PDF'));
    expect(find.text('Transcripción contrastada con el PDF'), findsOneWidget);
    await _reveal(tester, find.text('bo-pai-2027-announced'));
    expect(find.text('bo-pai-2027-announced'), findsOneWidget);
    expect(find.text('Anunciado, no vigente'), findsWidgets);
    await _reveal(tester, find.text('Sin fecha efectiva establecida'));
    expect(
      find.text('Sin fecha efectiva establecida'),
      findsOneWidget,
    );
    await _reveal(
      tester,
      find.text(
        'Esta versión no es seleccionable y no contiene dosis operativas.',
      ),
    );
    expect(
      find.text(
        'Esta versión no es seleccionable y no contiene dosis operativas.',
      ),
      findsOneWidget,
    );

    await _reveal(tester, find.text('Restricciones organizativas de la fuente'));
    expect(
      find.text(
        'Estas dosis no se evalúan automáticamente porque la fuente no permite establecer una regla segura. No implican contraindicación, prohibición ni indicación clínica.',
      ),
      findsOneWidget,
    );
    await _reveal(
      tester,
      find.text('Secuencia de dosis no documentada en la fuente: 5'),
    );
    expect(
      find.text('Secuencia de dosis no documentada en la fuente: 5'),
      findsOneWidget,
    );
    expect(
      find.text('Límite por producto no establecido en la fuente: 2'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Relación entre el calendario y la campaña no establecida en la fuente: 3',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Indicación de administración conjunta con SRP no verificada en la fuente: 1',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Asignación del intervalo a esta dosis no confirmada en la fuente: 1',
      ),
      findsOneWidget,
    );

    await _reveal(tester, find.text('Tabla N.º 3: 35 filas por vacuna'));
    expect(find.text('Tabla N.º 3: 35 filas por vacuna'), findsOneWidget);
    await _reveal(tester, find.text('Fila 1 · Única · p. 53'));
    expect(find.text('Fila 1 · Única · p. 53'), findsOneWidget);
    expect(find.text('En el calendario infantil 0–59 meses'), findsWidgets);

    await _reveal(tester, find.text('Fila 7 · Primera · p. 54'));
    expect(find.text('Fila 7 · Primera · p. 54'), findsOneWidget);
    expect(
      find.text(
        'Restricción organizativa: Secuencia de dosis no documentada en la fuente',
      ),
      findsWidgets,
    );

    await _reveal(tester, find.text('Fila 35 · Dos dosis · p. 56'));
    expect(find.text('Fila 35 · Dos dosis · p. 56'), findsOneWidget);
    expect(
      find.text('Fuera del calendario infantil 0–59 meses'),
      findsWidgets,
    );

    expect(find.text('Registrar'), findsNothing);
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Eliminar'), findsNothing);
    expect(find.text('Historial'), findsNothing);
    expect(find.text('Carné'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
