import 'vaccination_seed_models.dart';

/// Announced 2027 changes are metadata only.
///
/// The announcement is not an operational schedule, has no effective date and
/// contains no source rows or doses. It must never replace `bo-pai-2022`.
const String boPai2027AnnouncedVersionId = 'bo-pai-2027-announced';

const ScheduleVersionSeed boPai2027AnnouncedVersion = ScheduleVersionSeed(
  id: boPai2027AnnouncedVersionId,
  countryCode: 'BO',
  issuer: 'Ministerio de Salud y Deportes — PAI',
  title: 'Anuncio de ampliación del esquema de vacunación 2027',
  edition: null,
  publicationYear: 2026,
  regulatoryReference: null,
  sourceDocumentPath: null,
  sourceUrl:
      'https://www.minsalud.gob.bo/9698-ministerio-de-salud-y-deportes-'
      'ampliara-esquema-de-vacunacion-en-2027',
  publicationDate: '2026-11-17',
  effectiveFrom: null,
  effectiveTo: null,
  verificationStatus: 'announced_not_effective',
  notes:
      'Anuncio institucional; no es una tabla operativa ni una norma vigente. '
      'Sin dosis asociadas.',
  isActive: false,
);
