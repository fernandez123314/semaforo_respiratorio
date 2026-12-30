# Stage A2 — Definitive Phase 3 Plan (No Implementation)

**Project:** Semáforo Respiratorio — Bolivia childhood vaccination module
**Base commit:** `15c11ce feat: complete Phase 2 family and child profiles` (`master`)
**Document date:** 2026-12-14
**Status:** planning complete; D1–D18 resolved for planning; **Stage B not authorized**
**D6 status:** **RESOLVED — no automatic age-boundary triggers** (applied throughout this document)
**D7–D18 status:** **approved by delegated planning decision (2026-12-14)** — product/safety decisions, not clinical validation or Ministry approval

This document is the single definitive Stage A2 planning report. It supersedes the earlier chat-only Stage A2 drafts wherever they differ, in particular on the previous `due` status, the 11/11 split, and any automatic upper-age boundary behavior.

---

## 0. Decision summary

| ID | Topic | Status |
|---|---|---|
| D1 | Tier split | **Resolved** (direct consequence of D5): 4 `age_only` / 6 `age_and_interval` / 12 `display_only` |
| D2 | Removal of `due`; `ageReached` / `intervalValidated` are informational | **Resolved** (direct consequence of D4) |
| D3 | Full-chain validation; "not documented" ≠ "not administered" | **Resolved** |
| D4 | `upcoming` + visible warning before age; review once age reached | **Resolved** |
| D5 | SRP second dose stays `display_only` | **Resolved** |
| D6 | No automatic age-boundary triggers | **Resolved** |
| D7 | Display-only classifications and explicit block reasons | **Approved by delegated decision** |
| D8 | Records earlier than the optimal interval | **Approved by delegated decision** |
| D9 | Reference date only with exact predecessor | **Approved by delegated decision** |
| D10 | Additive SQLite v3 schema | **Approved by delegated decision** |
| D11 | Derived status never persisted | **Approved by delegated decision** |
| D12 | Neutral progress buckets, exclusivity and disclaimer | **Approved by delegated decision** |
| D13 | Schedule versions | **Approved by delegated decision** |
| D14 | No inferred clinical rules | **Approved by delegated decision** |
| D15 | `android:allowBackup="false"` | **Approved by delegated decision** |
| D16 | No new packages; additive migration | **Approved by delegated decision** |
| D17 | Language guardrails | **Approved by delegated decision** |
| D18 | App-scope presentation for children aged 60+ months | **Approved by delegated decision** |

All D1–D18 are resolved for planning purposes. These are product, safety and documentation decisions; they are **not** clinical validation and **not** official Ministry approval. Stage B remains unauthorized until the user explicitly starts it.

---

## 1. D6 resolution (authoritative)

**D6 APPROVED DECISION: NO AUTOMATIC AGE-BOUNDARY TRIGGERS.**

Rules applied throughout this plan:

1. Every upper-bound or age-limit statement is preserved **verbatim** from the 2022 PAI manual in `source_table_rows.considerations_text_source` and `scheduled_doses.upper_bound_text_source`.
2. Textual age limits are **never** converted into birthdays, calendar dates, deadlines, windows or automatic thresholds.
3. `upper_bound_review_trigger_months` is **NULL for every row**, enforced by a database `CHECK` constraint.
4. No automatic warning, status change or professional-review trigger is produced from an upper-bound statement.
5. Upper-bound text is informational only and is labelled as reproduced from the manual, not as a calculated clinical deadline.
6. Upper-bound text never validates, invalidates, rejects or modifies a recorded dose.
7. Missing or ambiguous limits are never inferred or calculated.

**Consequence accepted:** a child older than a textual limit but with no record keeps the normal age/interval status (e.g. `ageReached`) and sees the literal source wording. The app does not claim the child is late, ineligible, or outside a computed deadline.

**Presentation rule:** wherever an upper-bound text is shown, it is prefixed with:

> «Texto reproducido del Manual Técnico PAI 2022. La aplicación no calcula esta fecha ni la usa como plazo automático.»

The application's 0–59-month operational scope is an **app scope only**. It determines which rows the child calendar presents; it is never a clinical rule and never changes a record.

---

## 1.1 Re-audited repository state

| Area | Verified state | Consequence |
|---|---|---|
| Database | `AppDatabase.schemaVersion = 2`; tables `guardians`, `children`; indexes on guardian and name; `PRAGMA foreign_keys = ON`; sequential migrations | Add additive v3 migration |
| Child data | `children.date_of_birth` full ISO string; optional `photo_path`; `guardian_id` FK `RESTRICT` | Read DOB as calendar date; no rewrite |
| Family state | `FamilyController` `AsyncNotifier`; active child persisted in `shared_preferences` | Vaccination reads active child from family state |
| Photos | `AppPhotoStorage` fixed to `child_photos/`; picker paths never stored | Add optional folder for `vaccination_cards/` |
| Child deletion | Deletes child row and optional profile photo only | Extend cleanup for vaccination records and card files |
| Navigation | `GoRouter` + `StatefulShellRoute.indexedStack`; root pushed screens use `_slidePage` | Add root-level vaccination routes |
| Vaccination entry | Dashboard always pushes `/module/:id` → `ModulePreviewScreen` | Special-case `vaccination` only |
| Localization | `app_es.arb`: 282 keys (269 messages, 13 metadata); Spanish only | Add strings, regenerate |
| Dependencies | Flutter/Dart, Riverpod 3.5, GoRouter 18.2, sqflite 2.4.7, shared_preferences, image_picker 1.2.4, path_provider | No new packages |
| Android | `applicationId com.semafororespiratorio.app`; no network/camera/storage permissions | Preserve ID and permissions |
| Tests | 13 test files; Phase 2 baseline: analyze clean, 62 tests passing, debug APK built | Reuse test helpers; add vaccination tests |

### Architecture principles

1. Source layer and interpretation layer are separate.
2. IPV and OPV are distinct vaccines with original ordinals.
3. No automated catch-up.
4. No `overdue` emission.
5. Date-only domain with injected `today`.
6. Local-only privacy.
7. Feature-first structure.
8. Derived status is never stored.
9. Upper-bound text is informational only (D6).
10. `ReviewReason` has exactly the 16 canonical identifiers in §6.5; no aliases anywhere.
11. Display-only block reasons are documented safety restrictions, never clinical claims (D7).

### Proposed module structure

```text
lib/features/vaccination/
  application/  vaccination_controller.dart · vaccination_providers.dart · vaccination_view_models.dart
  data/models/  schedule_version.dart · vaccine.dart · source_table_row.dart · scheduled_dose.dart
                dose_dependency.dart · child_vaccination_record.dart
                vaccination_card_attachment.dart · vaccination_record_event.dart
  data/schedule/ bo_pai_2022_table3.dart · bo_pai_2027_announced.dart · vaccination_schedule_seeder.dart
  data/          vaccination_repository.dart · vaccination_schedule_repository.dart · vaccination_card_repository.dart
  domain/        calendar_date.dart · vaccination_status.dart · review_reason.dart
                 sequence_validator.dart · vaccination_status_engine.dart
                 vaccination_progress.dart · vaccination_validators.dart
  presentation/  vaccination_overview_screen.dart · vaccination_calendar_screen.dart
                 vaccination_dose_detail_screen.dart · vaccination_record_form_screen.dart
                 vaccination_history_screen.dart · vaccination_card_screen.dart
                 vaccination_sources_screen.dart · professional_review_screen.dart
  presentation/widgets/ vaccination_status_badge.dart · vaccination_dose_tile.dart
                 vaccination_progress_card.dart · vaccination_child_header.dart
                 vaccination_source_note.dart · vaccination_privacy_card.dart
```

### State and data flow

- `VaccinationScheduleRepository` reads the active version, source rows, doses and dependency edges.
- `VaccinationRecordRepository` handles record CRUD, duplicate detection and audit events.
- `VaccinationCardRepository` handles private card attachments.
- `VaccinationController` invalidates overview providers after mutations.
- `vaccinationOverviewProvider(childId)` joins child, schedule, records and the status engine.
- `todayProvider` injects `CalendarDate` for deterministic tests.
- Screens watch `familyControllerProvider`; there is no second child selector.

---

## 2. Source traceability

### 2.1 Exact Table No. 3 transcription (35 rows)

Header as printed: `Tabla N.º 3: Vacuna, edad, dosis, intervalo óptimo entre dosis`
Columns: `Vacuna | Número de dosis | Edad | Intervalo óptimo entre dosis | Consideraciones generales`.
The printed header spells "Intervalo optimo" without the accent; source fields preserve the printed form where applicable.

`Cons.` points to the literal consideration text in §2.2. All rows are `transcription_status = verified_against_pdf`.

