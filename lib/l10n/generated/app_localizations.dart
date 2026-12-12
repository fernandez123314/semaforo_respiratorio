import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('es')];

  /// No description provided for @appName.
  ///
  /// In es, this message translates to:
  /// **'Semáforo Respiratorio'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In es, this message translates to:
  /// **'Crecer protegido.'**
  String get appTagline;

  /// No description provided for @actionContinue.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get actionContinue;

  /// No description provided for @actionBack.
  ///
  /// In es, this message translates to:
  /// **'Atrás'**
  String get actionBack;

  /// No description provided for @actionStart.
  ///
  /// In es, this message translates to:
  /// **'Comenzar'**
  String get actionStart;

  /// No description provided for @actionClose.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get actionClose;

  /// No description provided for @actionCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get actionCancel;

  /// No description provided for @actionGoHome.
  ///
  /// In es, this message translates to:
  /// **'Ir al inicio'**
  String get actionGoHome;

  /// No description provided for @actionRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get actionRetry;

  /// No description provided for @actionSettings.
  ///
  /// In es, this message translates to:
  /// **'Abrir ajustes'**
  String get actionSettings;

  /// No description provided for @comingSoon.
  ///
  /// In es, this message translates to:
  /// **'En preparación'**
  String get comingSoon;

  /// No description provided for @navHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navHome;

  /// No description provided for @navTrafficLight.
  ///
  /// In es, this message translates to:
  /// **'Semáforo'**
  String get navTrafficLight;

  /// No description provided for @navLearn.
  ///
  /// In es, this message translates to:
  /// **'Aprender'**
  String get navLearn;

  /// No description provided for @navFamily.
  ///
  /// In es, this message translates to:
  /// **'Familia'**
  String get navFamily;

  /// No description provided for @onboardingWelcomeEyebrow.
  ///
  /// In es, this message translates to:
  /// **'CRECER PROTEGIDO'**
  String get onboardingWelcomeEyebrow;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Cada respiro cuenta'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In es, this message translates to:
  /// **'Semáforo Respiratorio acompaña a familias con niños y niñas de 0 a 59 meses con información clara para cuidar su salud respiratoria.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingWelcomeIllustrationSemantics.
  ///
  /// In es, this message translates to:
  /// **'Ilustración de ondas suaves que representan la respiración.'**
  String get onboardingWelcomeIllustrationSemantics;

  /// No description provided for @onboardingSemaphoreEyebrow.
  ///
  /// In es, this message translates to:
  /// **'UNA GUÍA PARA ACTUAR'**
  String get onboardingSemaphoreEyebrow;

  /// No description provided for @onboardingSemaphoreTitle.
  ///
  /// In es, this message translates to:
  /// **'Aprende a reconocer las señales'**
  String get onboardingSemaphoreTitle;

  /// No description provided for @onboardingSemaphoreBody.
  ///
  /// In es, this message translates to:
  /// **'El semáforo respiratorio organiza la información en tres niveles: prevención, evaluación oportuna y emergencia. Una guía sencilla para actuar con calma.'**
  String get onboardingSemaphoreBody;

  /// No description provided for @onboardingSemaphoreIllustrationSemantics.
  ///
  /// In es, this message translates to:
  /// **'Ilustración de un semáforo respiratorio con tres niveles de color.'**
  String get onboardingSemaphoreIllustrationSemantics;

  /// No description provided for @onboardingPrivacyEyebrow.
  ///
  /// In es, this message translates to:
  /// **'SIN CUENTAS NI REGISTRO'**
  String get onboardingPrivacyEyebrow;

  /// No description provided for @onboardingPrivacyTitle.
  ///
  /// In es, this message translates to:
  /// **'Privacidad desde el primer paso'**
  String get onboardingPrivacyTitle;

  /// No description provided for @onboardingPrivacyBody.
  ///
  /// In es, this message translates to:
  /// **'Puedes usar la aplicación sin crear una cuenta. En esta etapa solo guardamos tus preferencias de uso en el dispositivo. Todavía no se solicitan datos de niños o niñas.'**
  String get onboardingPrivacyBody;

  /// No description provided for @onboardingPrivacyIllustrationSemantics.
  ///
  /// In es, this message translates to:
  /// **'Ilustración de una familia protegida por un arco.'**
  String get onboardingPrivacyIllustrationSemantics;

  /// No description provided for @onboardingAcknowledgment.
  ///
  /// In es, this message translates to:
  /// **'Entiendo que esta aplicación es educativa y no reemplaza la valoración de un profesional de salud.'**
  String get onboardingAcknowledgment;

  /// No description provided for @onboardingAcknowledgmentRequired.
  ///
  /// In es, this message translates to:
  /// **'Marca la casilla para continuar.'**
  String get onboardingAcknowledgmentRequired;

  /// No description provided for @onboardingSaveError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar tu avance. Inténtalo de nuevo.'**
  String get onboardingSaveError;

  /// No description provided for @onboardingStepLabel.
  ///
  /// In es, this message translates to:
  /// **'Paso {current} de {total}'**
  String onboardingStepLabel(int current, int total);

  /// No description provided for @dashboardMorning.
  ///
  /// In es, this message translates to:
  /// **'Buenos días'**
  String get dashboardMorning;

  /// No description provided for @dashboardAfternoon.
  ///
  /// In es, this message translates to:
  /// **'Buenas tardes'**
  String get dashboardAfternoon;

  /// No description provided for @dashboardEvening.
  ///
  /// In es, this message translates to:
  /// **'Buenas noches'**
  String get dashboardEvening;

  /// No description provided for @dashboardSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Acompaña cada respiro de tu familia.'**
  String get dashboardSubtitle;

  /// No description provided for @dashboardSemaphoreEyebrow.
  ///
  /// In es, this message translates to:
  /// **'SEMÁFORO RESPIRATORIO'**
  String get dashboardSemaphoreEyebrow;

  /// No description provided for @dashboardSemaphoreTitle.
  ///
  /// In es, this message translates to:
  /// **'Aprende a reconocer las señales'**
  String get dashboardSemaphoreTitle;

  /// No description provided for @dashboardSemaphoreBody.
  ///
  /// In es, this message translates to:
  /// **'Una guía clara para saber cuándo buscar ayuda.'**
  String get dashboardSemaphoreBody;

  /// No description provided for @dashboardSemaphoreCta.
  ///
  /// In es, this message translates to:
  /// **'Conocer el semáforo'**
  String get dashboardSemaphoreCta;

  /// No description provided for @dashboardSemaphoreGreen.
  ///
  /// In es, this message translates to:
  /// **'Prevención'**
  String get dashboardSemaphoreGreen;

  /// No description provided for @dashboardSemaphoreYellow.
  ///
  /// In es, this message translates to:
  /// **'Evaluación'**
  String get dashboardSemaphoreYellow;

  /// No description provided for @dashboardSemaphoreRed.
  ///
  /// In es, this message translates to:
  /// **'Emergencia'**
  String get dashboardSemaphoreRed;

  /// No description provided for @dashboardSemaphoreIllustrationSemantics.
  ///
  /// In es, this message translates to:
  /// **'Ilustración del semáforo respiratorio.'**
  String get dashboardSemaphoreIllustrationSemantics;

  /// No description provided for @dashboardChildCardTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu familia, en un solo lugar'**
  String get dashboardChildCardTitle;

  /// No description provided for @dashboardChildCardBody.
  ///
  /// In es, this message translates to:
  /// **'Los perfiles de niños y niñas llegarán en la siguiente etapa. Aquí podrás reunir vacunas, crecimiento y recordatorios.'**
  String get dashboardChildCardBody;

  /// No description provided for @dashboardChildCardBadge.
  ///
  /// In es, this message translates to:
  /// **'Próxima etapa'**
  String get dashboardChildCardBadge;

  /// No description provided for @dashboardRouteTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu ruta de cuidado'**
  String get dashboardRouteTitle;

  /// No description provided for @dashboardRouteSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Herramientas pensadas para acompañar cada etapa.'**
  String get dashboardRouteSubtitle;

  /// No description provided for @dashboardTrustTitle.
  ///
  /// In es, this message translates to:
  /// **'Un espacio seguro para aprender'**
  String get dashboardTrustTitle;

  /// No description provided for @dashboardTrustNoAccount.
  ///
  /// In es, this message translates to:
  /// **'Sin cuentas ni registro'**
  String get dashboardTrustNoAccount;

  /// No description provided for @dashboardTrustOffline.
  ///
  /// In es, this message translates to:
  /// **'Funciona sin conexión'**
  String get dashboardTrustOffline;

  /// No description provided for @dashboardTrustPreferences.
  ///
  /// In es, this message translates to:
  /// **'Tus preferencias se quedan en tu dispositivo'**
  String get dashboardTrustPreferences;

  /// No description provided for @dashboardTrustEducation.
  ///
  /// In es, this message translates to:
  /// **'Información educativa, no diagnósticos'**
  String get dashboardTrustEducation;

  /// No description provided for @safetyDisclaimerTitle.
  ///
  /// In es, this message translates to:
  /// **'Importante'**
  String get safetyDisclaimerTitle;

  /// No description provided for @safetyDisclaimerBody.
  ///
  /// In es, this message translates to:
  /// **'Esta aplicación es educativa y no diagnostica enfermedades. No reemplaza la valoración de un profesional de salud. Ante una señal de alarma, acude de inmediato a un servicio de salud.'**
  String get safetyDisclaimerBody;

  /// No description provided for @trafficTitle.
  ///
  /// In es, this message translates to:
  /// **'Semáforo respiratorio'**
  String get trafficTitle;

  /// No description provided for @trafficSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Reconoce el nivel de atención que corresponde a cada situación.'**
  String get trafficSubtitle;

  /// No description provided for @trafficPreviewBadge.
  ///
  /// In es, this message translates to:
  /// **'Vista educativa'**
  String get trafficPreviewBadge;

  /// No description provided for @trafficPreviewNote.
  ///
  /// In es, this message translates to:
  /// **'La evaluación detallada de señales y las referencias clínicas se incorporarán con contenido validado en una próxima etapa.'**
  String get trafficPreviewNote;

  /// No description provided for @trafficGreenTitle.
  ///
  /// In es, this message translates to:
  /// **'Verde · Prevención'**
  String get trafficGreenTitle;

  /// No description provided for @trafficGreenBody.
  ///
  /// In es, this message translates to:
  /// **'Hábitos protectores para mantener las vías respiratorias saludables y reducir riesgos.'**
  String get trafficGreenBody;

  /// No description provided for @trafficYellowTitle.
  ///
  /// In es, this message translates to:
  /// **'Amarillo · Evaluación oportuna'**
  String get trafficYellowTitle;

  /// No description provided for @trafficYellowBody.
  ///
  /// In es, this message translates to:
  /// **'Situaciones que requieren consultar con un profesional de salud sin esperar a que empeoren.'**
  String get trafficYellowBody;

  /// No description provided for @trafficRedTitle.
  ///
  /// In es, this message translates to:
  /// **'Rojo · Emergencia'**
  String get trafficRedTitle;

  /// No description provided for @trafficRedBody.
  ///
  /// In es, this message translates to:
  /// **'Señales de peligro que requieren atención médica inmediata.'**
  String get trafficRedBody;

  /// No description provided for @trafficActionTitle.
  ///
  /// In es, this message translates to:
  /// **'Cómo usar esta guía'**
  String get trafficActionTitle;

  /// No description provided for @trafficActionOneTitle.
  ///
  /// In es, this message translates to:
  /// **'Observa'**
  String get trafficActionOneTitle;

  /// No description provided for @trafficActionOneBody.
  ///
  /// In es, this message translates to:
  /// **'Presta atención a cómo respira y cómo se comporta el niño o la niña.'**
  String get trafficActionOneBody;

  /// No description provided for @trafficActionTwoTitle.
  ///
  /// In es, this message translates to:
  /// **'Compara'**
  String get trafficActionTwoTitle;

  /// No description provided for @trafficActionTwoBody.
  ///
  /// In es, this message translates to:
  /// **'Revisa si la situación se parece más a la prevención, a la evaluación o a la emergencia.'**
  String get trafficActionTwoBody;

  /// No description provided for @trafficActionThreeTitle.
  ///
  /// In es, this message translates to:
  /// **'Actúa'**
  String get trafficActionThreeTitle;

  /// No description provided for @trafficActionThreeBody.
  ///
  /// In es, this message translates to:
  /// **'Si algo te preocupa, busca orientación profesional. En una emergencia, no esperes.'**
  String get trafficActionThreeBody;

  /// No description provided for @learnTitle.
  ///
  /// In es, this message translates to:
  /// **'Escuela para padres'**
  String get learnTitle;

  /// No description provided for @learnSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Guías breves para cuidar la salud respiratoria de tu familia.'**
  String get learnSubtitle;

  /// No description provided for @learnEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Estamos preparando la biblioteca'**
  String get learnEmptyTitle;

  /// No description provided for @learnEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Organizamos contenido sobre prevención respiratoria, lactancia, higiene, ventilación del hogar y cuidado general. Cada material incluirá su fuente y fecha cuando esté disponible.'**
  String get learnEmptyBody;

  /// No description provided for @learnTopicsTitle.
  ///
  /// In es, this message translates to:
  /// **'Temas que encontrarás'**
  String get learnTopicsTitle;

  /// No description provided for @learnTopicPneumonia.
  ///
  /// In es, this message translates to:
  /// **'Neumonía infantil'**
  String get learnTopicPneumonia;

  /// No description provided for @learnTopicInfections.
  ///
  /// In es, this message translates to:
  /// **'Infecciones respiratorias'**
  String get learnTopicInfections;

  /// No description provided for @learnTopicBreastfeeding.
  ///
  /// In es, this message translates to:
  /// **'Lactancia materna'**
  String get learnTopicBreastfeeding;

  /// No description provided for @learnTopicHygiene.
  ///
  /// In es, this message translates to:
  /// **'Higiene y lavado de manos'**
  String get learnTopicHygiene;

  /// No description provided for @learnTopicVentilation.
  ///
  /// In es, this message translates to:
  /// **'Ventilación del hogar'**
  String get learnTopicVentilation;

  /// No description provided for @learnTopicVaccination.
  ///
  /// In es, this message translates to:
  /// **'Vacunación'**
  String get learnTopicVaccination;

  /// No description provided for @learnTopicDevelopment.
  ///
  /// In es, this message translates to:
  /// **'Crecimiento y desarrollo'**
  String get learnTopicDevelopment;

  /// No description provided for @learnSourceNote.
  ///
  /// In es, this message translates to:
  /// **'El contenido educativo se incorporará de forma gradual y con fuentes verificables.'**
  String get learnSourceNote;

  /// No description provided for @learnCta.
  ///
  /// In es, this message translates to:
  /// **'Explorar el semáforo'**
  String get learnCta;

  /// No description provided for @learnIllustrationSemantics.
  ///
  /// In es, this message translates to:
  /// **'Ilustración de un libro abierto con hojas y formas suaves.'**
  String get learnIllustrationSemantics;

  /// No description provided for @familyTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu familia'**
  String get familyTitle;

  /// No description provided for @familySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Un espacio privado para acompañar a cada niño o niña.'**
  String get familySubtitle;

  /// No description provided for @familyEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Perfiles en preparación'**
  String get familyEmptyTitle;

  /// No description provided for @familyEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'En la siguiente etapa podrás crear un perfil por niño o niña y reunir su historial de vacunas, crecimiento y recordatorios.'**
  String get familyEmptyBody;

  /// No description provided for @familyPrivacyTitle.
  ///
  /// In es, this message translates to:
  /// **'Todavía no se solicitan datos personales'**
  String get familyPrivacyTitle;

  /// No description provided for @familyPrivacyBody.
  ///
  /// In es, this message translates to:
  /// **'En esta etapa la aplicación solo guarda tus preferencias en el dispositivo. Los datos de menores se incorporarán con controles de privacidad en la siguiente etapa.'**
  String get familyPrivacyBody;

  /// No description provided for @familyBadge.
  ///
  /// In es, this message translates to:
  /// **'Próxima etapa'**
  String get familyBadge;

  /// No description provided for @familyIllustrationSemantics.
  ///
  /// In es, this message translates to:
  /// **'Ilustración de dos siluetas bajo un arco protector.'**
  String get familyIllustrationSemantics;

  /// No description provided for @moduleVaccinationTitle.
  ///
  /// In es, this message translates to:
  /// **'Vacunas'**
  String get moduleVaccinationTitle;

  /// No description provided for @moduleVaccinationDescription.
  ///
  /// In es, this message translates to:
  /// **'Calendario, dosis aplicadas y próximas vacunas.'**
  String get moduleVaccinationDescription;

  /// No description provided for @moduleDigitalCardTitle.
  ///
  /// In es, this message translates to:
  /// **'Tarjeta de vacunación'**
  String get moduleDigitalCardTitle;

  /// No description provided for @moduleDigitalCardDescription.
  ///
  /// In es, this message translates to:
  /// **'Un registro personal complementario de vacunas.'**
  String get moduleDigitalCardDescription;

  /// No description provided for @moduleGrowthTitle.
  ///
  /// In es, this message translates to:
  /// **'Crecimiento'**
  String get moduleGrowthTitle;

  /// No description provided for @moduleGrowthDescription.
  ///
  /// In es, this message translates to:
  /// **'Peso, talla y evolución a lo largo del tiempo.'**
  String get moduleGrowthDescription;

  /// No description provided for @moduleRiskFactorsTitle.
  ///
  /// In es, this message translates to:
  /// **'Riesgos del hogar'**
  String get moduleRiskFactorsTitle;

  /// No description provided for @moduleRiskFactorsDescription.
  ///
  /// In es, this message translates to:
  /// **'Humo, ventilación y hábitos que protegen.'**
  String get moduleRiskFactorsDescription;

  /// No description provided for @moduleRemindersTitle.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get moduleRemindersTitle;

  /// No description provided for @moduleRemindersDescription.
  ///
  /// In es, this message translates to:
  /// **'Avisos para vacunas y controles de salud.'**
  String get moduleRemindersDescription;

  /// No description provided for @moduleHealthCentersTitle.
  ///
  /// In es, this message translates to:
  /// **'Centros de salud'**
  String get moduleHealthCentersTitle;

  /// No description provided for @moduleHealthCentersDescription.
  ///
  /// In es, this message translates to:
  /// **'Opciones de atención en Tarija.'**
  String get moduleHealthCentersDescription;

  /// No description provided for @moduleParentSchoolTitle.
  ///
  /// In es, this message translates to:
  /// **'Escuela para padres'**
  String get moduleParentSchoolTitle;

  /// No description provided for @moduleParentSchoolDescription.
  ///
  /// In es, this message translates to:
  /// **'Guías breves para el cuidado respiratorio.'**
  String get moduleParentSchoolDescription;

  /// No description provided for @moduleMultimediaTitle.
  ///
  /// In es, this message translates to:
  /// **'Biblioteca multimedia'**
  String get moduleMultimediaTitle;

  /// No description provided for @moduleMultimediaDescription.
  ///
  /// In es, this message translates to:
  /// **'Videos, audios y materiales para aprender.'**
  String get moduleMultimediaDescription;

  /// No description provided for @moduleOfficialSearchTitle.
  ///
  /// In es, this message translates to:
  /// **'Búsqueda oficial'**
  String get moduleOfficialSearchTitle;

  /// No description provided for @moduleOfficialSearchDescription.
  ///
  /// In es, this message translates to:
  /// **'Recursos educativos de fuentes oficiales.'**
  String get moduleOfficialSearchDescription;

  /// No description provided for @modulePassportTitle.
  ///
  /// In es, this message translates to:
  /// **'Pasaporte preventivo'**
  String get modulePassportTitle;

  /// No description provided for @modulePassportDescription.
  ///
  /// In es, this message translates to:
  /// **'Un resumen profesional del cuidado de tu hijo o hija.'**
  String get modulePassportDescription;

  /// No description provided for @modulePreviewBadge.
  ///
  /// In es, this message translates to:
  /// **'En preparación'**
  String get modulePreviewBadge;

  /// No description provided for @modulePreviewBody.
  ///
  /// In es, this message translates to:
  /// **'Estamos preparando esta sección con el cuidado que tu familia merece. Se habilitará en una próxima actualización.'**
  String get modulePreviewBody;

  /// No description provided for @modulePreviewIncludes.
  ///
  /// In es, this message translates to:
  /// **'Qué encontrarás aquí'**
  String get modulePreviewIncludes;

  /// No description provided for @modulePreviewSafety.
  ///
  /// In es, this message translates to:
  /// **'Mientras tanto, puedes consultar la guía educativa del semáforo respiratorio.'**
  String get modulePreviewSafety;

  /// No description provided for @modulePreviewCta.
  ///
  /// In es, this message translates to:
  /// **'Ver el semáforo'**
  String get modulePreviewCta;

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsTitle;

  /// No description provided for @settingsAppearanceTitle.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get settingsAppearanceTitle;

  /// No description provided for @settingsAppearanceSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Elige cómo se ve la aplicación.'**
  String get settingsAppearanceSubtitle;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeSystemDescription.
  ///
  /// In es, this message translates to:
  /// **'Sigue el tema del dispositivo.'**
  String get settingsThemeSystemDescription;

  /// No description provided for @settingsThemeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeLightDescription.
  ///
  /// In es, this message translates to:
  /// **'Fondos cálidos y luminosos.'**
  String get settingsThemeLightDescription;

  /// No description provided for @settingsThemeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeDarkDescription.
  ///
  /// In es, this message translates to:
  /// **'Descanso visual en ambientes con poca luz.'**
  String get settingsThemeDarkDescription;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get settingsLanguageTitle;

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In es, this message translates to:
  /// **'La interfaz está disponible en español.'**
  String get settingsLanguageSubtitle;

  /// No description provided for @settingsSpanish.
  ///
  /// In es, this message translates to:
  /// **'Español (Bolivia)'**
  String get settingsSpanish;

  /// No description provided for @settingsSpanishDescription.
  ///
  /// In es, this message translates to:
  /// **'Idioma activo.'**
  String get settingsSpanishDescription;

  /// No description provided for @settingsQuechua.
  ///
  /// In es, this message translates to:
  /// **'Quechua'**
  String get settingsQuechua;

  /// No description provided for @settingsQuechuaPending.
  ///
  /// In es, this message translates to:
  /// **'En validación'**
  String get settingsQuechuaPending;

  /// No description provided for @settingsQuechuaDescription.
  ///
  /// In es, this message translates to:
  /// **'Se habilitará después de la validación lingüística y médica.'**
  String get settingsQuechuaDescription;

  /// No description provided for @settingsPrivacyTitle.
  ///
  /// In es, this message translates to:
  /// **'Privacidad en esta etapa'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsPrivacyBody.
  ///
  /// In es, this message translates to:
  /// **'No se solicitan datos de niños o niñas. Solo guardamos en tu dispositivo el avance del onboarding, el tema y el idioma. No se envía información a servidores.'**
  String get settingsPrivacyBody;

  /// No description provided for @settingsScopeTitle.
  ///
  /// In es, this message translates to:
  /// **'Alcance de la aplicación'**
  String get settingsScopeTitle;

  /// No description provided for @settingsScopeBody.
  ///
  /// In es, this message translates to:
  /// **'Semáforo Respiratorio ofrece información educativa. No diagnostica ni descarta enfermedades y no reemplaza la atención de un profesional de salud.'**
  String get settingsScopeBody;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get settingsAboutTitle;

  /// No description provided for @settingsAboutBody.
  ///
  /// In es, this message translates to:
  /// **'Una aplicación educativa para familias con niños y niñas de 0 a 59 meses. Crecer protegido.'**
  String get settingsAboutBody;

  /// No description provided for @settingsVersionLabel.
  ///
  /// In es, this message translates to:
  /// **'Versión'**
  String get settingsVersionLabel;

  /// No description provided for @settingsNoAccount.
  ///
  /// In es, this message translates to:
  /// **'No se requiere cuenta.'**
  String get settingsNoAccount;

  /// No description provided for @errorTitle.
  ///
  /// In es, this message translates to:
  /// **'No encontramos esta pantalla'**
  String get errorTitle;

  /// No description provided for @errorBody.
  ///
  /// In es, this message translates to:
  /// **'Puedes volver al inicio y continuar.'**
  String get errorBody;

  /// No description provided for @semanticsBrandMark.
  ///
  /// In es, this message translates to:
  /// **'Semáforo Respiratorio'**
  String get semanticsBrandMark;

  /// No description provided for @semanticsBack.
  ///
  /// In es, this message translates to:
  /// **'Volver'**
  String get semanticsBack;

  /// No description provided for @semanticsOpenModule.
  ///
  /// In es, this message translates to:
  /// **'Abrir {module}'**
  String semanticsOpenModule(String module);

  /// No description provided for @semanticsStepProgress.
  ///
  /// In es, this message translates to:
  /// **'Paso {current} de {total}'**
  String semanticsStepProgress(int current, int total);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
