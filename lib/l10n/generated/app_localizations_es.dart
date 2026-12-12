// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'Semáforo Respiratorio';

  @override
  String get appTagline => 'Crecer protegido.';

  @override
  String get actionContinue => 'Continuar';

  @override
  String get actionBack => 'Atrás';

  @override
  String get actionStart => 'Comenzar';

  @override
  String get actionClose => 'Cerrar';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionGoHome => 'Ir al inicio';

  @override
  String get actionRetry => 'Reintentar';

  @override
  String get actionSettings => 'Abrir ajustes';

  @override
  String get comingSoon => 'En preparación';

  @override
  String get navHome => 'Inicio';

  @override
  String get navTrafficLight => 'Semáforo';

  @override
  String get navLearn => 'Aprender';

  @override
  String get navFamily => 'Familia';

  @override
  String get onboardingWelcomeEyebrow => 'CRECER PROTEGIDO';

  @override
  String get onboardingWelcomeTitle => 'Cada respiro cuenta';

  @override
  String get onboardingWelcomeBody =>
      'Semáforo Respiratorio acompaña a familias con niños y niñas de 0 a 59 meses con información clara para cuidar su salud respiratoria.';

  @override
  String get onboardingWelcomeIllustrationSemantics =>
      'Ilustración de ondas suaves que representan la respiración.';

  @override
  String get onboardingSemaphoreEyebrow => 'UNA GUÍA PARA ACTUAR';

  @override
  String get onboardingSemaphoreTitle => 'Aprende a reconocer las señales';

  @override
  String get onboardingSemaphoreBody =>
      'El semáforo respiratorio organiza la información en tres niveles: prevención, evaluación oportuna y emergencia. Una guía sencilla para actuar con calma.';

  @override
  String get onboardingSemaphoreIllustrationSemantics =>
      'Ilustración de un semáforo respiratorio con tres niveles de color.';

  @override
  String get onboardingPrivacyEyebrow => 'SIN CUENTAS NI REGISTRO';

  @override
  String get onboardingPrivacyTitle => 'Privacidad desde el primer paso';

  @override
  String get onboardingPrivacyBody =>
      'Puedes usar la aplicación sin crear una cuenta. En esta etapa solo guardamos tus preferencias de uso en el dispositivo. Todavía no se solicitan datos de niños o niñas.';

  @override
  String get onboardingPrivacyIllustrationSemantics =>
      'Ilustración de una familia protegida por un arco.';

  @override
  String get onboardingAcknowledgment =>
      'Entiendo que esta aplicación es educativa y no reemplaza la valoración de un profesional de salud.';

  @override
  String get onboardingAcknowledgmentRequired =>
      'Marca la casilla para continuar.';

  @override
  String get onboardingSaveError =>
      'No pudimos guardar tu avance. Inténtalo de nuevo.';

  @override
  String onboardingStepLabel(int current, int total) {
    return 'Paso $current de $total';
  }

  @override
  String get dashboardMorning => 'Buenos días';

  @override
  String get dashboardAfternoon => 'Buenas tardes';

  @override
  String get dashboardEvening => 'Buenas noches';

  @override
  String get dashboardSubtitle => 'Acompaña cada respiro de tu familia.';

  @override
  String get dashboardSemaphoreEyebrow => 'SEMÁFORO RESPIRATORIO';

  @override
  String get dashboardSemaphoreTitle => 'Aprende a reconocer las señales';

  @override
  String get dashboardSemaphoreBody =>
      'Una guía clara para saber cuándo buscar ayuda.';

  @override
  String get dashboardSemaphoreCta => 'Conocer el semáforo';

  @override
  String get dashboardSemaphoreGreen => 'Prevención';

  @override
  String get dashboardSemaphoreYellow => 'Evaluación';

  @override
  String get dashboardSemaphoreRed => 'Emergencia';

  @override
  String get dashboardSemaphoreIllustrationSemantics =>
      'Ilustración del semáforo respiratorio.';

  @override
  String get dashboardChildCardTitle => 'Tu familia, en un solo lugar';

  @override
  String get dashboardChildCardBody =>
      'Los perfiles de niños y niñas llegarán en la siguiente etapa. Aquí podrás reunir vacunas, crecimiento y recordatorios.';

  @override
  String get dashboardChildCardBadge => 'Próxima etapa';

  @override
  String get dashboardRouteTitle => 'Tu ruta de cuidado';

  @override
  String get dashboardRouteSubtitle =>
      'Herramientas pensadas para acompañar cada etapa.';

  @override
  String get dashboardTrustTitle => 'Un espacio seguro para aprender';

  @override
  String get dashboardTrustNoAccount => 'Sin cuentas ni registro';

  @override
  String get dashboardTrustOffline => 'Funciona sin conexión';

  @override
  String get dashboardTrustPreferences =>
      'Tus preferencias se quedan en tu dispositivo';

  @override
  String get dashboardTrustEducation =>
      'Información educativa, no diagnósticos';

  @override
  String get safetyDisclaimerTitle => 'Importante';

  @override
  String get safetyDisclaimerBody =>
      'Esta aplicación es educativa y no diagnostica enfermedades. No reemplaza la valoración de un profesional de salud. Ante una señal de alarma, acude de inmediato a un servicio de salud.';

  @override
  String get trafficTitle => 'Semáforo respiratorio';

  @override
  String get trafficSubtitle =>
      'Reconoce el nivel de atención que corresponde a cada situación.';

  @override
  String get trafficPreviewBadge => 'Vista educativa';

  @override
  String get trafficPreviewNote =>
      'La evaluación detallada de señales y las referencias clínicas se incorporarán con contenido validado en una próxima etapa.';

  @override
  String get trafficGreenTitle => 'Verde · Prevención';

  @override
  String get trafficGreenBody =>
      'Hábitos protectores para mantener las vías respiratorias saludables y reducir riesgos.';

  @override
  String get trafficYellowTitle => 'Amarillo · Evaluación oportuna';

  @override
  String get trafficYellowBody =>
      'Situaciones que requieren consultar con un profesional de salud sin esperar a que empeoren.';

  @override
  String get trafficRedTitle => 'Rojo · Emergencia';

  @override
  String get trafficRedBody =>
      'Señales de peligro que requieren atención médica inmediata.';

  @override
  String get trafficActionTitle => 'Cómo usar esta guía';

  @override
  String get trafficActionOneTitle => 'Observa';

  @override
  String get trafficActionOneBody =>
      'Presta atención a cómo respira y cómo se comporta el niño o la niña.';

  @override
  String get trafficActionTwoTitle => 'Compara';

  @override
  String get trafficActionTwoBody =>
      'Revisa si la situación se parece más a la prevención, a la evaluación o a la emergencia.';

  @override
  String get trafficActionThreeTitle => 'Actúa';

  @override
  String get trafficActionThreeBody =>
      'Si algo te preocupa, busca orientación profesional. En una emergencia, no esperes.';

  @override
  String get learnTitle => 'Escuela para padres';

  @override
  String get learnSubtitle =>
      'Guías breves para cuidar la salud respiratoria de tu familia.';

  @override
  String get learnEmptyTitle => 'Estamos preparando la biblioteca';

  @override
  String get learnEmptyBody =>
      'Organizamos contenido sobre prevención respiratoria, lactancia, higiene, ventilación del hogar y cuidado general. Cada material incluirá su fuente y fecha cuando esté disponible.';

  @override
  String get learnTopicsTitle => 'Temas que encontrarás';

  @override
  String get learnTopicPneumonia => 'Neumonía infantil';

  @override
  String get learnTopicInfections => 'Infecciones respiratorias';

  @override
  String get learnTopicBreastfeeding => 'Lactancia materna';

  @override
  String get learnTopicHygiene => 'Higiene y lavado de manos';

  @override
  String get learnTopicVentilation => 'Ventilación del hogar';

  @override
  String get learnTopicVaccination => 'Vacunación';

  @override
  String get learnTopicDevelopment => 'Crecimiento y desarrollo';

  @override
  String get learnSourceNote =>
      'El contenido educativo se incorporará de forma gradual y con fuentes verificables.';

  @override
  String get learnCta => 'Explorar el semáforo';

  @override
  String get learnIllustrationSemantics =>
      'Ilustración de un libro abierto con hojas y formas suaves.';

  @override
  String get familyTitle => 'Tu familia';

  @override
  String get familySubtitle =>
      'Un espacio privado para acompañar a cada niño o niña.';

  @override
  String get familyEmptyTitle => 'Perfiles en preparación';

  @override
  String get familyEmptyBody =>
      'En la siguiente etapa podrás crear un perfil por niño o niña y reunir su historial de vacunas, crecimiento y recordatorios.';

  @override
  String get familyPrivacyTitle => 'Todavía no se solicitan datos personales';

  @override
  String get familyPrivacyBody =>
      'En esta etapa la aplicación solo guarda tus preferencias en el dispositivo. Los datos de menores se incorporarán con controles de privacidad en la siguiente etapa.';

  @override
  String get familyBadge => 'Próxima etapa';

  @override
  String get familyIllustrationSemantics =>
      'Ilustración de dos siluetas bajo un arco protector.';

  @override
  String get moduleVaccinationTitle => 'Vacunas';

  @override
  String get moduleVaccinationDescription =>
      'Calendario, dosis aplicadas y próximas vacunas.';

  @override
  String get moduleDigitalCardTitle => 'Tarjeta de vacunación';

  @override
  String get moduleDigitalCardDescription =>
      'Un registro personal complementario de vacunas.';

  @override
  String get moduleGrowthTitle => 'Crecimiento';

  @override
  String get moduleGrowthDescription =>
      'Peso, talla y evolución a lo largo del tiempo.';

  @override
  String get moduleRiskFactorsTitle => 'Riesgos del hogar';

  @override
  String get moduleRiskFactorsDescription =>
      'Humo, ventilación y hábitos que protegen.';

  @override
  String get moduleRemindersTitle => 'Recordatorios';

  @override
  String get moduleRemindersDescription =>
      'Avisos para vacunas y controles de salud.';

  @override
  String get moduleHealthCentersTitle => 'Centros de salud';

  @override
  String get moduleHealthCentersDescription =>
      'Opciones de atención en Tarija.';

  @override
  String get moduleParentSchoolTitle => 'Escuela para padres';

  @override
  String get moduleParentSchoolDescription =>
      'Guías breves para el cuidado respiratorio.';

  @override
  String get moduleMultimediaTitle => 'Biblioteca multimedia';

  @override
  String get moduleMultimediaDescription =>
      'Videos, audios y materiales para aprender.';

  @override
  String get moduleOfficialSearchTitle => 'Búsqueda oficial';

  @override
  String get moduleOfficialSearchDescription =>
      'Recursos educativos de fuentes oficiales.';

  @override
  String get modulePassportTitle => 'Pasaporte preventivo';

  @override
  String get modulePassportDescription =>
      'Un resumen profesional del cuidado de tu hijo o hija.';

  @override
  String get modulePreviewBadge => 'En preparación';

  @override
  String get modulePreviewBody =>
      'Estamos preparando esta sección con el cuidado que tu familia merece. Se habilitará en una próxima actualización.';

  @override
  String get modulePreviewIncludes => 'Qué encontrarás aquí';

  @override
  String get modulePreviewSafety =>
      'Mientras tanto, puedes consultar la guía educativa del semáforo respiratorio.';

  @override
  String get modulePreviewCta => 'Ver el semáforo';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsAppearanceTitle => 'Apariencia';

  @override
  String get settingsAppearanceSubtitle => 'Elige cómo se ve la aplicación.';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeSystemDescription => 'Sigue el tema del dispositivo.';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeLightDescription => 'Fondos cálidos y luminosos.';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsThemeDarkDescription =>
      'Descanso visual en ambientes con poca luz.';

  @override
  String get settingsLanguageTitle => 'Idioma';

  @override
  String get settingsLanguageSubtitle =>
      'La interfaz está disponible en español.';

  @override
  String get settingsSpanish => 'Español (Bolivia)';

  @override
  String get settingsSpanishDescription => 'Idioma activo.';

  @override
  String get settingsQuechua => 'Quechua';

  @override
  String get settingsQuechuaPending => 'En validación';

  @override
  String get settingsQuechuaDescription =>
      'Se habilitará después de la validación lingüística y médica.';

  @override
  String get settingsPrivacyTitle => 'Privacidad en esta etapa';

  @override
  String get settingsPrivacyBody =>
      'No se solicitan datos de niños o niñas. Solo guardamos en tu dispositivo el avance del onboarding, el tema y el idioma. No se envía información a servidores.';

  @override
  String get settingsScopeTitle => 'Alcance de la aplicación';

  @override
  String get settingsScopeBody =>
      'Semáforo Respiratorio ofrece información educativa. No diagnostica ni descarta enfermedades y no reemplaza la atención de un profesional de salud.';

  @override
  String get settingsAboutTitle => 'Acerca de';

  @override
  String get settingsAboutBody =>
      'Una aplicación educativa para familias con niños y niñas de 0 a 59 meses. Crecer protegido.';

  @override
  String get settingsVersionLabel => 'Versión';

  @override
  String get settingsNoAccount => 'No se requiere cuenta.';

  @override
  String get errorTitle => 'No encontramos esta pantalla';

  @override
  String get errorBody => 'Puedes volver al inicio y continuar.';

  @override
  String get semanticsBrandMark => 'Semáforo Respiratorio';

  @override
  String get semanticsBack => 'Volver';

  @override
  String semanticsOpenModule(String module) {
    return 'Abrir $module';
  }

  @override
  String semanticsStepProgress(int current, int total) {
    return 'Paso $current de $total';
  }
}