| # | Pág. | Vacuna (fuente) | Dosis (fuente) | Edad (fuente) | Intervalo (fuente) | Cons. |
|---:|---:|---|---|---|---|---|
| 1 | 53 | BCG | Única | Recién nacido | — | C-BCG |
| 2 | 53 | Pentavalente | Primera | 2 meses | — | C-PENTA |
| 3 | 53 | Pentavalente | Segunda | 4 meses | A los 2 meses de la 1ra. | C-PENTA |
| 4 | 53 | Pentavalente | Tercera | 6 meses | A los 2 meses de la 2da. | C-PENTA |
| 5 | 53 | Pentavalente | Cuarta | De 18 a 23 meses. | Al año de la tercera. | C-PENTA |
| 6 | 54 | Pentavalente | Quinta | 4 años | A los 2 años y medio de la cuarta. | C-PENTA |
| 7 | 54 | Antipolio IPV | Primera | 2 meses | — | C-IPV |
| 8 | 54 | Antipolio IPV | Tercera | 6 meses | A los 2 meses de la 2da. | C-IPV |
| 9 | 54 | Antipolio OPV | Segunda | 4 meses | A los 2 meses de la 1ra. | C-OPV |
| 10 | 54 | Antipolio OPV | Cuarta | 18 meses | Al año de la tercera. | C-OPV |
| 11 | 54 | Antipolio OPV | Quinta | 4 años | A los 2 años y medio de la cuarta. | C-OPV |
| 12 | 54 | Antineumocócica | Primera | 2 meses | — | C-PNEUMO |
| 13 | 54 | Antineumocócica | Segunda | 4 meses | A los 2 meses de la 1ra. | C-PNEUMO |
| 14 | 54 | Antineumocócica | Tercera | 6 meses | A los 2 meses de la 2da. | C-PNEUMO |
| 15 | 54 | Antirotavirus | Primera | 2 meses | — | C-ROTA |
| 16 | 54 | Antirotavirus | Segunda | 4 meses | A los 2 meses de la 1ra. | C-ROTA |
| 17 | 54 | Anti Influenza Pediátrica | Primera | De 6 a 11 meses | — | C-FLU |
| 18 | 54 | Anti Influenza Pediátrica | Segunda | 7 meses | Al mes de la 1ra dosis. | C-FLU |
| 19 | 54 | Anti Influenza Pediátrica | Única | 12 a 23 meses | — | C-FLU |
| 20 | 55 | Sarampión, Rubeola y Paperas (SRP) | Primera | 12 meses | —* | C-SRP |
| 21 | 55 | Sarampión, Rubeola y Paperas (SRP) | Segunda | De 18 a 23 meses. | A los 6 meses de la 1ra dosis. | C-SRP |
| 22 | 55 | Antiamarílica | Única | De 12 a 23 meses. | — | C-YF |
| 23 | 55 | VPH (Virus Papiloma Humano) | Primera | Niñas de 10 años | Al contacto. | C-VPH |
| 24 | 55 | VPH (Virus Papiloma Humano) | Segunda | Niñas de 10 años | A los 6 meses de la 1ra. | C-VPH |
| 25 | 55 | dT (*) | Primera | 7 a 9 años | Al contacto. | C-DT |
| 26 | 55 | dT (*) | Segunda | 7 a 9 años | A los 2 meses de la 1ra | C-DT |
| 27 | 55 | dT (*) | Primera | 10 a 49 años | Al contacto | C-DT |
| 28 | 55 | dT (*) | Segunda | 10 a 49 años | Al mes de la 1ra | C-DT |
| 29 | 55 | dT (*) | Tercera | 10 a 49 años | A los 6 meses de la 2da | C-DT |
| 30 | 55 | Hepatitis B | Primera | Personal de salud y estudiantes de ciencias de la salud de último año y personas de riesgo. | Al contacto. | C-HEPB |
| 31 | 55 | Hepatitis B | Segunda | Personal de salud y estudiantes de ciencias de la salud de último año y personas de riesgo. | 1 mes. | C-HEPB |
| 32 | 55 | Hepatitis B | Tercera | Personal de salud y estudiantes de ciencias de la salud de último año y personas de riesgo. | 6 meses. | C-HEPB |
| 33 | 56 | Anti Influenza adultos | Única | Personal de salud, embarazadas, mayores de 60 años y enfermos crónicos. | Al contacto. | C-FLU-AD |
| 34 | 56 | SR | Única | De 5 a 49 años. | Al contacto. | C-SR |
| 35 | 56 | Anti COVID-19 (**) | Dos dosis | De 18 años en adelante. | Dependiendo del tipo de vacuna. | C-COVID |

\* The SRP interval cell is visually on the Primera row and contains "A los 6 meses de la 1ra dosis."; the assignment to the Segunda dose is stored as an explicit layout interpretation (see §2.4 and D5), never as literal row text.

Page notes: Pentavalente Cuarta is on p. 53 with its consideration continuing to p. 54; Pentavalente Quinta is on p. 54; Table 3 ends on p. 56 followed by footnotes and §2.8.

### 2.2 Exact consideration catalog

- **C-BCG:** "Se la puede administrar, hasta antes de cumplir el año de edad (hasta los 11 meses, 29 días)."
- **C-PENTA:** "Excepcionalmente se puede iniciar o completar dosis hasta los 4 años y 11 meses de edad. Es importante recuperar a niños no vacunados. Se debe aplicar la dosis que corresponde sin reiniciar la vacunación. Cuando existe intervalos largos, entre una y otra dosis, existe memoria inmunológica."
- **C-IPV:** "En el caso de haber antecedentes de no vacunación previa y si el niño es mayor de un año, se debe iniciar con la vacuna IPV."
- **C-OPV:** "Excepcionalmente se puede completar esquema hasta los 4 años, 11 meses y 29 días."
- **C-PNEUMO:** "Hasta los 11 meses y 29 días. No se administran refuerzos."
- **C-ROTA:** "Excepcionalmente se puede completar esquema hasta los 11 meses y 29 días. Considerar que mientras más oportunamente se administre la 2da. dosis (hasta los 6 meses), mayor será la efectividad para la prevención de la enfermedad."
- **C-FLU:** "Es importante que los menores de 1 año tengan las 2 dosis de la vacuna."
- **C-SRP:** "En caso de presencia de casos confirmados de sarampión dentro del área, se recomienda que el intervalo entre dosis debe ser de 2 meses."
- **C-YF:** "Una sola dosis genera anticuerpos; no necesita revacunarse cada 10 años. Caso de viajeros a lugares endémicos, deben vacunarse 10 días antes del viaje. Excepcionalmente se puede vacunar hasta los 59 años."
- **C-VPH:** "No se administran refuerzos."
- **C-DT:** "Se debe completar las dosis de dT de acuerdo a dosis pendientes de Pentavalente."
- **C-HEPB:** "No se administran refuerzos."
- **C-FLU-AD:** "—"
- **C-SR:** "—"
- **C-COVID:** "Se priorizan grupos vulnerables."

**Footnotes (p. 56):**

1. "Los intervalos entre dosis se deben respetar, salvo en situación de control de brote."
2. "(*) Se debe completar las dosis de dT de acuerdo a dosis pendientes de Pentavalente."
3. "(**) Es posible que a futuro exista vacunas con una sola dosis y se determine edades diferentes de aplicación."
4. "Fuente: PAI/MSyD."

### 2.3 Normalized mapping (35 rows)

`A` = `age_only` · `A+I` = `age_and_interval` · `D` = `display_only` · `OOS` = out of 0–59-month child calendar (source layer only).
No row has an upper-bound trigger (D6). `upper_bound_review_trigger_months = NULL` everywhere.

| # | Source row ID | Scheduled dose ID | Vaccine ID | 0–59 m | Interpreted start (months) | Tier | Block reason |
|---:|---|---|---|---|:---:|---:|---|---|
| 1 | `src-bcg-unica` | `sd-bcg-unica` | `bcg` | Sí | 0 | A | — |
| 2 | `src-penta-primera` | `sd-penta-primera` | `pentavalente` | Sí | 2 | A | — |
| 3 | `src-penta-segunda` | `sd-penta-segunda` | `pentavalente` | Sí | 4 | A+I | — |
| 4 | `src-penta-tercera` | `sd-penta-tercera` | `pentavalente` | Sí | 6 | A+I | — |
| 5 | `src-penta-cuarta` | `sd-penta-cuarta` | `pentavalente` | Sí | 18 | A+I | — |
| 6 | `src-penta-quinta` | `sd-penta-quinta` | `pentavalente` | Sí | 48 | A+I | — |
| 7 | `src-ipv-primera` | `sd-ipv-primera` | `antipolio_ipv` | Sí | 2 | D | missing_dose_sequence |
| 8 | `src-ipv-tercera` | `sd-ipv-tercera` | `antipolio_ipv` | Sí | 6 | D | missing_dose_sequence |
| 9 | `src-opv-segunda` | `sd-opv-segunda` | `antipolio_opv` | Sí | 4 | D | missing_dose_sequence |
| 10 | `src-opv-cuarta` | `sd-opv-cuarta` | `antipolio_opv` | Sí | 18 | D | missing_dose_sequence |
| 11 | `src-opv-quinta` | `sd-opv-quinta` | `antipolio_opv` | Sí | 48 | D | missing_dose_sequence |
| 12 | `src-pneumo-primera` | `sd-pneumo-primera` | `antineumococica` | Sí | 2 | A | — |
| 13 | `src-pneumo-segunda` | `sd-pneumo-segunda` | `antineumococica` | Sí | 4 | A+I | — |
| 14 | `src-pneumo-tercera` | `sd-pneumo-tercera` | `antineumococica` | Sí | 6 | A+I | — |
| 15 | `src-rota-primera` | `sd-rota-primera` | `antirotavirus` | Sí | 2 | D | product_limit_unverified |
| 16 | `src-rota-segunda` | `sd-rota-segunda` | `antirotavirus` | Sí | 4 | D | product_limit_unverified |
| 17 | `src-flu-ped-primera` | `sd-flu-ped-primera` | `anti_influenza_pediatrica` | Sí | 6 | D | campaign_relationship_unverified |
| 18 | `src-flu-ped-segunda` | `sd-flu-ped-segunda` | `anti_influenza_pediatrica` | Sí | 7 | D | campaign_relationship_unverified |
| 19 | `src-flu-ped-unica` | `sd-flu-ped-unica` | `anti_influenza_pediatrica` | Sí | 12 | D | campaign_relationship_unverified |
| 20 | `src-srp-primera` | `sd-srp-primera` | `srp` | Sí | 12 | A | — |
| 21 | `src-srp-segunda` | `sd-srp-segunda` | `srp` | Sí | 18 | D | interval_assignment_unconfirmed |
| 22 | `src-yf-unica` | `sd-yf-unica` | `antiamarilica` | Sí | 12 | D | coadministration_guidance_unverified |
| 23 | `src-vph-primera` | — | `vph` | No | 120 | OOS | — |
| 24 | `src-vph-segunda` | — | `vph` | No | 120 | OOS | — |
| 25 | `src-dt-7-9-primera` | — | `dt` | No | 84 | OOS | — |
| 26 | `src-dt-7-9-segunda` | — | `dt` | No | 84 | OOS | — |
| 27 | `src-dt-10-49-primera` | — | `dt` | No | 120 | OOS | — |
| 28 | `src-dt-10-49-segunda` | — | `dt` | No | 120 | OOS | — |
| 29 | `src-dt-10-49-tercera` | — | `dt` | No | 120 | OOS | — |
| 30 | `src-hepb-primera` | — | `hepatitis_b` | No | target group | OOS | — |
| 31 | `src-hepb-segunda` | — | `hepatitis_b` | No | target group | OOS | — |
| 32 | `src-hepb-tercera` | — | `hepatitis_b` | No | target group | OOS | — |
| 33 | `src-flu-adultos-unica` | — | `anti_influenza_adultos` | No | target group | OOS | — |
| 34 | `src-sr-unica` | — | `sr` | No | 60 | OOS | — |
| 35 | `src-covid-dos-dosis` | — | `anti_covid19` | No | 216 | OOS | — |

