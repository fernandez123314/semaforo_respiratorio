import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/guardian_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/schedule/vaccination_schedule_seeder.dart';

import '../helpers/pump_app.dart';

final DateTime _seedNow = DateTime.utc(2026, 12, 14, 12);

const List<String> _sourceRowIdsInOrder = <String>[
  'src-bcg-unica',
  'src-penta-primera',
  'src-penta-segunda',
  'src-penta-tercera',
  'src-penta-cuarta',
  'src-penta-quinta',
  'src-ipv-primera',
  'src-ipv-tercera',
  'src-opv-segunda',
  'src-opv-cuarta',
  'src-opv-quinta',
  'src-pneumo-primera',
  'src-pneumo-segunda',
  'src-pneumo-tercera',
  'src-rota-primera',
  'src-rota-segunda',
  'src-flu-ped-primera',
  'src-flu-ped-segunda',
  'src-flu-ped-unica',
  'src-srp-primera',
  'src-srp-segunda',
  'src-yf-unica',
  'src-vph-primera',
  'src-vph-segunda',
  'src-dt-7-9-primera',
  'src-dt-7-9-segunda',
  'src-dt-10-49-primera',
  'src-dt-10-49-segunda',
  'src-dt-10-49-tercera',
  'src-hepb-primera',
  'src-hepb-segunda',
  'src-hepb-tercera',
  'src-flu-adultos-unica',
  'src-sr-unica',
  'src-covid-dos-dosis',
];

const String _pentaConsideration =
    'Excepcionalmente se puede iniciar o completar dosis hasta los 4 años y '
    '11 meses de edad. Es importante recuperar a niños no vacunados. Se debe '
    'aplicar la dosis que corresponde sin reiniciar la vacunación. Cuando '
    'existe intervalos largos, entre una y otra dosis, existe memoria '
    'inmunológica.';

