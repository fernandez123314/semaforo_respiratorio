import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/guardian_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';

import '../helpers/pump_app.dart';

Future<TestAppHarness> _openFamilyTab(WidgetTester tester) async {
  final TestAppHarness harness = await pumpSemaforoApp(
    tester,
    onboardingCompleted: true,
  );
  await tester.tap(find.text('Familia'));
  await tester.pumpAndSettle();
  return harness;
}

Future<void> _dismissSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

Future<void> _createGuardian(
  WidgetTester tester, {
  String firstName = 'María',
  String lastName = 'Quispe',
}) async {
  await tester.tap(find.text('Crear perfil del cuidador'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextFormField).at(0), firstName);
  await tester.enterText(find.byType(TextFormField).at(1), lastName);
  await tester.ensureVisible(find.text('Guardar perfil'));
  await tester.tap(find.text('Guardar perfil'));
  await tester.pumpAndSettle();
  await _dismissSnackBar(tester);
}

Future<void> _openNewChildForm(WidgetTester tester) async {
  final Finder firstProfileButton = find.text('Agregar el primer perfil');
  if (firstProfileButton.evaluate().isNotEmpty) {
    await tester.tap(firstProfileButton);
  } else {
    await tester.tap(find.text('Agregar'));
  }
  await tester.pumpAndSettle();
}

Future<void> _unfocus(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Future<void> _scrollUntil(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  }
  await tester.pumpAndSettle();
}

Future<void> _scrollToBottom(WidgetTester tester, Finder within) async {
  final ScrollableState scrollable = Scrollable.of(tester.element(within));
  scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
  await tester.pumpAndSettle();
}

Future<void> _scrollToTop(WidgetTester tester, Finder within) async {
  final ScrollableState scrollable = Scrollable.of(tester.element(within));
  scrollable.position.jumpTo(scrollable.position.minScrollExtent);
  await tester.pumpAndSettle();
}