**Counts:** 35 source rows · 15 vaccine entities · 22 operational rows · 13 out-of-scope rows · **A = 4, A+I = 6, D = 12** · 6 dependency edges · catch-up 0 · overdue 0 · boundary triggers 0.

### 2.4 Source layout and interpretation notes

1. **IPV/OPV:** the manual lists IPV Primera/Tercera and OPV Segunda/Cuarta/Quinta. Interval cells reference ordinals absent from each vaccine entry. No missing dose is inferred; all five rows are `display_only`.
2. **Pentavalente Quinta:** explicitly under Pentavalente at 4 years; not reclassified as dT.
3. **SRP interval:** text on the Primera row, content belongs to the Segunda dose. The exact string is preserved; the assignment is a layout interpretation, and SRP 2 is `display_only` pending professional/official confirmation (D5).
4. **Pentavalente consideration:** one vaccine-level text block referenced by all five rows.
5. **Adult/adolescent rows:** preserved in the source layer, excluded from the child calendar.
6. **Header spelling:** printed "Intervalo optimo" is preserved in source fields; UI may use "óptimo".

**D7 approved note:** all 12 `display_only` rows remain unchanged. Rotavirus stays display-only because the product-specific age rule is not established (`productLimitUnverified`); pediatric influenza because the routine-table/campaign relationship is not established (`campaignRelationshipUnverified`); yellow fever because the app must not infer SRP coadministration guidance (`coadministrationGuidanceUnverified`). These are **organizational safety restrictions inside the application**; they never imply contraindication, prohibition or clinical recommendation, and no product-specific limit or coadministration rule is invented.

### 2.5 Operational rows and dependency matrix (22 rows)

`A` = `age_only` · `A+I` = `age_and_interval` · `D` = `display_only`. `W` = visible warning before the recommended age; `R` = `requiresProfessionalReview` once the age is reached. No row has an upper-bound trigger (D6).

| # | Vacuna (fuente) | Dosis (fuente) | Edad (fuente) | Intervalo (fuente) | Tier | Dependency / interval | Auto interval | If predecessor missing/uncertain |
|---:|---|---|---|---|---|---|---|---|
| 1 | BCG | Única | Recién nacido | — | A | none | No | — |
| 2 | Pentavalente | Primera | 2 meses | — | A | none | No | — |
| 3 | Pentavalente | Segunda | 4 meses | A los 2 meses de la 1ra. | A+I | Penta 1 exact · 2 m | Yes | W → R `previousDoseNotDocumented` / `previousDoseDateUnknown` / `previousDoseDateEstimated` / `previousDoseDateIncoherent` / `previousDoseSequenceNotDocumented` |
| 4 | Pentavalente | Tercera | 6 meses | A los 2 meses de la 2da. | A+I | Penta 2 exact + chain · 2 m | Yes | same |
| 5 | Pentavalente | Cuarta | De 18 a 23 meses. | Al año de la tercera. | A+I | Penta 3 exact + chain · 12 m | Yes | same |
| 6 | Pentavalente | Quinta | 4 años | A los 2 años y medio de la cuarta. | A+I | Penta 4 exact + chain · 30 m | Yes | same |
| 7 | Antipolio IPV | Primera | 2 meses | — | D | none | No | W → R `missingDoseSequence` |
| 8 | Antipolio IPV | Tercera | 6 meses | A los 2 meses de la 2da. | D | source references absent "2da." | No | W → R `missingDoseSequence` |
| 9 | Antipolio OPV | Segunda | 4 meses | A los 2 meses de la 1ra. | D | source references absent "1ra." | No | W → R `missingDoseSequence` |
| 10 | Antipolio OPV | Cuarta | 18 meses | Al año de la tercera. | D | source references absent "tercera" | No | W → R `missingDoseSequence` |
| 11 | Antipolio OPV | Quinta | 4 años | A los 2 años y medio de la cuarta. | D | source references absent "cuarta" | No | W → R `missingDoseSequence` |
| 12 | Antineumocócica | Primera | 2 meses | — | A | none | No | — |
| 13 | Antineumocócica | Segunda | 4 meses | A los 2 meses de la 1ra. | A+I | Neumo 1 exact · 2 m | Yes | W → R (dependency reasons) |
| 14 | Antineumocócica | Tercera | 6 meses | A los 2 meses de la 2da. | A+I | Neumo 2 exact + chain · 2 m | Yes | same |
| 15 | Antirotavirus | Primera | 2 meses | — | D | none | No | W → R `productLimitUnverified` |
| 16 | Antirotavirus | Segunda | 4 meses | A los 2 meses de la 1ra. | D | source reference, not calculated | No | W → R `productLimitUnverified` |
| 17 | Anti Influenza Pediátrica | Primera | De 6 a 11 meses | — | D | none | No | W → R `campaignRelationshipUnverified` |
| 18 | Anti Influenza Pediátrica | Segunda | 7 meses | Al mes de la 1ra dosis. | D | source reference, not calculated | No | W → R `campaignRelationshipUnverified` |
| 19 | Anti Influenza Pediátrica | Única | 12 a 23 meses | — | D | none | No | W → R `campaignRelationshipUnverified` |
| 20 | Sarampión, Rubeola y Paperas (SRP) | Primera | 12 meses | —* | A | none | No | — |
| 21 | Sarampión, Rubeola y Paperas (SRP) | Segunda | De 18 a 23 meses. | A los 6 meses de la 1ra dosis. | D | layout interpretation, unconfirmed | No | W → R `intervalAssignmentUnconfirmed` |
| 22 | Antiamarílica | Única | De 12 a 23 meses. | — | D | none | No | W → R `coadministrationGuidanceUnverified` |

**Dependencies:** 6 edges — Penta 2←1, 3←2, 4←3, 5←4; Neumo 2←1, 3←2. IPV and OPV are never linked to each other or to any other vaccine.

---

## 3. Discrepancies against the prior Stage A proposal

| # | Prior Stage A | Stage A2 definitive | Reason |
|---:|---|---|---|
| 1 | PDF unavailable; Table 3 unverified | Verified against pp. 53–56; `verified_transcription` | PDF present and checked |
| 2 | IPV/OPV sequence uncertain | IPV Primera/Tercera; OPV Segunda/Cuarta/Quinta; no inferred doses | Manual explicit |
| 3 | Pentavalente Quinta `needs_review` | Confirmed Pentavalente at 4 years; `age_and_interval` | Manual explicit |
| 4 | Single undifferentiated `needs_review` group | Split into `display_only` with specific reasons | Different unresolved rules need different copy |
| 5 | `due`/`overdue` from age windows | `due` removed; `ageReached`/`intervalValidated` informational; `overdue` never emitted | No verified deadline exists |
| 6 | Per-dose `official_max_age_months` as deadline | Boundary text only; no trigger, no calculation | D6 |
| 7 | Sequential `dose_number` for all | `dose_ordinal_source` nullable; `display_order` UI-only | Preserve IPV 1/3 and OPV 2/4/5 |
| 8 | Generic IDs (`penta`, `ipv`, `opv`) | Exact IDs (`pentavalente`, `antipolio_ipv`, `antipolio_opv`, …) | Source fidelity |
| 9 | Full table mixed with child calendar | `source_table_rows` (35) + `scheduled_doses` (22) | Preserve full table |
| 10 | `overdue` normal status | Reserved, unreachable, tested | No invented lateness |
| 11 | Completion percentage implied | Counts only | No protection claim |
| 12 | Unknown/estimated dates not blocked as anchors | Never anchors; descendants go to review | Interval safety |
| 13 | Deletion ignores vaccination files | Card files removed after cascade with shared-reference check | Privacy |
| 14 | "Working tree clean" overstated | Tracked tree clean; `docs/` and prompt untracked | Audit accuracy |
| 15 | No new packages | Confirmed no new packages | Existing stack sufficient |
| 16 | Age-only sequential readiness | Full-chain dependency validation (D3) | Interval safety |
| 17 | Immediate review before age | `upcoming` + visible warning (D4) | Usability without hiding risk |
| 18 | Birthday-converted boundaries | Literal text, no triggers (D6) | No invented deadline |