const String _bcgConsideration =
    'Se la puede administrar, hasta antes de cumplir el año de edad '
    '(hasta los 11 meses, 29 días).';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('seeds the complete 35/15/22/13 source structure', () async {
    final AppDatabase db = await _openAndSeed();
    addTearDown(db.close);

    expect(await _count(db, 'source_table_rows'), 35);
    expect(await _count(db, 'vaccines'), 15);
    expect(
      await _count(db, 'source_table_rows', where: 'in_child_calendar = 1'),
      22,
    );
    expect(
      await _count(db, 'source_table_rows', where: 'in_child_calendar = 0'),
      13,
    );
    expect(await _count(db, 'scheduled_doses'), 22);
    expect(await _count(db, 'dose_dependencies'), 6);
    expect(await _count(db, 'child_vaccination_records'), 0);
    expect(await _count(db, 'vaccination_card_attachments'), 0);
    expect(await _count(db, 'vaccination_record_events'), 0);

    final List<Map<String, Object?>> rows = await db.database.query(
      'source_table_rows',
      columns: <String>['id', 'source_row_index'],
      orderBy: 'source_row_index',
    );
    expect(
      rows.map((Map<String, Object?> row) => row['source_row_index']).toList(),
      List<int>.generate(35, (int index) => index + 1),
    );
    expect(
      rows.map((Map<String, Object?> row) => row['id']).toList(),
      _sourceRowIdsInOrder,
    );

    final List<Map<String, Object?>> distinctVaccines = await db.database
        .rawQuery('SELECT DISTINCT vaccine_id FROM source_table_rows');
    expect(distinctVaccines, hasLength(15));

    final int childRowsWithoutDose =
        (await db.database.rawQuery('''
          SELECT COUNT(*) AS c
          FROM source_table_rows s
          LEFT JOIN scheduled_doses d ON d.source_table_row_id = s.id
          WHERE s.in_child_calendar = 1 AND d.id IS NULL
        ''')).single['c']!
            as int;
    expect(childRowsWithoutDose, 0);

    final int sourceOnlyRowsWithDose =
        (await db.database.rawQuery('''
          SELECT COUNT(*) AS c
          FROM source_table_rows s
          LEFT JOIN scheduled_doses d ON d.source_table_row_id = s.id
          WHERE s.in_child_calendar = 0 AND d.id IS NOT NULL
        ''')).single['c']!
            as int;
    expect(sourceOnlyRowsWithDose, 0);
  });

  test('uses the approved 4/6/12 permissions and 12 block reasons', () async {
    final AppDatabase db = await _openAndSeed();
    addTearDown(db.close);

    expect(
      await _count(
        db,
        'scheduled_doses',
        where: "calculation_permission = 'age_only'",
      ),
      4,
    );
    expect(
      await _count(
        db,
        'scheduled_doses',
        where: "calculation_permission = 'age_and_interval'",
      ),
      6,
    );
    expect(
      await _count(
        db,
        'scheduled_doses',
        where: "calculation_permission = 'display_only'",
      ),
      12,
    );

    final List<Map<String, Object?>> displayOnly = await db.database.query(
      'scheduled_doses',
      columns: <String>['id', 'calculation_block_reason'],
      where: "calculation_permission = 'display_only'",
      orderBy: 'display_order',
    );
    expect(
      displayOnly.map((Map<String, Object?> row) => row['id']).toList(),
      <String>[
        'sd-ipv-primera',
        'sd-ipv-tercera',
        'sd-opv-segunda',
        'sd-opv-cuarta',
        'sd-opv-quinta',
        'sd-rota-primera',
        'sd-rota-segunda',
        'sd-flu-ped-primera',
        'sd-flu-ped-segunda',
        'sd-flu-ped-unica',
        'sd-srp-segunda',
        'sd-yf-unica',
      ],
    );
    expect(
      displayOnly
          .map((Map<String, Object?> row) => row['calculation_block_reason'])
          .toSet(),
      <Object?>{
        'missing_dose_sequence',
        'product_limit_unverified',
        'campaign_relationship_unverified',
        'interval_assignment_unconfirmed',
        'coadministration_guidance_unverified',
      },
    );

    final int calculableWithBlock =
        (await db.database.rawQuery('''
          SELECT COUNT(*) AS c
          FROM scheduled_doses
          WHERE calculation_permission IN ('age_only','age_and_interval')
            AND calculation_block_reason <> 'none'
        ''')).single['c']!
            as int;
    expect(calculableWithBlock, 0);

    final int displayOnlyWithoutBlock =
        (await db.database.rawQuery('''
          SELECT COUNT(*) AS c
          FROM scheduled_doses
          WHERE calculation_permission = 'display_only'
            AND calculation_block_reason = 'none'
        ''')).single['c']!
            as int;
    expect(displayOnlyWithoutBlock, 0);
  });

  test(
    'stores the active 2022 version and a dose-free 2027 announcement',
    () async {
      final AppDatabase db = await _openAndSeed();
      addTearDown(db.close);

      final Map<String, Object?> active = await _row(
        db,
        'schedule_versions',
        'bo-pai-2022',
        keyColumn: 'id',
      );
      expect(active['is_active'], 1);
      expect(active['verification_status'], 'verified_transcription');
      expect(active['edition'], '3.ª');
      expect(active['publication_year'], 2022);
      expect(active['publication_date'], '2022');
      expect(active['effective_from'], '2022');
      expect(
        active['source_document_path'],
        'docs/phase3/Manual_Tecnico_Pai_2022.pdf',
      );
      expect(active['regulatory_reference'], contains('R.M. N.º 0042'));
      expect(active['notes'], contains('No es validación clínica'));

      final Map<String, Object?> announced = await _row(
        db,
        'schedule_versions',
        'bo-pai-2027-announced',
        keyColumn: 'id',
      );
      expect(announced['is_active'], 0);
      expect(announced['verification_status'], 'announced_not_effective');
      expect(announced['publication_date'], '2026-11-17');
      expect(announced['effective_from'], isNull);
      expect(
        await _count(
          db,
          'source_table_rows',
          where: 'schedule_version_id = ?',
          args: <Object?>['bo-pai-2027-announced'],
        ),
        0,
      );
      expect(
        await _count(
          db,
          'scheduled_doses',
          where: 'schedule_version_id = ?',
          args: <Object?>['bo-pai-2027-announced'],
        ),
        0,
      );
      expect(await _count(db, 'schedule_versions', where: 'is_active = 1'), 1);
    },
  );

  test('preserves exact source text, pages and ordinals', () async {
    final AppDatabase db = await _openAndSeed();
    addTearDown(db.close);

    final Map<String, Object?> bcg = await _row(
      db,
      'source_table_rows',
      'src-bcg-unica',
      keyColumn: 'id',
    );
    expect(bcg['source_page'], 53);
    expect(bcg['vaccine_name_source'], 'BCG');
    expect(bcg['dose_label_source'], 'Única');
    expect(bcg['dose_ordinal_source'], isNull);
    expect(bcg['age_text_source'], 'Recién nacido');
    expect(bcg['interval_text_source'], isNull);
    expect(bcg['considerations_text_source'], _bcgConsideration);
    expect(bcg['in_child_calendar'], 1);
    expect(bcg['transcription_status'], 'verified_against_pdf');

    final Map<String, Object?> pentaFourth = await _row(
      db,
      'source_table_rows',
      'src-penta-cuarta',
      keyColumn: 'id',
    );
    expect(pentaFourth['source_page'], 53);
    expect(pentaFourth['dose_label_source'], 'Cuarta');
    expect(pentaFourth['dose_ordinal_source'], 4);
    expect(pentaFourth['age_text_source'], 'De 18 a 23 meses.');
    expect(pentaFourth['interval_text_source'], 'Al año de la tercera.');
    expect(pentaFourth['considerations_text_source'], _pentaConsideration);

    final Map<String, Object?> ipvThird = await _row(
      db,
      'source_table_rows',
      'src-ipv-tercera',
      keyColumn: 'id',
    );
    expect(ipvThird['source_page'], 54);
    expect(ipvThird['vaccine_name_source'], 'Antipolio IPV');
    expect(ipvThird['dose_label_source'], 'Tercera');
    expect(ipvThird['dose_ordinal_source'], 3);
    expect(ipvThird['age_text_source'], '6 meses');
    expect(ipvThird['interval_text_source'], 'A los 2 meses de la 2da.');

    final Map<String, Object?> opvSecond = await _row(
      db,
      'source_table_rows',
      'src-opv-segunda',
      keyColumn: 'id',
    );
    expect(opvSecond['vaccine_name_source'], 'Antipolio OPV');
    expect(opvSecond['dose_label_source'], 'Segunda');
    expect(opvSecond['dose_ordinal_source'], 2);
    expect(opvSecond['age_text_source'], '4 meses');
    expect(opvSecond['interval_text_source'], 'A los 2 meses de la 1ra.');

    final Map<String, Object?> srpFirst = await _row(
      db,
      'source_table_rows',
      'src-srp-primera',
      keyColumn: 'id',
    );
    expect(srpFirst['source_page'], 55);
    expect(srpFirst['interval_text_source'], isNull);
    expect(srpFirst['considerations_text_source'], contains('2 meses'));

    final Map<String, Object?> srpSecond = await _row(
      db,
      'source_table_rows',
      'src-srp-segunda',
      keyColumn: 'id',
    );
    expect(srpSecond['age_text_source'], 'De 18 a 23 meses.');
    expect(srpSecond['interval_text_source'], 'A los 6 meses de la 1ra dosis.');

    final Map<String, Object?> yellowFever = await _row(
      db,
      'source_table_rows',
      'src-yf-unica',
      keyColumn: 'id',
    );
    expect(yellowFever['age_text_source'], 'De 12 a 23 meses.');
    expect(
      yellowFever['considerations_text_source'],
      contains('hasta los 59 años'),
    );

    final Map<String, Object?> dtFirst = await _row(
      db,
      'source_table_rows',
      'src-dt-7-9-primera',
      keyColumn: 'id',
    );
    expect(dtFirst['vaccine_name_source'], 'dT (*)');
    expect(dtFirst['age_text_source'], '7 a 9 años');
    expect(dtFirst['interval_text_source'], 'Al contacto.');
    expect(dtFirst['dose_ordinal_source'], 1);
    expect(dtFirst['in_child_calendar'], 0);

    final Map<String, Object?> hepbFirst = await _row(
      db,
      'source_table_rows',
      'src-hepb-primera',
      keyColumn: 'id',
    );
    expect(
      hepbFirst['age_text_source'],
      'Personal de salud y estudiantes de ciencias de la salud de último año '
      'y personas de riesgo.',
    );
    expect(hepbFirst['interval_text_source'], 'Al contacto.');
    expect(
      hepbFirst['considerations_text_source'],
      'No se administran refuerzos.',
    );

    final Map<String, Object?> covid = await _row(
      db,
      'source_table_rows',
      'src-covid-dos-dosis',
      keyColumn: 'id',
    );
    expect(covid['source_page'], 56);
    expect(covid['vaccine_name_source'], 'Anti COVID-19 (**)');
    expect(covid['dose_label_source'], 'Dos dosis');
    expect(covid['dose_ordinal_source'], isNull);
    expect(covid['age_text_source'], 'De 18 años en adelante.');
    expect(covid['interval_text_source'], 'Dependiendo del tipo de vacuna.');
    expect(
      covid['considerations_text_source'],
      'Se priorizan grupos vulnerables.',
    );
    expect(covid['in_child_calendar'], 0);
  });

  test('keeps IPV and OPV separate without inventing ordinals', () async {
    final AppDatabase db = await _openAndSeed();
    addTearDown(db.close);

    final List<Map<String, Object?>> vaccines = await db.database.query(
      'vaccines',
      columns: <String>['id', 'in_child_catalog'],
    );
    final Set<Object?> vaccineIds = vaccines
        .map((Map<String, Object?> row) => row['id'])
        .toSet();
    expect(vaccineIds, contains('antipolio_ipv'));
    expect(vaccineIds, contains('antipolio_opv'));
    expect(vaccineIds, isNot(contains('antipolio')));

    Future<List<Map<String, Object?>>> rowsFor(String vaccineId) {
      return db.database.query(
        'source_table_rows',
        columns: <String>[
          'dose_label_source',
          'dose_ordinal_source',
          'age_text_source',
        ],
        where: 'vaccine_id = ?',
        whereArgs: <Object?>[vaccineId],
        orderBy: 'source_row_index',
      );
    }

    final List<Map<String, Object?>> ipv = await rowsFor('antipolio_ipv');
    expect(
      ipv.map((Map<String, Object?> row) => row['dose_label_source']),
      <Object?>['Primera', 'Tercera'],
    );
    expect(
      ipv.map((Map<String, Object?> row) => row['dose_ordinal_source']),
      <Object?>[1, 3],
    );
    expect(
      ipv.map((Map<String, Object?> row) => row['age_text_source']),
      <Object?>['2 meses', '6 meses'],
    );

    final List<Map<String, Object?>> opv = await rowsFor('antipolio_opv');
    expect(
      opv.map((Map<String, Object?> row) => row['dose_label_source']),
      <Object?>['Segunda', 'Cuarta', 'Quinta'],
    );
    expect(
      opv.map((Map<String, Object?> row) => row['dose_ordinal_source']),
      <Object?>[2, 4, 5],
    );
    expect(
      opv.map((Map<String, Object?> row) => row['age_text_source']),
      <Object?>['4 meses', '18 meses', '4 años'],
    );

    expect(
      await _count(
        db,
        'scheduled_doses',
        where: 'vaccine_id = ?',
        args: <Object?>['antipolio_ipv'],
      ),
      2,
    );
    expect(
      await _count(
        db,
        'scheduled_doses',
        where: 'vaccine_id = ?',
        args: <Object?>['antipolio_opv'],
      ),
      3,
    );

    final int ipvSecond =
        (await db.database.rawQuery('''
          SELECT COUNT(*) AS c
          FROM source_table_rows
          WHERE vaccine_id = 'antipolio_ipv'
            AND dose_label_source = 'Segunda'
        ''')).single['c']!
            as int;
    expect(ipvSecond, 0);

    final int opvFirst =
        (await db.database.rawQuery('''
          SELECT COUNT(*) AS c
          FROM source_table_rows
          WHERE vaccine_id = 'antipolio_opv'
            AND dose_label_source = 'Primera'
        ''')).single['c']!
            as int;
    expect(opvFirst, 0);
  });

  test('keeps SRP second dose display-only with no dependency edge', () async {
    final AppDatabase db = await _openAndSeed();
    addTearDown(db.close);

    final Map<String, Object?> dose = await _row(
      db,
      'scheduled_doses',
      'sd-srp-segunda',
      keyColumn: 'id',
    );
    expect(dose['calculation_permission'], 'display_only');
    expect(dose['calculation_block_reason'], 'interval_assignment_unconfirmed');
    expect(dose['recommended_age_start_months'], 18);
    expect(dose['recommended_age_end_months'], 23);
    expect(dose['interval_rule_status'], 'needs_review');
    expect(dose['requires_previous_dose'], 0);
    expect(dose['interpretation_notes'], isNotNull);

    expect(
      await _count(
        db,
        'dose_dependencies',
        where:
            "dose_id = 'sd-srp-segunda' OR "
            "depends_on_dose_id = 'sd-srp-segunda'",
      ),
      0,
    );

    final Map<String, Object?> source = await _row(
      db,
      'source_table_rows',
      'src-srp-segunda',
      keyColumn: 'id',
    );
    expect(source['interval_text_source'], 'A los 6 meses de la 1ra dosis.');
  });

  test(
    'leaves every upper-bound trigger NULL and all safety flags fixed',
    () async {
      final AppDatabase db = await _openAndSeed();
      addTearDown(db.close);

      expect(
        await _count(
          db,
          'scheduled_doses',
          where: 'upper_bound_review_trigger_months IS NOT NULL',
        ),
        0,
      );
      expect(
        await _count(db, 'scheduled_doses', where: 'catch_up_supported <> 0'),
        0,
      );
      expect(
        await _count(db, 'scheduled_doses', where: 'overdue_supported <> 0'),
        0,
      );

      final int invalidBoundary =
          (await db.database.rawQuery('''
          SELECT COUNT(*) AS c
          FROM scheduled_doses
          WHERE upper_bound_calculation NOT IN ('not_established','none')
        ''')).single['c']!
              as int;
      expect(invalidBoundary, 0);

      final int invalidBlock =
          (await db.database.rawQuery('''
          SELECT COUNT(*) AS c
          FROM scheduled_doses
          WHERE calculation_block_reason NOT IN (
            'none','missing_dose_sequence','product_limit_unverified',
            'campaign_relationship_unverified','interval_assignment_unconfirmed',
            'coadministration_guidance_unverified'
          )
        ''')).single['c']!
              as int;
      expect(invalidBlock, 0);
    },
  );

  test('seeds exactly the six approved dependency edges', () async {
    final AppDatabase db = await _openAndSeed();
    addTearDown(db.close);

    final List<Map<String, Object?>> edges = await db.database.query(
      'dose_dependencies',
      orderBy: 'dose_id',
    );
    expect(edges, hasLength(6));

    final Map<Object?, Object?> parents = <Object?, Object?>{
      for (final Map<String, Object?> edge in edges)
        edge['dose_id']: edge['depends_on_dose_id'],
    };
    expect(parents, <Object?, Object?>{
      'sd-penta-segunda': 'sd-penta-primera',
      'sd-penta-tercera': 'sd-penta-segunda',
      'sd-penta-cuarta': 'sd-penta-tercera',
      'sd-penta-quinta': 'sd-penta-cuarta',
      'sd-pneumo-segunda': 'sd-pneumo-primera',
      'sd-pneumo-tercera': 'sd-pneumo-segunda',
    });

    final Map<Object?, Object?> intervals = <Object?, Object?>{
      for (final Map<String, Object?> edge in edges)
        edge['dose_id']: edge['interval_months'],
    };
    expect(intervals, <Object?, Object?>{
      'sd-penta-segunda': 2,
      'sd-penta-tercera': 2,
      'sd-penta-cuarta': 12,
      'sd-penta-quinta': 30,
      'sd-pneumo-segunda': 2,
      'sd-pneumo-tercera': 2,
    });

    final List<Map<String, Object?>> doses = await db.database.query(
      'scheduled_doses',
      columns: <String>['id', 'vaccine_id', 'display_order'],
    );
    final Map<Object?, Map<String, Object?>> dosesById =
        <Object?, Map<String, Object?>>{
          for (final Map<String, Object?> dose in doses) dose['id']: dose,
        };

    for (final Map<String, Object?> edge in edges) {
      final Map<String, Object?> child = dosesById[edge['dose_id']]!;
      final Map<String, Object?> parent =
          dosesById[edge['depends_on_dose_id']]!;
      expect(child['vaccine_id'], parent['vaccine_id']);
      expect(
        child['display_order'] as int,
        greaterThan(parent['display_order'] as int),
      );
      expect(edge['interval_assignment'], 'literal_same_row');
      expect(edge['interval_text_source'], isNotEmpty);
    }

    final int ipvOrOpvOrSrpEdges =
        (await db.database.rawQuery('''
          SELECT COUNT(*) AS c
          FROM dose_dependencies d
          JOIN scheduled_doses s ON s.id = d.dose_id
          WHERE s.vaccine_id IN ('antipolio_ipv','antipolio_opv','srp')
        ''')).single['c']!
            as int;
    expect(ipvOrOpvOrSrpEdges, 0);
  });

  test(
    'matches the approved per-vaccine counts and keeps edges acyclic',
    () async {
      final AppDatabase db = await _openAndSeed();
      addTearDown(db.close);

      // Pentavalente has five printed rows and five operational doses.
      const Map<String, int> expectedSourceRows = <String, int>{
        'bcg': 1,
        'pentavalente': 5,
        'antipolio_ipv': 2,
        'antipolio_opv': 3,
        'antineumococica': 3,
        'antirotavirus': 2,
        'anti_influenza_pediatrica': 3,
        'srp': 2,
        'antiamarilica': 1,
        'vph': 2,
        'dt': 5,
        'hepatitis_b': 3,
        'anti_influenza_adultos': 1,
        'sr': 1,
        'anti_covid19': 1,
      };
      const Map<String, int> expectedDoses = <String, int>{
        'bcg': 1,
        'pentavalente': 5,
        'antipolio_ipv': 2,
        'antipolio_opv': 3,
        'antineumococica': 3,
        'antirotavirus': 2,
        'anti_influenza_pediatrica': 3,
        'srp': 2,
        'antiamarilica': 1,
      };

      expect(expectedSourceRows.values.reduce((int a, int b) => a + b), 35);
      expect(expectedDoses.values.reduce((int a, int b) => a + b), 22);

      for (final MapEntry<String, int> entry in expectedSourceRows.entries) {
        expect(
          await _count(
            db,
            'source_table_rows',
            where: 'vaccine_id = ?',
            args: <Object?>[entry.key],
          ),
          entry.value,
          reason: 'source rows for ${entry.key}',
        );
      }
      for (final MapEntry<String, int> entry in expectedDoses.entries) {
        expect(
          await _count(
            db,
            'scheduled_doses',
            where: 'vaccine_id = ?',
            args: <Object?>[entry.key],
          ),
          entry.value,
          reason: 'scheduled doses for ${entry.key}',
        );
      }

      // Every edge is traversed; a repeated node would mean a cycle.
      final List<Map<String, Object?>> edges = await db.database.query(
        'dose_dependencies',
        columns: <String>['dose_id', 'depends_on_dose_id'],
      );
      final Map<Object?, Object?> parents = <Object?, Object?>{
        for (final Map<String, Object?> edge in edges)
          edge['dose_id']: edge['depends_on_dose_id'],
      };
      for (final Object? doseId in parents.keys) {
        final Set<Object?> visited = <Object?>{};
        Object? current = doseId;
        while (current != null) {
          expect(
            visited.add(current),
            isTrue,
            reason: 'dependency cycle detected at $current',
          );
          current = parents[current];
        }
      }
    },
  );

  test('is idempotent and never touches child vaccination records', () async {
    final AppDatabase db = await openTestDatabase();
    addTearDown(db.close);

    final VaccinationSeedSummary first = await VaccinationScheduleSeeder(
      db,
      now: _seedNow,
    ).seed();
    expect(first.totalInserted, 2 + 15 + 35 + 22 + 6);

    final Guardian guardian = await GuardianRepository(db).createGuardian(
      const GuardianDraft(firstName: 'Elena', lastName: 'Vargas'),
    );
    final ChildProfile child = await ChildRepository(db).createChild(
      ChildProfileDraft(
        guardianId: guardian.id,
        firstName: 'Mateo',
        lastName: 'Vargas',
        dateOfBirth: DateTime(2023, 2, 2),
        sex: ChildSex.male,
        photoPath: '/private/mateo.jpg',
        birthWeight: 3.1,
        birthHeight: 49.5,
        notes: 'Sin alergias.',
      ),
    );

    final String timestamp = _seedNow.toIso8601String();
    final int recordId = await db.database.insert(
      'child_vaccination_records',
      <String, Object?>{
        'child_id': child.id,
        'schedule_version_id': 'bo-pai-2022',
        'scheduled_dose_id': 'sd-bcg-unica',
        'vaccine_id': 'bcg',
        'administered_on': '2023-02-02',
        'date_precision': 'exact',
        'origin': 'caregiver',
        'verification_status': 'unverified',
        'created_at': timestamp,
        'updated_at': timestamp,
      },
    );
    await db.database.insert('vaccination_card_attachments', <String, Object?>{
      'child_id': child.id,
      'file_path': '/cards/mateo.jpg',
      'sort_order': 0,
      'created_at': timestamp,
    });
    await db.database.insert('vaccination_record_events', <String, Object?>{
      'child_id': child.id,
      'record_id': recordId,
      'event_type': 'created',
      'snapshot_json': '{}',
      'created_at': timestamp,
    });

    final Map<String, Object?> versionBefore = await _row(
      db,
      'schedule_versions',
      'bo-pai-2022',
      keyColumn: 'id',
    );

    final VaccinationSeedSummary second = await VaccinationScheduleSeeder(
      db,
      now: _seedNow.add(const Duration(days: 1)),
    ).seed();
    expect(second.totalInserted, 0);
    expect(second.versionsInserted, 0);
    expect(second.vaccinesInserted, 0);
    expect(second.sourceRowsInserted, 0);
    expect(second.dosesInserted, 0);
    expect(second.dependenciesInserted, 0);

    expect(await _count(db, 'source_table_rows'), 35);
    expect(await _count(db, 'vaccines'), 15);
    expect(await _count(db, 'scheduled_doses'), 22);
    expect(await _count(db, 'dose_dependencies'), 6);
    expect(await _count(db, 'child_vaccination_records'), 1);
    expect(await _count(db, 'vaccination_card_attachments'), 1);
    expect(await _count(db, 'vaccination_record_events'), 1);

    final Map<String, Object?> versionAfter = await _row(
      db,
      'schedule_versions',
      'bo-pai-2022',
      keyColumn: 'id',
    );
    expect(versionAfter['created_at'], versionBefore['created_at']);
    expect(versionAfter['updated_at'], versionBefore['updated_at']);

    final Map<String, Object?> storedRecord = (await db.database.query(
      'child_vaccination_records',
      where: 'id = ?',
      whereArgs: <Object?>[recordId],
    )).single;
    expect(storedRecord['administered_on'], '2023-02-02');
    expect(storedRecord['date_precision'], 'exact');
  });

  test('keeps seeded data after closing and reopening the database', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_seed_reopen_',
    );
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });
    final String path = p.join(directory.path, 'seeded.db');

    final AppDatabase first = await _openAndSeed(path: path);
    await first.close();

    final AppDatabase reopened = await openTestDatabase(path: path);
    expect(await reopened.userVersion(), 4);
    expect(await _count(reopened, 'source_table_rows'), 35);
    expect(await _count(reopened, 'vaccines'), 15);
    expect(await _count(reopened, 'scheduled_doses'), 22);
    expect(await _count(reopened, 'dose_dependencies'), 6);
    expect(
      await _count(reopened, 'schedule_versions', where: 'is_active = 1'),
      1,
    );

    final VaccinationSeedSummary summary = await VaccinationScheduleSeeder(
      reopened,
      now: _seedNow.add(const Duration(days: 2)),
    ).seed();
    expect(summary.totalInserted, 0);
    await reopened.close();
  });

  test('preserves Phase 2 family data and photo paths', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_seed_family_',
    );
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });
    final String path = p.join(directory.path, 'family.db');

    final AppDatabase first = await openTestDatabase(path: path);
    final Guardian guardian = await GuardianRepository(first).createGuardian(
      const GuardianDraft(firstName: 'Rosa', lastName: 'Choque'),
    );
    final ChildProfile child = await ChildRepository(first).createChild(
      ChildProfileDraft(
        guardianId: guardian.id,
        firstName: 'Diego',
        lastName: 'Choque',
        dateOfBirth: DateTime(2021, 8, 3),
        sex: ChildSex.male,
        photoPath: '/private/diego.jpg',
        birthWeight: 3.45,
        birthHeight: 50.2,
        notes: 'Control pediátrico.',
      ),
    );

    await VaccinationScheduleSeeder(first, now: _seedNow).seed();
    await first.close();

    final AppDatabase reopened = await openTestDatabase(path: path);
    final Guardian storedGuardian = (await GuardianRepository(reopened)
        .getGuardian())!;
    final ChildProfile storedChild = (await ChildRepository(reopened)
        .getChild(child.id))!;

    expect(storedGuardian.fullName, 'Rosa Choque');
    expect(storedChild.fullName, 'Diego Choque');
    expect(storedChild.dateOfBirth, DateTime(2021, 8, 3));
    expect(storedChild.sex, ChildSex.male);
    expect(storedChild.photoPath, '/private/diego.jpg');
    expect(storedChild.birthWeight, 3.45);
    expect(storedChild.birthHeight, 50.2);
    expect(storedChild.notes, 'Control pediátrico.');
    expect(await _count(reopened, 'source_table_rows'), 35);

    await reopened.close();
  });

  test('reports a conflicting row and does not overwrite it', () async {
    final AppDatabase db = await _openAndSeed();
    addTearDown(db.close);

    await db.database.update(
      'source_table_rows',
      <String, Object?>{'age_text_source': '2 meses (modificado)'},
      where: 'id = ?',
      whereArgs: <Object?>['src-penta-primera'],
    );

    await expectLater(
      VaccinationScheduleSeeder(db, now: _seedNow).seed(),
      throwsA(isA<VaccinationSeedConflict>()),
    );

    final Map<String, Object?> row = await _row(
      db,
      'source_table_rows',
      'src-penta-primera',
      keyColumn: 'id',
    );
    expect(row['age_text_source'], '2 meses (modificado)');
    expect(await _count(db, 'source_table_rows'), 35);
    expect(await _count(db, 'vaccines'), 15);
    expect(await _count(db, 'scheduled_doses'), 22);
  });

  test('never replaces a different active schedule', () async {
    final AppDatabase db = await _openAndSeed();
    addTearDown(db.close);

    await db.database.update(
      'schedule_versions',
      <String, Object?>{'is_active': 0},
      where: 'id = ?',
      whereArgs: <Object?>['bo-pai-2022'],
    );
    await db.database.insert('schedule_versions', <String, Object?>{
      'id': 'other-active',
      'country_code': 'BO',
      'issuer': 'Otro emisor',
      'title': 'Otro esquema',
      'verification_status': 'partially_verified',
      'is_active': 1,
      'created_at': _seedNow.toIso8601String(),
      'updated_at': _seedNow.toIso8601String(),
    });

    await expectLater(
      VaccinationScheduleSeeder(db, now: _seedNow).seed(),
      throwsA(isA<VaccinationSeedConflict>()),
    );

    final Map<String, Object?> other = await _row(
      db,
      'schedule_versions',
      'other-active',
      keyColumn: 'id',
    );
    final Map<String, Object?> official = await _row(
      db,
      'schedule_versions',
      'bo-pai-2022',
      keyColumn: 'id',
    );
    expect(other['is_active'], 1);
    expect(official['is_active'], 0);
    expect(await _count(db, 'schedule_versions', where: 'is_active = 1'), 1);
  });
}

Future<AppDatabase> _openAndSeed({String? path}) async {
  final AppDatabase db = await openTestDatabase(path: path);
  await VaccinationScheduleSeeder(db, now: _seedNow).seed();
  return db;
}

Future<int> _count(
  AppDatabase db,
  String table, {
  String? where,
  List<Object?>? args,
}) async {
  final String suffix = where == null ? '' : ' WHERE $where';
  final List<Map<String, Object?>> rows = await db.database.rawQuery(
    'SELECT COUNT(*) AS c FROM $table$suffix',
    args,
  );
  return rows.single['c']! as int;
}

Future<Map<String, Object?>> _row(
  AppDatabase db,
  String table,
  String key, {
  required String keyColumn,
}) async {
  final List<Map<String, Object?>> rows = await db.database.query(
    table,
    where: '$keyColumn = ?',
    whereArgs: <Object?>[key],
    limit: 1,
  );
  expect(rows, hasLength(1), reason: 'Missing $table row $key');
  return rows.single;
}