Future<void> _fillChildForm(
  WidgetTester tester, {
  String firstName = 'Ana',
  String lastName = 'Quispe',
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), firstName);
  await tester.enterText(find.byType(TextFormField).at(1), lastName);
  await _unfocus(tester);

  await tester.tap(find.text('Selecciona una fecha').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Aceptar'));
  await tester.pumpAndSettle();

  await _scrollToBottom(tester, find.text('Crear perfil'));
  await tester.tap(find.text('Femenino'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Crear perfil'));
  await tester.pumpAndSettle();
}

Future<void> _createChild(
  WidgetTester tester, {
  String firstName = 'Ana',
  String lastName = 'Quispe',
}) async {
  await _openNewChildForm(tester);
  await _fillChildForm(tester, firstName: firstName, lastName: lastName);
  await _dismissSnackBar(tester);
}

void main() {
  testWidgets(
    'guardian and child profiles can be created from the family tab',
    (WidgetTester tester) async {
      await _openFamilyTab(tester);

      expect(find.text('Comienza con tu perfil'), findsOneWidget);

      await _createGuardian(tester);

      expect(find.text('María Quispe'), findsOneWidget);
      expect(find.text('Aún no hay perfiles'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _createChild(tester);

      expect(find.text('Ana Quispe'), findsOneWidget);
      expect(find.text('Aún no hay perfiles'), findsNothing);
      expect(find.text('Perfil activo'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('guardian form shows Spanish validation errors', (
    WidgetTester tester,
  ) async {
    await _openFamilyTab(tester);
    await tester.tap(find.text('Crear perfil del cuidador'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Guardar perfil'));
    await tester.tap(find.text('Guardar perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Ingresa el nombre.'), findsOneWidget);
    expect(find.text('Ingresa el apellido.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guardian profile can be edited from the family tab', (
    WidgetTester tester,
  ) async {
    await _openFamilyTab(tester);
    await _createGuardian(tester);

    await tester.tap(find.byTooltip('Editar perfil del cuidador'));
    await tester.pumpAndSettle();

    expect(find.text('Editar perfil'), findsOneWidget);
    final TextFormField firstNameField = tester.widget<TextFormField>(
      find.byType(TextFormField).at(0),
    );
    expect(firstNameField.controller?.text, 'María');

    await tester.enterText(find.byType(TextFormField).at(0), 'Rosa');
    await _unfocus(tester);
    await tester.ensureVisible(find.text('Guardar perfil'));
    await tester.tap(find.text('Guardar perfil'));
    await tester.pumpAndSettle();
    await _dismissSnackBar(tester);

    expect(find.text('Rosa Quispe'), findsOneWidget);
    expect(find.text('María Quispe'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('child profile can be viewed and edited from its detail', (
    WidgetTester tester,
  ) async {
    await _openFamilyTab(tester);
    await _createGuardian(tester);
    await _createChild(tester);

    await tester.tap(find.text('Ana Quispe'));
    await tester.pumpAndSettle();

    expect(find.text('Datos de nacimiento'), findsOneWidget);
    expect(find.text('Fecha de nacimiento'), findsOneWidget);
    await _reveal(tester, find.text('Editar perfil'));
    expect(find.text('Editar perfil'), findsOneWidget);
    await tester.tap(find.text('Editar perfil'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Ana María');
    await _unfocus(tester);
    await _scrollToBottom(tester, find.text('Guardar cambios'));
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    await _dismissSnackBar(tester);

    final ScrollableState scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    scrollable.position.jumpTo(scrollable.position.minScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('Ana María Quispe'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('child form requires a birth date and sex', (
    WidgetTester tester,
  ) async {
    await _openFamilyTab(tester);
    await _createGuardian(tester);
    await _openNewChildForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Ana');
    await tester.enterText(find.byType(TextFormField).at(1), 'Quispe');
    await _unfocus(tester);
    await _scrollToBottom(tester, find.text('Crear perfil'));
    await tester.tap(find.text('Crear perfil'));
    await tester.pumpAndSettle();

    await _scrollToTop(tester, find.text('Crear perfil'));
    expect(find.text('Selecciona la fecha de nacimiento.'), findsOneWidget);
    expect(find.text('Selecciona una opción.'), findsOneWidget);
    expect(find.text('Nuevo perfil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selecting another child updates the active profile', (
    WidgetTester tester,
  ) async {
    final TestAppHarness harness = await _openFamilyTab(tester);
    await _createGuardian(tester);
    await _createChild(tester, firstName: 'Ana', lastName: 'Quispe');
    await _createChild(tester, firstName: 'Luis', lastName: 'Mamani');

    expect(find.text('Seleccionar'), findsOneWidget);

    await _scrollUntil(tester, find.text('Seleccionar'));
    await tester.tap(find.text('Seleccionar'));
    await tester.pumpAndSettle();

    expect(find.text('Ahora ves el perfil de Luis Mamani.'), findsOneWidget);

    final Guardian? guardian = await GuardianRepository(harness.database)
        .getGuardian();
    final List<ChildProfile> children = await ChildRepository(harness.database)
        .listChildren(guardian!.id);
    final ChildProfile luis = children.firstWhere(
      (ChildProfile child) => child.firstName == 'Luis',
    );
    expect(harness.preferences.getInt('active_child_id'), luis.id);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deleting a child asks for explicit confirmation', (
    WidgetTester tester,
  ) async {
    await _openFamilyTab(tester);
    await _createGuardian(tester);
    await _createChild(tester);

    await tester.tap(find.byTooltip('Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar perfil'), findsWidgets);
    expect(
      find.text(
        'Se eliminará el perfil de Ana Quispe y su foto de este dispositivo. '
        'Esta acción no se puede deshacer.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Ana Quispe'), findsOneWidget);

    await tester.tap(find.byTooltip('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Ana Quispe'), findsNothing);
    expect(find.text('Aún no hay perfiles'), findsOneWidget);
    expect(find.text('El perfil se eliminó.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('family screen supports large accessibility text', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(
      tester,
      onboardingCompleted: true,
      textScaleFactor: 2,
    );
    await tester.tap(find.text('Familia'));
    await tester.pumpAndSettle();

    expect(find.text('Comienza con tu perfil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