---

## 4. Official regulatory verification

**Key:** `Norma/base` = supplied technical rule · `Noticia` = institutional news · `Campaña` = time-bound campaign · `Anuncio` = future plan, not effective.

| # | Class | Source | Body | Date | Confirmed | Unknown | Impact |
|---:|---|---|---|---|---|---|---|
| 1 | **Norma/base** | `docs/phase3/Manual_Tecnico_Pai_2022.pdf` (public URL not verified) | Ministerio de Salud y Deportes — PAI / DGE | 2022; R.M. N.º 0042; Serie 501; Depósito Legal 4-1-24-2022 P.O.; exact day not printed | Table No. 3 pp. 53–56: 35 rows, 15 vaccines, exact texts; IPV/OPV separate; Pentavalente 5 rows | Later resolutions; exact effective date; rotavirus product maximum; IPV/OPV ordinals; campaign relationship; 2027 table | Active base `bo-pai-2022`; 22 operational rows; 4/6/12; no catch-up/overdue/boundary triggers |
| 2 | **Noticia** | `https://www.minsalud.gob.bo/9267-completar-el-esquema-nacional-de-vacunacion-nos-protege-de-19-enfermedades-inmunoprevenibles` | MSyD — UCOM | 12 Jul 2026; MSyD/UCOM/243 | 19 immunopreventable diseases; multiple doses/boosters; free supply; under-5 emphasis | No dose-by-age table; no schedule change | No change; educational copy only |
| 3 | **Campaña** | `https://www.minsalud.gob.bo/9110-ministerio-inicia-campana-de-vacunacion-contra-la-influenza` | MSyD — UCOM | 10 Apr 2026; MSD/UCOM/104 | 2026 influenza campaign; 1,780,000 doses; 370,000 pediatric; "Bebés de 6 meses a dos años" and "Niños de tres a 12 años" | Routine 2022 rule relationship; operational table; campaign duration | No change; influenza stays `display_only` |
| 4 | **Anuncio** | `https://www.minsalud.gob.bo/9698-ministerio-de-salud-y-deportes-ampliara-esquema-de-vacunacion-en-2027` | MSyD — UCOM / PAI | 17 Nov 2026; MSD/UCOM/655 | Planned 2027: Tdap in pregnancy; monovalent hepatitis B at birth; hexavalent; pneumococcal redistribution; "prevé" 2027 | Effective date; operational table; implementation | No change; `bo-pai-2027-announced` inactive, dose-free |

Only the 2022 manual is the active technical base. The 2026 items are a news release and a campaign. The 2027 item is an announcement and is not selectable.

---

## 5. SQLite v2 → v3 schema and migration plan

### 5.1 Principles

- Additive only; no `DROP`, no table rebuild, no rewrite of `guardians` or `children`.
- `schemaVersion = 3`; `_applyMigrations` gains `case 3`.
- Fresh DB: base → v2 index → v3 tables.
- Existing v1: v2 → v3. Existing v2: v3 only.
- Seed after `AppDatabase.open`, in a transaction, with stable IDs and `INSERT OR IGNORE`.
- Corrections are new schedule versions, never in-place edits.
- All vaccination tables are new in v3, so constraints are authored correctly once.

### 5.2 Tables

```sql
CREATE TABLE schedule_versions (
  id TEXT PRIMARY KEY,
  country_code TEXT NOT NULL,
  issuer TEXT NOT NULL,
  title TEXT NOT NULL,
  edition TEXT,
  publication_year INTEGER,
  regulatory_reference TEXT,
  source_document_path TEXT,
  source_url TEXT,
  publication_date TEXT,
  effective_from TEXT,
  effective_to TEXT,
  verification_status TEXT NOT NULL CHECK (verification_status IN (
    'verified_transcription','partially_verified','announced_not_effective','superseded'
  )),
  notes TEXT,
  is_active INTEGER NOT NULL DEFAULT 0 CHECK (is_active IN (0,1)),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE UNIQUE INDEX idx_schedule_versions_one_active
  ON schedule_versions (is_active) WHERE is_active = 1;

CREATE TABLE vaccines (
  id TEXT PRIMARY KEY,
  name_source TEXT NOT NULL,
  abbreviation TEXT,
  in_child_catalog INTEGER NOT NULL DEFAULT 0 CHECK (in_child_catalog IN (0,1)),
  sort_order INTEGER NOT NULL DEFAULT 0,
  notes TEXT
);

CREATE TABLE source_table_rows (
  id TEXT PRIMARY KEY,
  schedule_version_id TEXT NOT NULL REFERENCES schedule_versions (id) ON DELETE RESTRICT,
  source_row_index INTEGER NOT NULL,
  source_page INTEGER NOT NULL,
  source_span_note TEXT,
  vaccine_id TEXT NOT NULL REFERENCES vaccines (id) ON DELETE RESTRICT,
  vaccine_name_source TEXT NOT NULL,
  dose_label_source TEXT NOT NULL,
  dose_ordinal_source INTEGER
    CHECK (dose_ordinal_source IS NULL OR dose_ordinal_source BETWEEN 1 AND 5),
  age_text_source TEXT NOT NULL,
  interval_text_source TEXT,
  considerations_text_source TEXT,
  in_child_calendar INTEGER NOT NULL CHECK (in_child_calendar IN (0,1)),
  transcription_status TEXT NOT NULL CHECK (transcription_status IN (
    'verified_against_pdf','needs_review'
  )),
  notes TEXT,
  UNIQUE (schedule_version_id, source_row_index)
);

CREATE INDEX idx_source_rows_version
  ON source_table_rows (schedule_version_id, source_row_index);
CREATE INDEX idx_source_rows_vaccine
  ON source_table_rows (schedule_version_id, vaccine_id);

CREATE TABLE scheduled_doses (
  id TEXT PRIMARY KEY,
  schedule_version_id TEXT NOT NULL REFERENCES schedule_versions (id) ON DELETE RESTRICT,
  source_table_row_id TEXT NOT NULL UNIQUE REFERENCES source_table_rows (id) ON DELETE RESTRICT,
  vaccine_id TEXT NOT NULL REFERENCES vaccines (id) ON DELETE RESTRICT,
  display_group_es TEXT NOT NULL,
  display_order INTEGER NOT NULL,
  recommended_age_start_months INTEGER NOT NULL,
  recommended_age_end_months INTEGER,
  upper_bound_text_source TEXT,
  upper_bound_calculation TEXT NOT NULL DEFAULT 'not_established'
    CHECK (upper_bound_calculation IN ('not_established','none')),
  upper_bound_review_trigger_months INTEGER
    CHECK (upper_bound_review_trigger_months IS NULL),
  age_rule_status TEXT NOT NULL CHECK (age_rule_status IN ('verified','needs_review')),
  interval_rule_status TEXT NOT NULL CHECK (interval_rule_status IN (
    'verified','needs_review','not_applicable'
  )),
  requires_previous_dose INTEGER NOT NULL DEFAULT 0
    CHECK (requires_previous_dose IN (0,1)),
  calculation_permission TEXT NOT NULL CHECK (calculation_permission IN (
    'age_only','age_and_interval','display_only'
  )),
  calculation_block_reason TEXT NOT NULL CHECK (calculation_block_reason IN (
    'none','missing_dose_sequence','product_limit_unverified',
    'campaign_relationship_unverified','interval_assignment_unconfirmed','coadministration_guidance_unverified'
  )),
  catch_up_supported INTEGER NOT NULL DEFAULT 0 CHECK (catch_up_supported = 0),
  overdue_supported INTEGER NOT NULL DEFAULT 0 CHECK (overdue_supported = 0),
  interpretation_notes TEXT,
  UNIQUE (schedule_version_id, vaccine_id, display_order)
);

CREATE INDEX idx_scheduled_doses_version
  ON scheduled_doses (schedule_version_id, display_order);

CREATE TABLE dose_dependencies (
  dose_id TEXT PRIMARY KEY REFERENCES scheduled_doses (id) ON DELETE RESTRICT,
  depends_on_dose_id TEXT NOT NULL REFERENCES scheduled_doses (id) ON DELETE RESTRICT,
  interval_months INTEGER NOT NULL CHECK (interval_months > 0),
  interval_days INTEGER CHECK (interval_days IS NULL OR interval_days >= 0),
  interval_text_source TEXT NOT NULL,
  interval_assignment TEXT NOT NULL CHECK (interval_assignment IN (
    'literal_same_row','layout_interpretation'
  )),
  interpretation_note TEXT,
  CHECK (dose_id <> depends_on_dose_id)
);

CREATE INDEX idx_dose_dependencies_depends_on
  ON dose_dependencies (depends_on_dose_id);

CREATE TABLE child_vaccination_records (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  child_id INTEGER NOT NULL REFERENCES children (id) ON DELETE CASCADE,
  schedule_version_id TEXT NOT NULL REFERENCES schedule_versions (id) ON DELETE RESTRICT,
  scheduled_dose_id TEXT NOT NULL REFERENCES scheduled_doses (id) ON DELETE RESTRICT,
  vaccine_id TEXT NOT NULL REFERENCES vaccines (id) ON DELETE RESTRICT,
  administered_on TEXT,
  date_precision TEXT NOT NULL CHECK (date_precision IN ('exact','estimated','unknown')),
  health_facility TEXT,
  notes TEXT,
  origin TEXT NOT NULL CHECK (origin IN ('caregiver','physical_card')),
  verification_status TEXT NOT NULL CHECK (verification_status IN ('unverified','transcribed')),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE (child_id, scheduled_dose_id),
  CHECK (
    (date_precision = 'unknown' AND administered_on IS NULL)
    OR (date_precision IN ('exact','estimated') AND administered_on IS NOT NULL)
  ),
  CHECK (
    administered_on IS NULL
    OR administered_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
  )
);

CREATE INDEX idx_vaccination_records_child
  ON child_vaccination_records (child_id, administered_on);
CREATE INDEX idx_vaccination_records_dose
  ON child_vaccination_records (scheduled_dose_id);

CREATE TABLE vaccination_card_attachments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  child_id INTEGER NOT NULL REFERENCES children (id) ON DELETE CASCADE,
  file_path TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  UNIQUE (child_id, file_path)
);

CREATE INDEX idx_card_attachments_child
  ON vaccination_card_attachments (child_id, sort_order, created_at);

CREATE TABLE vaccination_record_events (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  child_id INTEGER NOT NULL REFERENCES children (id) ON DELETE CASCADE,
  record_id INTEGER,
  event_type TEXT NOT NULL CHECK (event_type IN ('created','updated','deleted')),
  snapshot_json TEXT NOT NULL,
  created_at TEXT NOT NULL
);

CREATE INDEX idx_vaccination_events_child
  ON vaccination_record_events (child_id, created_at);
```

### 5.3 Seed versions

**Active `bo-pai-2022`:** issuer Ministerio de Salud y Deportes — PAI Familiar y Comunitaria; title Manual Técnico del PAI; edition 3.ª; year 2022; reference `R.M. N.º 0042; Serie 501; Depósito Legal 4-1-24-2022 P.O.`; source path `docs/phase3/Manual_Tecnico_Pai_2022.pdf`; `publication_date`/`effective_from` = `2022` with note that the exact day is not printed; `verification_status = verified_transcription`; `is_active = 1`; note: "Tabla N.º 3, pp. 53–56. Transcripción contrastada con el PDF. No es validación clínica independiente."

**Inactive `bo-pai-2027-announced`:** publication 2026-11-17; `effective_from NULL`; `announced_not_effective`; `is_active = 0`; no rows, no doses.

### 5.4 Migration steps

1. `schemaVersion = 3`; add `case 3`.
2. Create tables/indexes in dependency order: versions → vaccines → source rows → doses → dependencies → records → attachments → events.
3. Do not alter Phase 2 tables or rows.
4. Seed after open in a transaction; throw on failure so the existing startup-failure screen handles it.
5. Tests call the same seeder after `openTestDatabase`.
6. Verify `PRAGMA user_version = 3` and `PRAGMA foreign_keys = 1`.

### 5.5 Data preservation

- v2→v3: guardian, child, DOB, sex, measurements, notes, `photo_path`, active-child preference untouched.
- v1→v3: existing v1 rows survive; v2 index and v3 tables added.
- Child deletion: cascade removes records/attachments/events; card files deleted after the DB transaction, with shared-reference checks.
- No destructive migration.

---

## 6. Date-only deterministic status policy

### 6.1 `CalendarDate`

- `year`, `month`, `day` only; no time, no timezone.
- `fromDateTime`, `parseIsoDate`, `toIsoDate` (`YYYY-MM-DD`).
- `addMonths` clamps month-end: 2024-01-31 + 1 month = 2024-02-29; 2023-01-31 + 1 month = 2023-02-28.
- `addDays`, `daysBetween`, comparisons via UTC/epoch-day arithmetic.
- `today` injected; the engine never calls `DateTime.now()`.

### 6.2 Statuses

| Status | Label (es) | Emitted when |
|---|---|---|
| `insufficientInformation` | Información insuficiente | DOB missing/incoherent, or schedule/dependency data unavailable |
| `upcoming` | Edad recomendada aún no alcanzada | No record; start age not reached |
| `ageReached` | Edad recomendada alcanzada | No record; `age_only`; start age reached; informational only |
| `intervalPending` | Intervalo óptimo no transcurrido | No record; `age_and_interval`; age reached; dependency validated; reference date not reached |
| `intervalValidated` | Intervalo óptimo transcurrido | No record; `age_and_interval`; age reached; dependency validated; reference date reached |
| `requiresProfessionalReview` | Requiere revisión profesional | No record; `display_only` at/after its age, or dependency unresolved at/after its age |
| `completed` | Registrada | Exact, coherent record; dependency chain and interval validated when applicable |
| `completedNeedsReview` | Registrada · datos por revisar | Record exists but its date is unknown/estimated/incoherent, it precedes the optimal interval, its sequence is not documented, or the row is `display_only` |
| `overdue` | — | **Never emitted** |

### 6.3 Dependency semantics (D3)

- Full-chain validation for `age_and_interval`: Pentavalente 5→4→3→2→1; Neumocócica 3→2→1.
- "Not documented" ≠ "not administered". Missing records produce **warning/review**, never deletion, invalidation or a claim of absence.
- A documented dose is always retained and shown; it becomes `completedNeedsReview` when its sequence cannot be confirmed.
- Only an `exact` date inside `[DOB, today]` may anchor an interval. Estimated and unknown dates never anchor.
- No cross-vaccine anchoring; IPV and OPV records are never interchangeable.
- No catch-up, no restart, no gap repair.
- The source interval is **optimal**, never described as a verified minimum or as a contraindication.
- **D8:** a dose recorded before the optimal interval remains saved, is never deleted or invalidated, becomes `completedNeedsReview(recordIntervalBeforeOptimal)`, carries neutral explanatory text, and never triggers an automatic repetition recommendation.
- **D11:** calculated status is derived at read time from DOB, injected today, active version, source rules, records and dependency validation; it is never persisted in SQLite.

**Reference date (D9):** computed and displayed only when a valid exact predecessor date exists. It equals `predecessorExactDate.addMonths(intervalMonths)` and is labelled informational: not an appointment, not a clinical authorization, and not a statement that vaccination is indicated on that date. Estimated or unknown dates never anchor it.

### 6.4 Evaluation order (D4 + D6 + D8 + D9)

1. Resolve injected `today` and DOB; missing/incoherent → `insufficientInformation(dateOfBirthUnavailable)`.
2. Resolve dose, permission and dependency; missing/incoherent → `insufficientInformation(scheduleDataUnavailable)`. Boundary text is optional and is never required for status.
3. Record exists on this row:
   1. `display_only` → `completedNeedsReview(<row block reason>)`.
   2. Date precision `unknown` → `completedNeedsReview(recordDateUnknown)`.
   3. Date precision `estimated` → `completedNeedsReview(recordDateEstimated)`.
   4. Date outside `[DOB, today]` → `completedNeedsReview(recordDateIncoherent)`.
   5. `age_and_interval` dependency failure → `completedNeedsReview(<dependency reason>)`.
   6. Recorded date earlier than `predecessorExactDate.addMonths(intervalMonths)` → `completedNeedsReview(recordIntervalBeforeOptimal)`.
   7. Otherwise → `completed`.
4. No record, `display_only` → age gate: not reached → `upcoming` + visible `ruleWarning(<row block reason>)`; reached → `requiresProfessionalReview(<row block reason>)`.
5. No record, `age_only` → age gate: not reached → `upcoming`; reached → `ageReached`.
6. No record, `age_and_interval`:
   1. age gate: not reached → `upcoming` (+ `ruleWarning` if dependency unresolved);
   2. age reached + dependency chain failure → `requiresProfessionalReview(<dependency reason>)`;
   3. age reached + chain valid → compare `today` with `predecessorExactDate.addMonths(intervalMonths)` → `intervalPending` / `intervalValidated`.
7. Return. No step reads an upper-bound field; `overdue` is unreachable.

**The engine never evaluates `upper_bound_text_source`, `upper_bound_calculation` or `upper_bound_review_trigger_months`.** A test asserts these fields are never read by status computation.

### 6.5 Canonical review-reason identifiers

These 16 identifiers are the **only** review reasons. Domain model, status engine, UI mapping, policy examples, tests and acceptance criteria must use exactly these names. No aliases are permitted.

| ID | Meaning | Typical status |
|---|---|---|
| `dateOfBirthUnavailable` | Child date of birth missing or incoherent | `insufficientInformation` |
| `scheduleDataUnavailable` | Dose, permission or dependency data missing/incoherent | `insufficientInformation` |
| `recordDateUnknown` | Record exists with `date_precision = unknown` | `completedNeedsReview` |
| `recordDateEstimated` | Record exists with `date_precision = estimated` | `completedNeedsReview` |
| `recordDateIncoherent` | Record date before DOB or after today | `completedNeedsReview` |
| `recordIntervalBeforeOptimal` | Recorded date earlier than the source's optimal interval | `completedNeedsReview` |
| `previousDoseNotDocumented` | The directly referenced preceding dose has no record | `requiresProfessionalReview` / `completedNeedsReview` |
| `previousDoseDateUnknown` | Preceding dose exists but its date is unknown | `requiresProfessionalReview` |
| `previousDoseDateEstimated` | Preceding dose exists but its date is estimated | `requiresProfessionalReview` |
| `previousDoseDateIncoherent` | Preceding dose date is before DOB or after today | `requiresProfessionalReview` |
| `previousDoseSequenceNotDocumented` | An earlier dose in the chain (not the direct predecessor) is undocumented or unvalidated | `requiresProfessionalReview` / `completedNeedsReview` |
| `missingDoseSequence` | Source references an ordinal absent from that vaccine entry (IPV/OPV) | `requiresProfessionalReview` |
| `productLimitUnverified` | Product-specific age limit not established (rotavirus) | `requiresProfessionalReview` |
| `campaignRelationshipUnverified` | Routine table vs campaign relationship not established (influenza) | `requiresProfessionalReview` |
| `coadministrationGuidanceUnverified` | Coadministration guidance with SRP not to be inferred (yellow fever) | `requiresProfessionalReview` |
| `intervalAssignmentUnconfirmed` | Interval-to-dose assignment is an unconfirmed layout interpretation (SRP 2) | `requiresProfessionalReview` |

No reason refers to an upper bound. Block reasons are organizational safety restrictions; they never imply a contraindication, prohibition or clinical recommendation.

**Canonical → database `calculation_block_reason` mapping:**

| Canonical reason | DB value |
|---|---|
| `missingDoseSequence` | `missing_dose_sequence` |
| `productLimitUnverified` | `product_limit_unverified` |
| `campaignRelationshipUnverified` | `campaign_relationship_unverified` |
| `coadministrationGuidanceUnverified` | `coadministration_guidance_unverified` |
| `intervalAssignmentUnconfirmed` | `interval_assignment_unconfirmed` |

### 6.6 Policy examples

- BCG, newborn, today = DOB → `ageReached`, informational; not "late".
- BCG, no record, child 13 months → `ageReached`; the literal "hasta los 11 meses, 29 días" text is shown with the D6 note. No automatic review, no deadline.
- Pentavalente Primera, DOB 2026-01-15, today 2026-03-14 → `upcoming`; 2026-03-15 → `ageReached`.
- Pentavalente Tercera, DOB 2026-01-15, today 2026-07-15, Penta 1 exact but Penta 2 not documented → age reached (6 months) and dependency unresolved → `requiresProfessionalReview(previousDoseNotDocumented)`.
- Pentavalente Tercera, age 4 months, Penta 2 not documented → `upcoming` + warning "No hay registro de la dosis previa" (`previousDoseNotDocumented`).
- Pentavalente Segunda, DOB 2026-01-15, Penta 1 exact 2026-01-15: today 2026-05-14 → `upcoming` (age not reached); today 2026-05-15 → `intervalValidated` (age reached, 2-month interval elapsed).
- Pentavalente Tercera, Penta 1 exact 2026-01-15 and Penta 2 exact 2026-06-15 (5 months): today 2026-07-15 → `intervalPending` (age 6 months reached, reference 2026-08-15); today 2026-08-15 → `intervalValidated`.
- Pentavalente Cuarta with Penta 3 exact at 10 months, today at 20 months → `intervalPending` (reference 22 months), despite age 18–23 m.
- Pentavalente Tercera recorded exact, Penta 2 not documented → `completedNeedsReview(previousDoseNotDocumented)`; record retained.
- Pentavalente Tercera recorded exact, Penta 2 exact, Penta 1 undocumented → `completedNeedsReview(previousDoseSequenceNotDocumented)`.
- Pentavalente Segunda recorded exact three weeks after Penta 1 → `completedNeedsReview(recordIntervalBeforeOptimal)`; record retained, no repetition recommended.
- IPV Tercera, no record, age 8 months → `upcoming` + warning `missingDoseSequence`; at 6+ months → `requiresProfessionalReview(missingDoseSequence)`.
- SRP Segunda, no record, age 19 months → `requiresProfessionalReview(intervalAssignmentUnconfirmed)`; no interval calculation.
- Record with "No recuerdo la fecha exacta" → `completedNeedsReview(recordDateUnknown)`; no interval anchor.
- Estimated date → `completedNeedsReview(recordDateEstimated)`; no anchor.
- Record date before DOB → `completedNeedsReview(recordDateIncoherent)`.

### 6.7 Progress summary (D12)

Five mutually exclusive buckets. Each emitted row maps to exactly one bucket; the five bucket counts sum to the number of operational rows evaluated for the child (22 for a child inside the 0–59-month scope).

| Bucket (es) | Statuses included |
|---|---|
| **Registradas** | `completed` |
| **Más adelante** | `upcoming` |
| **Edad alcanzada** | `ageReached` |
| **Intervalo óptimo** | `intervalPending` + `intervalValidated` (bucket total; the row itself shows which sub-state applies) |
| **Con revisión** | `completedNeedsReview` + `requiresProfessionalReview` + `insufficientInformation` |

- `overdue` is never emitted and belongs to no bucket.
- The sub-count **"Más adelante con aviso de registro"** is a subset of `upcoming` (rows carrying `ruleWarning`); it is **never added again** to the total.
- For a child aged 60 months or more, the progress card is replaced by the D18 scope notice; no bucket totals are shown.
- No percentage, progress bar, protection score or immunity indicator.

Disclaimer: "Este resumen organiza tus registros. No indica que el niño o la niña esté protegido/a ni que corresponda vacunar hoy. No reemplaza una revisión profesional."

### 6.8 App-scope presentation for children aged 60+ months (D18 approved)

The 0–59-month scope is **app scope only**, never a clinical rule:

- The calendar always contains the 22 operational rows.
- For a child aged 60 months or more, the module shows a neutral notice: "Este calendario cubre de 0 a 59 meses. La información de la fuente sigue disponible."
- The 22 rows render as informational text with source age/interval wording; **no calculated status badges** and no progress buckets.
- Source information and the 35-row source screen remain accessible.
- Existing records are never invalidated, deleted, hidden or modified.
- 60 months is not presented as a clinical age limit.
- Childhood 0–59-month rows are unchanged for children below 60 months.

---

## 7. UI, routes, storage, privacy, accessibility and tests

### 7.1 Routes

| Route | Screen |
|---|---|
| `/vaccination` | Overview for active child |
| `/vaccination/calendar` | 22-row calendar grouped by source age |
| `/vaccination/dose/:doseId` | Dose detail |
| `/vaccination/record/new?doseId=...` | Register dose |
| `/vaccination/record/:recordId/edit` | Edit/delete |
| `/vaccination/history` | Chronological history |
| `/vaccination/card` | Private card images |
| `/vaccination/sources` | Version, 35 rows, 2027 notice |
| `/vaccination/review` | Professional-review guidance |

Root-level pushed screens using `_slidePage`. Invalid IDs show the existing error state.

### 7.2 Screens

1. **Overview:** active child, version badge "PAI Bolivia 2022 · Tabla N.º 3", counts, disclaimer, up to three items, actions.
2. **Calendar:** groups "Recién nacido", "2 meses", "4 meses", "6 meses", "7 meses", "12 meses", "18–23 meses", "4 años"; exact vaccine/dose/age text; IPV and OPV separate; filters Todas / Más adelante / Registradas / Con revisión.
3. **Dose detail:** exact vaccine, dose, age, interval, consideration; source page/version; rule status; dependency line; recorded data; "Sin verificación oficial"; actions. Boundary text, when present, carries the D6 note.
4. **Register:** date picker; Exacta / Estimada / No recuerdo; facility; notes (max 500); origin caregiver/physical card; notice "Información ingresada por ti, sin verificación oficial"; duplicate offers "Editar registro".
5. **Edit:** same form plus delete with confirmation; audit event.
6. **History:** newest first; date or "Fecha desconocida"; origin; "Sin verificación oficial"; edit.
7. **Card:** empty state, add/replace/delete private images, full-screen `InteractiveViewer`, privacy notice; no OCR/PDF/cloud.
8. **Sources:** version fields, all 35 rows grouped by vaccine, "Fuera del calendario infantil 0–59 meses" for the 13 out-of-scope rows, unresolved list, 2027 "Anunciado, no vigente".
9. **Review:** why review is needed; bring card, DOB, records; go to a health establishment; no diagnosis, prescription or contraindication.

### 7.3 Active-child integration

- Dashboard `vaccination` tile pushes `/vaccination`; other modules keep the preview.
- Child detail gets a vaccination card and "Ver vacunas", which calls `setActiveChild(child.id)` before navigating.
- Overview watches `familyControllerProvider`; switching the child updates automatically.
- Deleted active child falls back through the existing family-controller behavior.
- No second selector inside the module.

### 7.4 Private card storage

- `AppPhotoStorage.saveFromPath` gains an optional folder; default remains `child_photos`.
- Cards use `vaccination_cards/` under app documents.
- Timestamp + random suffix; allowed extensions; never store picker paths.
- Multiple images per child; shared-reference check before file deletion.
- Child deletion: query paths, delete DB row (cascade), then delete files after the transaction.
- No cloud, sync, OCR or PDF.

### 7.5 Privacy and security

- Local SQLite and app-private files only; no backend, accounts, analytics or telemetry.
- No child data in logs, crash reports or error messages.
- No gallery writes; no official-verification claim.
- Uninstall warning: local data and images are deleted.
- `android:allowBackup="false"` approved (D15); no cloud, sync, analytics or external transmission.
- No new permissions.

### 7.6 Design and accessibility

- Reuse Deep Teal, warm surfaces, Plus Jakarta Sans, `AppCard`, `AppBadge`, `AppButton`, `AppSectionHeader`, `AppStatusColors`.
- Icon + text for every status; never color alone.
- 48 dp targets; semantics labels; small screens 320×568; text scale 2.0; stacked cards.
- No red "Atrasada"/"Vencida" badge.
- All status badges carry "Estado organizativo, no indicación clínica".

### 7.7 Wording guardrails (D17 approved)

| Status | Label | Must not imply |
|---|---|---|
| `upcoming` | Edad recomendada aún no alcanzada | scheduling instruction |
| `ageReached` | Edad recomendada alcanzada | readiness to vaccinate |
| `intervalPending` | Intervalo óptimo no transcurrido | "wait", "do not vaccinate" |
| `intervalValidated` | Intervalo óptimo transcurrido | "can vaccinate now" |
| `completed` | Registrada | validity, immunity |
| `completedNeedsReview` | Registrada · datos por revisar | invalidation, repetition |
| `requiresProfessionalReview` | Requiere revisión profesional | diagnosis |
| `insufficientInformation` | Información insuficiente | lack of protection |

**Canonical reason → UI copy (D7/D17):**

| Reason ID | User-facing explanatory text (neutral) |
|---|---|
| `dateOfBirthUnavailable` | "Falta la fecha de nacimiento para calcular edades." |
| `scheduleDataUnavailable` | "No se pudo cargar la información del esquema." |
| `recordDateUnknown` | "El registro no tiene fecha; no se usa para calcular intervalos." |
| `recordDateEstimated` | "La fecha es estimada; no se usa para calcular intervalos." |
| `recordDateIncoherent` | "La fecha del registro no es coherente con la fecha de nacimiento o con hoy." |
| `recordIntervalBeforeOptimal` | "La dosis se registró antes del intervalo óptimo indicado en la fuente. El registro se conserva; la aplicación no recomienda repetirla." |
| `previousDoseNotDocumented` | "No hay registro de la dosis previa en la aplicación. Esto no significa que no se haya administrado." |
| `previousDoseDateUnknown` | "La dosis previa no tiene fecha registrada; el intervalo no se puede calcular." |
| `previousDoseDateEstimated` | "La fecha de la dosis previa es estimada; el intervalo no se puede calcular." |
| `previousDoseDateIncoherent` | "La fecha de la dosis previa no es coherente con la fecha de nacimiento o con hoy." |
| `previousDoseSequenceNotDocumented` | "Falta documentar una dosis anterior de la secuencia." |
| `missingDoseSequence` | "La fuente menciona una dosis que no está listada en esta vacuna; no se infiere." |
| `productLimitUnverified` | "El límite por producto no está establecido en la fuente disponible." |
| `campaignRelationshipUnverified` | "La relación entre el calendario y la campaña no está establecida." |
| `coadministrationGuidanceUnverified` | "La aplicación no infiere la indicación de administración conjunta con SRP." |
| `intervalAssignmentUnconfirmed` | "La relación del intervalo con esta dosis es una interpretación de formato no confirmada." |

Every reason maps to exactly one of these texts. None implies contraindication, prohibition or indication.

Forbidden stems in **status and count label keys only**: `puede vacun`, `no vacune`, `espere`, `atrasad`, `vencid`, `inválid`, `protegid`, `inmun`, `listo para`, `ya toca`. The disclaimer key is the single allow-listed exception (it negates "protegido"). Explanatory body text may contain explicit negations such as "el registro no se elimina ni se invalida"; only short labels are scanned. `moduleVaccinationDescription` becomes "Calendario, dosis registradas y estados por revisar." (D17 approved).

Block-reason copy must be organizational, never clinical. For example: "Esta dosis no se evalúa automáticamente porque la fuente no permite establecer una regla segura. La aplicación no determina si existe contraindicación, prohibición o indicación."

Approved explanatory copy:

- `intervalPending`: "Según la fecha registrada de la dosis previa, el intervalo óptimo indicado en la fuente aún no se cumple. La aplicación no indica esperar ni administrar antes; consulte con personal de salud."
- `intervalValidated`: "El intervalo óptimo indicado en la fuente ya transcurrió según la fecha registrada. Esto no confirma que corresponda vacunar hoy."
- `completedNeedsReview`: "Hay un registro de esta dosis, pero sus datos o la secuencia no permiten confirmarlo. El registro no se elimina ni se invalida; consulte si necesita aclararlo."
- `requiresProfessionalReview`: "La aplicación no puede evaluar este punto con la información disponible. Lleve el carné y los registros a un establecimiento de salud."

### 7.8 Test plan

**Dates:** leap day, month-end clamping, year boundary, 18/23/48/59-month arithmetic, round trip, injected today.

**Seed:** 35 source rows; 15 vaccines; 22 operational; 13 out-of-scope; A=4, A+I=6, D=12; IPV 1/3 only; OPV 2/4/5 only; Pentavalente 5 rows; 6 dependency edges and no others; SRP 2 display-only; one active version; 2027 inactive and dose-free; all `catch_up_supported = 0`, `overdue_supported = 0`; **every `upper_bound_review_trigger_months IS NULL`**; all dependency edges same-vaccine and acyclic; every `display_only` row has exactly one canonical block reason from `{missing_dose_sequence, product_limit_unverified, campaign_relationship_unverified, coadministration_guidance_unverified, interval_assignment_unconfirmed}`.

**Review reasons:** the `ReviewReason` enum contains **exactly** the 16 canonical identifiers in §6.5, with no aliases; a source-scan test rejects `sequenceNotDocumented`, `dateUnknown`, `dateEstimated`, `displayOnlyRule`, `intervalBeforeOptimal`, and the old block-reason names.

**Status engine:** newborn BCG; ages 2/4/6/12/18/23/48; before/at/after start; no `overdue`; no catch-up; **boundary text never changes status** (BCG at 13 months and 5 years stays `ageReached` with no dependency; Penta 1 at 5 years stays `ageReached`); dependency missing/unknown/estimated/incoherent; suboptimal interval → `completedNeedsReview(recordIntervalBeforeOptimal)` with the record retained and no repetition; deep chain; SRP 2 → `intervalAssignmentUnconfirmed`; display-only before/after age; unknown/estimated/future/before-DOB records; active child switch; no status reads boundary columns.

**Progress (D12):** each of the 22 rows maps to exactly one bucket; the five buckets sum to 22 inside the 0–59-month scope; `intervalPending` and `intervalValidated` both count inside "Intervalo óptimo"; "Más adelante con aviso de registro" is a subset of "Más adelante" and is not added to the total; no percentage; disclaimer present.

**Repository/DB:** v1→v3 and v2→v3 preserve all Phase 2 data; seed idempotence; reopen persistence; FK integrity; duplicate rejection; cascade deletion; audit events; attachment CRUD; shared-reference file safety; child deletion cleanup; no `child_vaccination_record` column stores derived status.

**Widget:** overview states; calendar grouping/filters; IPV/OPV separate; dose detail; form validation; duplicate handling; history; card viewer; sources; 2027 inactive; review screen; dashboard navigation; child detail sets active child; light/dark; 320×568; text scale 2.0; no overflow; warning visibility before age; block-reason copy contains no clinical imperative.

**D15/D17/D18:** manifest has `android:allowBackup="false"` and no added permissions; forbidden-stem scan on status/count label keys; `moduleVaccinationDescription` equals the approved string; children aged 60+ months see the scope notice, informational rows without badges, no progress buckets, and all records remain intact.

**Manual Android QA:** install over Phase 2 without data loss; register doses; restart; photo picker paths; delete child with cards; 2027 not selectable; dark theme, large font, small screen; verify backup disabled in manifest.

### 7.9 Validation commands for Stage B

```powershell
flutter analyze
flutter test
flutter build apk --debug
```

---

## 8. Approval decisions — all resolved

### 8.1 Resolution table

| ID | Decision | Status |
|---|---|---|
| D1 | Split: 4 `age_only` / 6 `age_and_interval` / 12 `display_only` | Resolved (consequence of D5) |
| D2 | `due` removed; `ageReached` and `intervalValidated` are informational, not readiness | Resolved (consequence of D4) |
| D3 | Full-chain validation; "not documented" ≠ "not administered"; documented doses never invalidated by gaps | Resolved |
| D4 | `upcoming` + visible warning before age; review once age reached | Resolved |
| D5 | SRP second dose `display_only`; the clinical interval interpretation remains unconfirmed | Resolved (classification) |
| D6 | No automatic age-boundary triggers; every trigger NULL; literal text only | Resolved |
| D7 | All 12 `display_only` rows unchanged; explicit block reasons; no contraindication implied | **Approved by delegated decision** |
| D8 | Record before optimal interval stays saved; `completedNeedsReview`; neutral text; never invalidated; no repeat recommendation | **Approved by delegated decision** |
| D9 | Reference date only from a valid exact predecessor; informational; never an appointment or authorization | **Approved by delegated decision** |
| D10 | Additive v3 schema with `dose_dependencies`, `age_and_interval`, NULL-only boundary triggers, new tables/indexes | **Approved by delegated decision** |
| D11 | Calculated status never persisted; derived from DOB, injected today, active version, rules, records and dependency validation | **Approved by delegated decision** |
| D12 | Five mutually exclusive counts, explicit mapping, subset warning count, no percentages, disclaimer kept | **Approved by delegated decision** |
| D13 | `bo-pai-2022` active; `bo-pai-2027-announced` inactive/dose-free; news/campaigns never modify the active schedule | **Approved by delegated decision** |
| D14 | No catch-up, restart, `overdue`, invented minimums, grace periods, unverified product maxima, automatic repetition or eligibility | **Approved by delegated decision** |
| D15 | `android:allowBackup="false"`; no cloud/sync/analytics; no added permissions | **Approved by delegated decision** |
| D16 | No new packages; additive v2→v3 migration; Phase 2 stack preserved | **Approved by delegated decision** |
| D17 | Neutral labels, forbidden-word test, revised `moduleVaccinationDescription`, organizational-vs-clinical distinction | **Approved by delegated decision** |
| D18 | Children 60+ months: neutral notice, source rows informational without badges, records untouched, 60 months not clinical | **Approved by delegated decision** |

### 8.2 Scope of these approvals

- D7–D18 were approved on 2026-12-14 by delegated planning decision.
- These approvals are **product, safety and documentation decisions**. They are **not clinical validation** and **not official Ministry approval**.
- No source wording was changed or reinterpreted.
- Stage B remains **unauthorized** until the user explicitly starts implementation.

### 8.3 D7/D15 implementation notes

- D7: `display_only` is an in-app organizational safety restriction. UI copy must state that these rows are not automatically evaluated and that the app does not determine contraindication, prohibition or indication.
- D15: add `android:allowBackup="false"` to the `<application>` element; verify the manifest adds no permissions and keeps `applicationId = com.semafororespiratorio.app`.
- D17: `moduleVaccinationDescription` becomes "Calendario, dosis registradas y estados por revisar."

---

## 9. Stage B file placement and commands (not executed)

### 9.1 New files

```text
lib/features/vaccination/application/vaccination_controller.dart
lib/features/vaccination/application/vaccination_providers.dart
lib/features/vaccination/application/vaccination_view_models.dart

lib/features/vaccination/data/models/schedule_version.dart
lib/features/vaccination/data/models/vaccine.dart
lib/features/vaccination/data/models/source_table_row.dart
lib/features/vaccination/data/models/scheduled_dose.dart
lib/features/vaccination/data/models/dose_dependency.dart
lib/features/vaccination/data/models/child_vaccination_record.dart
lib/features/vaccination/data/models/vaccination_card_attachment.dart
lib/features/vaccination/data/models/vaccination_record_event.dart

lib/features/vaccination/data/schedule/bo_pai_2022_table3.dart
lib/features/vaccination/data/schedule/bo_pai_2027_announced.dart
lib/features/vaccination/data/schedule/vaccination_schedule_seeder.dart

lib/features/vaccination/data/vaccination_repository.dart
lib/features/vaccination/data/vaccination_schedule_repository.dart
lib/features/vaccination/data/vaccination_card_repository.dart

lib/features/vaccination/domain/calendar_date.dart
lib/features/vaccination/domain/vaccination_status.dart
lib/features/vaccination/domain/review_reason.dart
lib/features/vaccination/domain/sequence_validator.dart
lib/features/vaccination/domain/vaccination_status_engine.dart
lib/features/vaccination/domain/vaccination_progress.dart
lib/features/vaccination/domain/vaccination_validators.dart

lib/features/vaccination/presentation/vaccination_overview_screen.dart
lib/features/vaccination/presentation/vaccination_calendar_screen.dart
lib/features/vaccination/presentation/vaccination_dose_detail_screen.dart
lib/features/vaccination/presentation/vaccination_record_form_screen.dart
lib/features/vaccination/presentation/vaccination_history_screen.dart
lib/features/vaccination/presentation/vaccination_card_screen.dart
lib/features/vaccination/presentation/vaccination_sources_screen.dart
lib/features/vaccination/presentation/professional_review_screen.dart

lib/features/vaccination/presentation/widgets/vaccination_status_badge.dart
lib/features/vaccination/presentation/widgets/vaccination_dose_tile.dart
lib/features/vaccination/presentation/widgets/vaccination_progress_card.dart
lib/features/vaccination/presentation/widgets/vaccination_child_header.dart
lib/features/vaccination/presentation/widgets/vaccination_source_note.dart
lib/features/vaccination/presentation/widgets/vaccination_privacy_card.dart
```

### 9.2 Files to modify

```text
lib/core/database/app_database.dart          # schemaVersion 3; case 3
lib/core/services/photo_storage.dart         # optional folder; default child_photos
lib/core/constants/app_routes.dart           # vaccination routes
lib/app/router.dart                          # vaccination routes
lib/features/dashboard/presentation/dashboard_screen.dart
lib/features/family/presentation/child_detail_screen.dart
lib/features/family/application/family_controller.dart
lib/l10n/app_es.arb
android/app/src/main/AndroidManifest.xml        # android:allowBackup="false"; no new permissions
README.md
```

### 9.3 New tests

```text
test/unit/calendar_date_test.dart
test/unit/vaccination_schedule_seed_test.dart
test/unit/vaccination_status_engine_test.dart
test/unit/vaccination_database_test.dart
test/unit/vaccination_repository_test.dart
test/unit/vaccination_card_repository_test.dart
test/widget/vaccination_overview_test.dart
test/widget/vaccination_calendar_test.dart
test/widget/vaccination_record_form_test.dart
test/widget/vaccination_history_test.dart
test/widget/vaccination_card_test.dart
test/widget/vaccination_sources_test.dart
test/widget/child_detail_vaccination_test.dart
test/helpers/vaccination_fixtures.dart
```

### 9.4 Stage B order

1. `CalendarDate` + tests.
2. Schema v3 + migrations.
3. Source constants + seeder (35 rows, 22 doses, 6 edges).
4. `SequenceValidator` + tests.
5. Status engine + tests (including D6 no-trigger assertions).
6. Repositories/controller.
7. UI/routes/localization + widget tests (D17 wording).
8. Card storage and deletion cleanup.
9. Android manifest `allowBackup="false"` + permission check (D15).
10. `flutter analyze`, `flutter test`, `flutter build apk --debug`.
11. Manual Android QA.
12. Commit only after explicit authorization.

### 9.5 Commands (not executed)

```powershell
flutter pub get
flutter gen-l10n
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

---

## 10. Residual risks and unresolved source questions

1. The 2022 manual is the supplied base; later operational resolutions may exist.
2. IPV/OPV interval cells reference absent ordinals; no inference.
3. Rotavirus product-specific maximum unresolved.
4. 2026 influenza campaign relationship to the routine table unresolved.
5. SRP/yellow-fever co-administration is informational only.
6. Exact effective date of the 2022 manual is not printed on the pages read.
7. The 2027 announcement has no operational table or effective date.
8. SRP interval-cell assignment is an unconfirmed layout interpretation.
9. No verified public URL for the manual in the project.
10. Android backup is disabled by decision D15; verify the manifest carries no new permissions.
11. Seeding failure must surface through the startup-failure screen.
12. Large-text/small-screen layouts must stack cards.
13. Without boundary triggers, a child far beyond a textual limit still sees `ageReached` plus the literal text; this is a deliberate consequence of D6.
14. Children aged 60+ months receive the approved D18 app-scope presentation; 60 months is not a clinical limit.

---

## 11. Final validation checklist

- [x] All 35 Table No. 3 rows accounted for; none merged, renamed or removed.
- [x] 22 operational rows are not confused with the 35-row source table; 13 remain source-only.
- [x] IPV and OPV remain separate with original ordinals; no IPV Segunda, no OPV Primera.
- [x] 4 `age_only` + 6 `age_and_interval` + 12 `display_only` = 22.
- [x] Exactly 6 dependency edges: Pentavalente 4, Neumocócica 2.
- [x] SRP second dose is `display_only`, interval interpretation stored separately.
- [x] D3 chain rules retained; "not documented" ≠ "not administered".
- [x] D4 pre-age warning and age-reached review independent of boundary text.
- [x] D6: every `upper_bound_review_trigger_months` is NULL; no boundary-based status, warning or record change.
- [x] D7: all 12 `display_only` rows unchanged; block reasons renamed to `productLimitUnverified`, `campaignRelationshipUnverified`, `coadministrationGuidanceUnverified`; no contraindication implied.
- [x] D8: early records stay saved, become `completedNeedsReview(recordIntervalBeforeOptimal)`, never invalidated or repeated automatically.
- [x] D9: reference date only from a valid exact predecessor, informational only.
- [x] D10: additive v3 schema with `dose_dependencies` and NULL-only boundary triggers.
- [x] D11: derived status never persisted.
- [x] D12: five exclusive buckets with explicit mapping; sub-count not double counted.
- [x] D13: 2022 active, 2027 inactive/dose-free; no silent schedule changes.
- [x] D14: no catch-up, minimum interval, grace period, unverified product maximum or automatic eligibility.
- [x] D15: `android:allowBackup="false"`; no added permissions.
- [x] D16: no new packages; additive v2→v3 preserves Phase 2 data.
- [x] D17: neutral labels, forbidden-stem test, approved `moduleVaccinationDescription`.
- [x] D18: 60+ months app-scope notice, informational rows without badges, records untouched.
- [x] Canonical review-reason list (16 IDs) used consistently; old aliases removed.
- [x] No `overdue` emission; no protection percentage.
- [x] Phase 2 data preserved by an additive v2→v3 migration.

---

## 12. Confirmations

- **Files read:** `docs/phase3/Manual_Tecnico_Pai_2022.pdf` (Table No. 3, pp. 53–56, §§2.6–2.8), `docs/phase3/PHASE3_VACCINATION_REFERENCE.md`, `lib/core/database/app_database.dart`, `lib/l10n/app_es.arb` (vaccination preview keys), repository status and history.
- **Files modified:** this planning report only (`docs/phase3/STAGE_A2_PLAN.md`). No application source, schema, migration, test, dependency or Git object was changed.
- **Application code changed:** no.
- **Database migrations executed:** no.
- **Dependencies changed:** no.
- **Commit created:** no.
- **Stage B started:** no.
- **Decisions:** D1–D18 resolved for planning; D7–D18 approved by delegated planning decision on 2026-12-14. These are not clinical validation or official Ministry approval.

Stage A2 planning is finalized. Implementation is **not authorized**. Awaiting explicit user authorization to begin Stage B.
