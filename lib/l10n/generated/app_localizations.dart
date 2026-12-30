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

  /// No description provided for @actionAccept.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get actionAccept;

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
  /// **'Puedes usar la aplicación sin crear una cuenta. Los perfiles que crees se guardan solo en este dispositivo y no se envían a servidores.'**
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
  /// **'Crea el perfil del cuidador y agrega a los niños y niñas de tu familia. Todo se guarda en este dispositivo.'**
  String get dashboardChildCardBody;

  /// No description provided for @dashboardChildCardBadge.
  ///
  /// In es, this message translates to:
  /// **'Perfiles locales'**
  String get dashboardChildCardBadge;

  /// No description provided for @dashboardFamilyCta.
  ///
  /// In es, this message translates to:
  /// **'Configurar familia'**
  String get dashboardFamilyCta;

  /// No description provided for @dashboardFamilyActiveBadge.
  ///
  /// In es, this message translates to:
  /// **'Perfil activo'**
  String get dashboardFamilyActiveBadge;

  /// No description provided for @dashboardFamilyAddChild.
  ///
  /// In es, this message translates to:
  /// **'Agregar niño o niña'**
  String get dashboardFamilyAddChild;

  /// No description provided for @dashboardFamilyError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar los perfiles. Intenta de nuevo.'**
  String get dashboardFamilyError;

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
  /// **'Tus datos se quedan en tu dispositivo'**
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
  /// **'Administra los perfiles de tu familia en este dispositivo.'**
  String get familySubtitle;

  /// No description provided for @familyLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando tu familia...'**
  String get familyLoading;

  /// No description provided for @familyChildrenSectionTitle.
  ///
  /// In es, this message translates to:
  /// **'Niños y niñas'**
  String get familyChildrenSectionTitle;

  /// No description provided for @familyChildrenSectionSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Selecciona un perfil para verlo o edítalo cuando lo necesites.'**
  String get familyChildrenSectionSubtitle;

  /// No description provided for @familyAddChild.
  ///
  /// In es, this message translates to:
  /// **'Agregar'**
  String get familyAddChild;

  /// No description provided for @familyNoGuardianTitle.
  ///
  /// In es, this message translates to:
  /// **'Comienza con tu perfil'**
  String get familyNoGuardianTitle;

  /// No description provided for @familyNoGuardianBody.
  ///
  /// In es, this message translates to:
  /// **'Crea un perfil local para organizar la información de tu familia. No necesitas una cuenta ni conexión a internet.'**
  String get familyNoGuardianBody;

  /// No description provided for @familyNoGuardianCta.
  ///
  /// In es, this message translates to:
  /// **'Crear perfil del cuidador'**
  String get familyNoGuardianCta;

  /// No description provided for @familyGuardianRole.
  ///
  /// In es, this message translates to:
  /// **'Cuidador principal'**
  String get familyGuardianRole;

  /// No description provided for @familyGuardianLocal.
  ///
  /// In es, this message translates to:
  /// **'Perfil local'**
  String get familyGuardianLocal;

  /// No description provided for @familyEditGuardian.
  ///
  /// In es, this message translates to:
  /// **'Editar perfil del cuidador'**
  String get familyEditGuardian;

  /// No description provided for @familyChildrenEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay perfiles'**
  String get familyChildrenEmptyTitle;

  /// No description provided for @familyChildrenEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Agrega a un niño o niña para comenzar a organizar su información.'**
  String get familyChildrenEmptyBody;

  /// No description provided for @familyAddFirstChild.
  ///
  /// In es, this message translates to:
  /// **'Agregar el primer perfil'**
  String get familyAddFirstChild;

  /// No description provided for @familyActiveChild.
  ///
  /// In es, this message translates to:
  /// **'Perfil activo'**
  String get familyActiveChild;

  /// No description provided for @familySelectChild.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar'**
  String get familySelectChild;

  /// No description provided for @familyChildSelected.
  ///
  /// In es, this message translates to:
  /// **'Ahora ves el perfil de {name}.'**
  String familyChildSelected(String name);

  /// No description provided for @familyEditProfile.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get familyEditProfile;

  /// No description provided for @familyDeleteProfile.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get familyDeleteProfile;

  /// No description provided for @familyDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar perfil'**
  String get familyDeleteTitle;

  /// No description provided for @familyDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se eliminará el perfil de {name} y su foto de este dispositivo. Esta acción no se puede deshacer.'**
  String familyDeleteBody(String name);

  /// No description provided for @familyDeleteConfirm.
  ///
  /// In es, this message translates to:
  /// **'Eliminar perfil'**
  String get familyDeleteConfirm;

  /// No description provided for @familyDeleteSuccess.
  ///
  /// In es, this message translates to:
  /// **'El perfil se eliminó.'**
  String get familyDeleteSuccess;

  /// No description provided for @familyDeletePendingCleanup.
  ///
  /// In es, this message translates to:
  /// **'El perfil se eliminó, pero algunas fotos del carné de vacunas no se pudieron quitar. Puedes reintentar la limpieza desde Familia.'**
  String get familyDeletePendingCleanup;

  /// No description provided for @familyPendingCleanupTitle.
  ///
  /// In es, this message translates to:
  /// **'Limpieza de fotos pendiente'**
  String get familyPendingCleanupTitle;

  /// No description provided for @familyPendingCleanupBody.
  ///
  /// In es, this message translates to:
  /// **'El perfil se eliminó correctamente, pero algunas fotos locales del carné de vacunas aún no se pudieron quitar del dispositivo.'**
  String get familyPendingCleanupBody;

  /// No description provided for @familyPendingCleanupRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar limpieza'**
  String get familyPendingCleanupRetry;

  /// No description provided for @familyPendingCleanupSuccess.
  ///
  /// In es, this message translates to:
  /// **'Las fotos pendientes del carné de vacunas se eliminaron.'**
  String get familyPendingCleanupSuccess;

  /// No description provided for @familyPendingCleanupRetryError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos eliminar las fotos pendientes del carné de vacunas. Inténtalo de nuevo.'**
  String get familyPendingCleanupRetryError;

  /// No description provided for @familySaveSuccess.
  ///
  /// In es, this message translates to:
  /// **'Los cambios se guardaron.'**
  String get familySaveSuccess;

  /// No description provided for @familyCreateSuccess.
  ///
  /// In es, this message translates to:
  /// **'El perfil se creó.'**
  String get familyCreateSuccess;

  /// No description provided for @familyErrorTitle.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar tu familia'**
  String get familyErrorTitle;

  /// No description provided for @familyErrorBody.
  ///
  /// In es, this message translates to:
  /// **'Intenta de nuevo. Los datos guardados en este dispositivo no se modificaron.'**
  String get familyErrorBody;

  /// No description provided for @familyPrivacyTitle.
  ///
  /// In es, this message translates to:
  /// **'Solo en este dispositivo'**
  String get familyPrivacyTitle;

  /// No description provided for @familyPrivacyBody.
  ///
  /// In es, this message translates to:
  /// **'Los perfiles del cuidador y de los niños o niñas se guardan localmente y no se envían a servidores.'**
  String get familyPrivacyBody;

  /// No description provided for @familyBadge.
  ///
  /// In es, this message translates to:
  /// **'Solo en este dispositivo'**
  String get familyBadge;

  /// No description provided for @familyNoAccount.
  ///
  /// In es, this message translates to:
  /// **'Sin cuentas ni registro'**
  String get familyNoAccount;

  /// No description provided for @familyIllustrationSemantics.
  ///
  /// In es, this message translates to:
  /// **'Ilustración de dos siluetas bajo un arco protector.'**
  String get familyIllustrationSemantics;

  /// No description provided for @familyAvatarSemantics.
  ///
  /// In es, this message translates to:
  /// **'Foto de {name}'**
  String familyAvatarSemantics(String name);

  /// No description provided for @familyUninstallNote.
  ///
  /// In es, this message translates to:
  /// **'Si desinstalas la aplicación, es posible que estos perfiles se pierdan.'**
  String get familyUninstallNote;

  /// No description provided for @ageDays.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =0{Recién nacido} =1{1 día} other{{count} días}}'**
  String ageDays(int count);

  /// No description provided for @ageMonths.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 mes} other{{count} meses}}'**
  String ageMonths(int count);

  /// No description provided for @ageYears.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, =1{1 año} other{{count} años}}'**
  String ageYears(int count);

  /// No description provided for @ageYearsMonths.
  ///
  /// In es, this message translates to:
  /// **'{years, plural, =1{1 año} other{{years} años}} y {months, plural, =1{1 mes} other{{months} meses}}'**
  String ageYearsMonths(int years, int months);

  /// No description provided for @guardianFormCreateTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu perfil'**
  String get guardianFormCreateTitle;

  /// No description provided for @guardianFormEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar perfil'**
  String get guardianFormEditTitle;

  /// No description provided for @guardianFormSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Este perfil te identifica como cuidador principal en este dispositivo.'**
  String get guardianFormSubtitle;

  /// No description provided for @guardianFormIntroTitle.
  ///
  /// In es, this message translates to:
  /// **'Un perfil local'**
  String get guardianFormIntroTitle;

  /// No description provided for @guardianFormIntroBody.
  ///
  /// In es, this message translates to:
  /// **'No pedimos correo, teléfono, documentos ni una cuenta.'**
  String get guardianFormIntroBody;

  /// No description provided for @guardianFormFirstName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get guardianFormFirstName;

  /// No description provided for @guardianFormLastName.
  ///
  /// In es, this message translates to:
  /// **'Apellido'**
  String get guardianFormLastName;

  /// No description provided for @guardianFormFirstNameHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. María'**
  String get guardianFormFirstNameHint;

  /// No description provided for @guardianFormLastNameHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Quispe'**
  String get guardianFormLastNameHint;

  /// No description provided for @guardianFormSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar perfil'**
  String get guardianFormSave;

  /// No description provided for @guardianFormSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando...'**
  String get guardianFormSaving;

  /// No description provided for @guardianFormError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar el perfil. Inténtalo de nuevo.'**
  String get guardianFormError;

  /// No description provided for @guardianValidationFirstNameRequired.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el nombre.'**
  String get guardianValidationFirstNameRequired;

  /// No description provided for @guardianValidationLastNameRequired.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el apellido.'**
  String get guardianValidationLastNameRequired;

  /// No description provided for @guardianValidationNameTooShort.
  ///
  /// In es, this message translates to:
  /// **'Debe tener al menos 2 caracteres.'**
  String get guardianValidationNameTooShort;

  /// No description provided for @guardianValidationNameTooLong.
  ///
  /// In es, this message translates to:
  /// **'Usa 60 caracteres o menos.'**
  String get guardianValidationNameTooLong;

  /// No description provided for @guardianValidationNameInvalid.
  ///
  /// In es, this message translates to:
  /// **'Usa solo letras, espacios, guiones o apóstrofos.'**
  String get guardianValidationNameInvalid;

  /// No description provided for @childFormCreateTitle.
  ///
  /// In es, this message translates to:
  /// **'Nuevo perfil'**
  String get childFormCreateTitle;

  /// No description provided for @childFormEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar perfil'**
  String get childFormEditTitle;

  /// No description provided for @childFormSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Completa la información básica. Solo los campos obligatorios son necesarios.'**
  String get childFormSubtitle;

  /// No description provided for @childFormSectionIdentity.
  ///
  /// In es, this message translates to:
  /// **'Datos del niño o niña'**
  String get childFormSectionIdentity;

  /// No description provided for @childFormSectionPhoto.
  ///
  /// In es, this message translates to:
  /// **'Foto'**
  String get childFormSectionPhoto;

  /// No description provided for @childFormSectionBirth.
  ///
  /// In es, this message translates to:
  /// **'Datos de nacimiento'**
  String get childFormSectionBirth;

  /// No description provided for @childFormSectionNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get childFormSectionNotes;

  /// No description provided for @childFormOptional.
  ///
  /// In es, this message translates to:
  /// **'Opcional'**
  String get childFormOptional;

  /// No description provided for @childFormFirstName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get childFormFirstName;

  /// No description provided for @childFormLastName.
  ///
  /// In es, this message translates to:
  /// **'Apellido'**
  String get childFormLastName;

  /// No description provided for @childFormDob.
  ///
  /// In es, this message translates to:
  /// **'Fecha de nacimiento'**
  String get childFormDob;

  /// No description provided for @childFormDobHint.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una fecha'**
  String get childFormDobHint;

  /// No description provided for @childFormSex.
  ///
  /// In es, this message translates to:
  /// **'Sexo'**
  String get childFormSex;

  /// No description provided for @childFormSexFemale.
  ///
  /// In es, this message translates to:
  /// **'Femenino'**
  String get childFormSexFemale;

  /// No description provided for @childFormSexMale.
  ///
  /// In es, this message translates to:
  /// **'Masculino'**
  String get childFormSexMale;

  /// No description provided for @childFormSexUnspecified.
  ///
  /// In es, this message translates to:
  /// **'No especificado'**
  String get childFormSexUnspecified;

  /// No description provided for @childFormWeight.
  ///
  /// In es, this message translates to:
  /// **'Peso al nacer (kg)'**
  String get childFormWeight;

  /// No description provided for @childFormWeightHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. 3,25'**
  String get childFormWeightHint;

  /// No description provided for @childFormHeight.
  ///
  /// In es, this message translates to:
  /// **'Talla al nacer (cm)'**
  String get childFormHeight;

  /// No description provided for @childFormHeightHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. 49'**
  String get childFormHeightHint;

  /// No description provided for @childFormNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get childFormNotes;

  /// No description provided for @childFormNotesHint.
  ///
  /// In es, this message translates to:
  /// **'Alergias, indicaciones o algo que quieras recordar.'**
  String get childFormNotesHint;

  /// No description provided for @childFormNotesHelper.
  ///
  /// In es, this message translates to:
  /// **'Máximo 500 caracteres.'**
  String get childFormNotesHelper;

  /// No description provided for @childFormPhotoAdd.
  ///
  /// In es, this message translates to:
  /// **'Agregar foto'**
  String get childFormPhotoAdd;

  /// No description provided for @childFormPhotoChange.
  ///
  /// In es, this message translates to:
  /// **'Cambiar foto'**
  String get childFormPhotoChange;

  /// No description provided for @childFormPhotoRemove.
  ///
  /// In es, this message translates to:
  /// **'Quitar foto'**
  String get childFormPhotoRemove;

  /// No description provided for @childFormPhotoHelper.
  ///
  /// In es, this message translates to:
  /// **'La foto se guarda solo en este dispositivo.'**
  String get childFormPhotoHelper;

  /// No description provided for @childFormPhotoError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos seleccionar la foto. Inténtalo de nuevo.'**
  String get childFormPhotoError;

  /// No description provided for @childFormPhotoMissing.
  ///
  /// In es, this message translates to:
  /// **'La foto no está disponible.'**
  String get childFormPhotoMissing;

  /// No description provided for @childFormSaveCreate.
  ///
  /// In es, this message translates to:
  /// **'Crear perfil'**
  String get childFormSaveCreate;

  /// No description provided for @childFormSaveEdit.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get childFormSaveEdit;

  /// No description provided for @childFormSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando...'**
  String get childFormSaving;

  /// No description provided for @childFormError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar el perfil. Inténtalo de nuevo.'**
  String get childFormError;

  /// No description provided for @childFormLocalNote.
  ///
  /// In es, this message translates to:
  /// **'La información se guarda solo en este dispositivo.'**
  String get childFormLocalNote;

  /// No description provided for @childValidationFirstNameRequired.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el nombre.'**
  String get childValidationFirstNameRequired;

  /// No description provided for @childValidationLastNameRequired.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el apellido.'**
  String get childValidationLastNameRequired;

  /// No description provided for @childValidationNameTooShort.
  ///
  /// In es, this message translates to:
  /// **'Debe tener al menos 2 caracteres.'**
  String get childValidationNameTooShort;

  /// No description provided for @childValidationNameTooLong.
  ///
  /// In es, this message translates to:
  /// **'Usa 60 caracteres o menos.'**
  String get childValidationNameTooLong;

  /// No description provided for @childValidationNameInvalid.
  ///
  /// In es, this message translates to:
  /// **'Usa solo letras, espacios, guiones o apóstrofos.'**
  String get childValidationNameInvalid;

  /// No description provided for @childValidationDobRequired.
  ///
  /// In es, this message translates to:
  /// **'Selecciona la fecha de nacimiento.'**
  String get childValidationDobRequired;

  /// No description provided for @childValidationDobFuture.
  ///
  /// In es, this message translates to:
  /// **'La fecha no puede ser futura.'**
  String get childValidationDobFuture;

  /// No description provided for @childValidationDobOutOfRange.
  ///
  /// In es, this message translates to:
  /// **'Ingresa una fecha válida.'**
  String get childValidationDobOutOfRange;

  /// No description provided for @childValidationSexRequired.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una opción.'**
  String get childValidationSexRequired;

  /// No description provided for @childValidationWeightInvalid.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un peso válido en kilogramos.'**
  String get childValidationWeightInvalid;

  /// No description provided for @childValidationHeightInvalid.
  ///
  /// In es, this message translates to:
  /// **'Ingresa una talla válida en centímetros.'**
  String get childValidationHeightInvalid;

  /// No description provided for @childValidationNotesTooLong.
  ///
  /// In es, this message translates to:
  /// **'Usa 500 caracteres o menos.'**
  String get childValidationNotesTooLong;

  /// No description provided for @childDetailTitle.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get childDetailTitle;

  /// No description provided for @childDetailActive.
  ///
  /// In es, this message translates to:
  /// **'Perfil activo'**
  String get childDetailActive;

  /// No description provided for @childDetailSelect.
  ///
  /// In es, this message translates to:
  /// **'Usar este perfil'**
  String get childDetailSelect;

  /// No description provided for @childDetailAge.
  ///
  /// In es, this message translates to:
  /// **'Edad'**
  String get childDetailAge;

  /// No description provided for @childDetailBirthTitle.
  ///
  /// In es, this message translates to:
  /// **'Datos de nacimiento'**
  String get childDetailBirthTitle;

  /// No description provided for @childDetailDob.
  ///
  /// In es, this message translates to:
  /// **'Fecha de nacimiento'**
  String get childDetailDob;

  /// No description provided for @childDetailSex.
  ///
  /// In es, this message translates to:
  /// **'Sexo'**
  String get childDetailSex;

  /// No description provided for @childDetailWeight.
  ///
  /// In es, this message translates to:
  /// **'Peso al nacer'**
  String get childDetailWeight;

  /// No description provided for @childDetailHeight.
  ///
  /// In es, this message translates to:
  /// **'Talla al nacer'**
  String get childDetailHeight;

  /// No description provided for @childDetailWeightValue.
  ///
  /// In es, this message translates to:
  /// **'{value} kg'**
  String childDetailWeightValue(String value);

  /// No description provided for @childDetailHeightValue.
  ///
  /// In es, this message translates to:
  /// **'{value} cm'**
  String childDetailHeightValue(String value);

  /// No description provided for @childDetailNotesTitle.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get childDetailNotesTitle;

  /// No description provided for @childDetailNoNotes.
  ///
  /// In es, this message translates to:
  /// **'Sin notas.'**
  String get childDetailNoNotes;

  /// No description provided for @childDetailNoMeasurements.
  ///
  /// In es, this message translates to:
  /// **'Sin peso ni talla registrados.'**
  String get childDetailNoMeasurements;

  /// No description provided for @childDetailPrivacy.
  ///
  /// In es, this message translates to:
  /// **'Este perfil se guarda solo en este dispositivo.'**
  String get childDetailPrivacy;

  /// No description provided for @childDetailEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar perfil'**
  String get childDetailEdit;

  /// No description provided for @childDetailDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar perfil'**
  String get childDetailDelete;

  /// No description provided for @childDetailNotFoundTitle.
  ///
  /// In es, this message translates to:
  /// **'Perfil no encontrado'**
  String get childDetailNotFoundTitle;

  /// No description provided for @childDetailNotFoundBody.
  ///
  /// In es, this message translates to:
  /// **'El perfil pudo haberse eliminado. Vuelve a la lista de tu familia.'**
  String get childDetailNotFoundBody;

  /// No description provided for @childDetailBackToFamily.
  ///
  /// In es, this message translates to:
  /// **'Volver a mi familia'**
  String get childDetailBackToFamily;

  /// No description provided for @moduleVaccinationTitle.
  ///
  /// In es, this message translates to:
  /// **'Vacunas'**
  String get moduleVaccinationTitle;

  /// No description provided for @moduleVaccinationDescription.
  ///
  /// In es, this message translates to:
  /// **'Calendario, dosis registradas y estados por revisar.'**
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
  /// **'Privacidad'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsPrivacyBody.
  ///
  /// In es, this message translates to:
  /// **'Los perfiles del cuidador y de los niños o niñas se guardan solo en este dispositivo. No se envían a servidores. Si desinstalas la aplicación, es posible que se pierdan.'**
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

  /// No description provided for @vaccinationTitle.
  ///
  /// In es, this message translates to:
  /// **'Vacunas'**
  String get vaccinationTitle;

  /// No description provided for @vaccinationLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando vacunas...'**
  String get vaccinationLoading;

  /// No description provided for @vaccinationErrorTitle.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar las vacunas'**
  String get vaccinationErrorTitle;

  /// No description provided for @vaccinationErrorBody.
  ///
  /// In es, this message translates to:
  /// **'Intenta de nuevo. Los datos guardados en este dispositivo no se modificaron.'**
  String get vaccinationErrorBody;

  /// No description provided for @vaccinationCardError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar el resumen de vacunas.'**
  String get vaccinationCardError;

  /// No description provided for @vaccinationVersionBadge.
  ///
  /// In es, this message translates to:
  /// **'PAI Bolivia 2022 · Tabla N.º 3'**
  String get vaccinationVersionBadge;

  /// No description provided for @vaccinationNoChildTitle.
  ///
  /// In es, this message translates to:
  /// **'Primero elige un perfil'**
  String get vaccinationNoChildTitle;

  /// No description provided for @vaccinationNoChildBody.
  ///
  /// In es, this message translates to:
  /// **'Agrega o selecciona un niño o niña en Familia para ver su calendario de vacunas.'**
  String get vaccinationNoChildBody;

  /// No description provided for @vaccinationGoFamily.
  ///
  /// In es, this message translates to:
  /// **'Ir a Familia'**
  String get vaccinationGoFamily;

  /// No description provided for @vaccinationChildDetailTitle.
  ///
  /// In es, this message translates to:
  /// **'Vacunas'**
  String get vaccinationChildDetailTitle;

  /// No description provided for @vaccinationChildDetailAction.
  ///
  /// In es, this message translates to:
  /// **'Ver vacunas'**
  String get vaccinationChildDetailAction;

  /// No description provided for @vaccinationChildDetailSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Resumen organizativo del calendario infantil 0–59 meses.'**
  String get vaccinationChildDetailSubtitle;

  /// No description provided for @vaccinationCardPhotosTitle.
  ///
  /// In es, this message translates to:
  /// **'Fotografías del carné'**
  String get vaccinationCardPhotosTitle;

  /// No description provided for @vaccinationCardPhotosAction.
  ///
  /// In es, this message translates to:
  /// **'Fotos del carné'**
  String get vaccinationCardPhotosAction;

  /// No description provided for @vaccinationCardPhotosIntroTitle.
  ///
  /// In es, this message translates to:
  /// **'Documentación local'**
  String get vaccinationCardPhotosIntroTitle;

  /// No description provided for @vaccinationCardPhotosIntroBody.
  ///
  /// In es, this message translates to:
  /// **'Estas fotografías documentan el carné de vacunas. No constituyen una verificación oficial de los registros.'**
  String get vaccinationCardPhotosIntroBody;

  /// No description provided for @vaccinationCardPhotosPrivacy.
  ///
  /// In es, this message translates to:
  /// **'Las fotografías se guardan solo en este dispositivo y no se envían a servidores.'**
  String get vaccinationCardPhotosPrivacy;

  /// No description provided for @vaccinationCardPhotosCount.
  ///
  /// In es, this message translates to:
  /// **'{count} de {max} fotografías'**
  String vaccinationCardPhotosCount(int count, int max);

  /// No description provided for @vaccinationCardPhotosRemaining.
  ///
  /// In es, this message translates to:
  /// **'Puedes agregar {remaining} más.'**
  String vaccinationCardPhotosRemaining(int remaining);

  /// No description provided for @vaccinationCardPhotosLimitBadge.
  ///
  /// In es, this message translates to:
  /// **'Límite alcanzado'**
  String get vaccinationCardPhotosLimitBadge;

  /// No description provided for @vaccinationCardPhotosCapacityReached.
  ///
  /// In es, this message translates to:
  /// **'Alcanzaste el límite de 12 fotografías para este niño o niña. Elimina una foto para agregar otra.'**
  String get vaccinationCardPhotosCapacityReached;

  /// No description provided for @vaccinationCardPhotosTakePhoto.
  ///
  /// In es, this message translates to:
  /// **'Tomar fotografía'**
  String get vaccinationCardPhotosTakePhoto;

  /// No description provided for @vaccinationCardPhotosPickGallery.
  ///
  /// In es, this message translates to:
  /// **'Elegir de galería'**
  String get vaccinationCardPhotosPickGallery;

  /// No description provided for @vaccinationCardPhotosEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay fotografías'**
  String get vaccinationCardPhotosEmptyTitle;

  /// No description provided for @vaccinationCardPhotosEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Agrega una foto del carné de vacunas para conservarla en este dispositivo.'**
  String get vaccinationCardPhotosEmptyBody;

  /// No description provided for @vaccinationCardPhotosLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando fotografías...'**
  String get vaccinationCardPhotosLoading;

  /// No description provided for @vaccinationCardPhotosErrorTitle.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar las fotografías'**
  String get vaccinationCardPhotosErrorTitle;

  /// No description provided for @vaccinationCardPhotosErrorBody.
  ///
  /// In es, this message translates to:
  /// **'Intenta de nuevo. Las fotografías guardadas no se modificaron.'**
  String get vaccinationCardPhotosErrorBody;

  /// No description provided for @vaccinationCardPhotosGalleryTitle.
  ///
  /// In es, this message translates to:
  /// **'Fotografías guardadas'**
  String get vaccinationCardPhotosGalleryTitle;

  /// No description provided for @vaccinationCardPhotosDocumentBadge.
  ///
  /// In es, this message translates to:
  /// **'Carné'**
  String get vaccinationCardPhotosDocumentBadge;

  /// No description provided for @vaccinationCardPhotosOrdinal.
  ///
  /// In es, this message translates to:
  /// **'Foto {number}'**
  String vaccinationCardPhotosOrdinal(int number);

  /// No description provided for @vaccinationCardPhotosThumbnailSemantics.
  ///
  /// In es, this message translates to:
  /// **'Fotografía {number} del carné, {date}'**
  String vaccinationCardPhotosThumbnailSemantics(int number, String date);

  /// No description provided for @vaccinationCardPhotosMissingFileSemantics.
  ///
  /// In es, this message translates to:
  /// **'Fotografía {number} del carné no disponible, {date}'**
  String vaccinationCardPhotosMissingFileSemantics(int number, String date);

  /// No description provided for @vaccinationCardPhotosMissingFile.
  ///
  /// In es, this message translates to:
  /// **'No se pudo mostrar'**
  String get vaccinationCardPhotosMissingFile;

  /// No description provided for @vaccinationCardPhotosAddSuccessOne.
  ///
  /// In es, this message translates to:
  /// **'Fotografía agregada.'**
  String get vaccinationCardPhotosAddSuccessOne;

  /// No description provided for @vaccinationCardPhotosAddSuccessMany.
  ///
  /// In es, this message translates to:
  /// **'{count} fotografías agregadas.'**
  String vaccinationCardPhotosAddSuccessMany(int count);

  /// No description provided for @vaccinationCardPhotosPartial.
  ///
  /// In es, this message translates to:
  /// **'Se agregaron {added} de {total} fotografías.'**
  String vaccinationCardPhotosPartial(int added, int total);

  /// No description provided for @vaccinationCardPhotosPartialOne.
  ///
  /// In es, this message translates to:
  /// **'Se agregó 1 de {total} fotografías.'**
  String vaccinationCardPhotosPartialOne(int total);

  /// No description provided for @vaccinationCardPhotosPartialTitle.
  ///
  /// In es, this message translates to:
  /// **'Algunas fotos no se agregaron'**
  String get vaccinationCardPhotosPartialTitle;

  /// No description provided for @vaccinationCardPhotosPartialNotice.
  ///
  /// In es, this message translates to:
  /// **'Las fotos que sí se agregaron ya están disponibles. Revisa las imágenes que no se pudieron procesar e intenta de nuevo.'**
  String get vaccinationCardPhotosPartialNotice;

  /// No description provided for @vaccinationCardPhotosPartialPendingNotice.
  ///
  /// In es, this message translates to:
  /// **'Las fotos que sí se agregaron ya están disponibles. Algunos archivos de la importación quedaron pendientes de limpieza.'**
  String get vaccinationCardPhotosPartialPendingNotice;

  /// No description provided for @vaccinationCardPhotosPendingCleanupTitle.
  ///
  /// In es, this message translates to:
  /// **'Limpieza pendiente'**
  String get vaccinationCardPhotosPendingCleanupTitle;

  /// No description provided for @vaccinationCardPhotosPendingCleanupNotice.
  ///
  /// In es, this message translates to:
  /// **'Algunos archivos de la importación quedaron pendientes de limpieza.'**
  String get vaccinationCardPhotosPendingCleanupNotice;

  /// No description provided for @vaccinationCardPhotosAddErrorTitle.
  ///
  /// In es, this message translates to:
  /// **'No pudimos agregar la fotografía'**
  String get vaccinationCardPhotosAddErrorTitle;

  /// No description provided for @vaccinationCardPhotosAddErrorTitleMany.
  ///
  /// In es, this message translates to:
  /// **'No pudimos agregar las fotografías'**
  String get vaccinationCardPhotosAddErrorTitleMany;

  /// No description provided for @vaccinationCardPhotosValidationError.
  ///
  /// In es, this message translates to:
  /// **'Algunas imágenes no son válidas. Usa fotografías en un formato compatible.'**
  String get vaccinationCardPhotosValidationError;

  /// No description provided for @vaccinationCardPhotosStorageError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar la fotografía en este dispositivo. Intenta de nuevo.'**
  String get vaccinationCardPhotosStorageError;

  /// No description provided for @vaccinationCardPhotosStorageErrorMany.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar las fotografías en este dispositivo. Intenta de nuevo.'**
  String get vaccinationCardPhotosStorageErrorMany;

  /// No description provided for @vaccinationCardPhotosDatabaseError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos registrar la fotografía. Intenta de nuevo.'**
  String get vaccinationCardPhotosDatabaseError;

  /// No description provided for @vaccinationCardPhotosDatabaseErrorMany.
  ///
  /// In es, this message translates to:
  /// **'No pudimos registrar las fotografías. Intenta de nuevo.'**
  String get vaccinationCardPhotosDatabaseErrorMany;

  /// No description provided for @vaccinationCardPhotosPickerError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos abrir la cámara o la galería. Intenta de nuevo.'**
  String get vaccinationCardPhotosPickerError;

  /// No description provided for @vaccinationCardLostDataRecoveredOne.
  ///
  /// In es, this message translates to:
  /// **'Recuperamos una fotografía pendiente de la cámara o la galería. Ya está disponible en el perfil correspondiente.'**
  String get vaccinationCardLostDataRecoveredOne;

  /// No description provided for @vaccinationCardLostDataRecoveredMany.
  ///
  /// In es, this message translates to:
  /// **'Recuperamos {count} fotografías pendientes de la cámara o la galería. Ya están disponibles en el perfil correspondiente.'**
  String vaccinationCardLostDataRecoveredMany(int count);

  /// No description provided for @vaccinationCardLostDataPartial.
  ///
  /// In es, this message translates to:
  /// **'Recuperamos {recovered} de {total} fotografías pendientes. Las que no se pudieron recuperar no se agregaron.'**
  String vaccinationCardLostDataPartial(int recovered, int total);

  /// No description provided for @vaccinationCardLostDataCapacityReached.
  ///
  /// In es, this message translates to:
  /// **'No pudimos recuperar las fotografías pendientes porque el perfil alcanzó el límite de 12 fotografías.'**
  String get vaccinationCardLostDataCapacityReached;

  /// No description provided for @vaccinationCardLostDataInvalid.
  ///
  /// In es, this message translates to:
  /// **'No pudimos recuperar la fotografía pendiente porque el archivo no es válido o no es compatible.'**
  String get vaccinationCardLostDataInvalid;

  /// No description provided for @vaccinationCardLostDataChildUnavailable.
  ///
  /// In es, this message translates to:
  /// **'No pudimos recuperar la fotografía pendiente porque el perfil infantil de origen ya no está disponible o no se pudo verificar.'**
  String get vaccinationCardLostDataChildUnavailable;

  /// No description provided for @vaccinationCardLostDataPickerException.
  ///
  /// In es, this message translates to:
  /// **'No pudimos recuperar la selección pendiente de la cámara o la galería. Intenta de nuevo.'**
  String get vaccinationCardLostDataPickerException;

  /// No description provided for @vaccinationCardLostDataFailure.
  ///
  /// In es, this message translates to:
  /// **'No pudimos recuperar la fotografía pendiente. Intenta de nuevo.'**
  String get vaccinationCardLostDataFailure;

  /// No description provided for @vaccinationCardLostDataCleanupPendingNotice.
  ///
  /// In es, this message translates to:
  /// **'Algunos archivos temporales de la recuperación quedaron pendientes de limpieza.'**
  String get vaccinationCardLostDataCleanupPendingNotice;

  /// No description provided for @vaccinationCardPhotosNoActiveChildError.
  ///
  /// In es, this message translates to:
  /// **'No hay un perfil activo. Selecciona un niño o niña en Familia.'**
  String get vaccinationCardPhotosNoActiveChildError;

  /// No description provided for @vaccinationCardPhotosUnexpectedError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos agregar la fotografía. Intenta de nuevo.'**
  String get vaccinationCardPhotosUnexpectedError;

  /// No description provided for @vaccinationCardPhotosUnexpectedErrorMany.
  ///
  /// In es, this message translates to:
  /// **'No pudimos agregar las fotografías. Intenta de nuevo.'**
  String get vaccinationCardPhotosUnexpectedErrorMany;

  /// No description provided for @vaccinationCardPhotosOpenSemantics.
  ///
  /// In es, this message translates to:
  /// **'Abre la fotografía a pantalla completa.'**
  String get vaccinationCardPhotosOpenSemantics;

  /// No description provided for @vaccinationCardPhotoPreviewTitle.
  ///
  /// In es, this message translates to:
  /// **'Fotografía del carné'**
  String get vaccinationCardPhotoPreviewTitle;

  /// No description provided for @vaccinationCardPhotoPreviewLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando fotografía...'**
  String get vaccinationCardPhotoPreviewLoading;

  /// No description provided for @vaccinationCardPhotoPreviewErrorTitle.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar la fotografía'**
  String get vaccinationCardPhotoPreviewErrorTitle;

  /// No description provided for @vaccinationCardPhotoPreviewErrorBody.
  ///
  /// In es, this message translates to:
  /// **'Intenta de nuevo. La fotografía guardada no se modificó.'**
  String get vaccinationCardPhotoPreviewErrorBody;

  /// No description provided for @vaccinationCardPhotoPreviewUnavailableTitle.
  ///
  /// In es, this message translates to:
  /// **'Fotografía no disponible'**
  String get vaccinationCardPhotoPreviewUnavailableTitle;

  /// No description provided for @vaccinationCardPhotoPreviewUnavailableBody.
  ///
  /// In es, this message translates to:
  /// **'La fotografía ya no está disponible para el perfil activo.'**
  String get vaccinationCardPhotoPreviewUnavailableBody;

  /// No description provided for @vaccinationCardPhotoPreviewMissingFile.
  ///
  /// In es, this message translates to:
  /// **'No se pudo mostrar'**
  String get vaccinationCardPhotoPreviewMissingFile;

  /// No description provided for @vaccinationCardPhotoPreviewUnreadable.
  ///
  /// In es, this message translates to:
  /// **'No pudimos mostrar esta fotografía.'**
  String get vaccinationCardPhotoPreviewUnreadable;

  /// No description provided for @vaccinationCardPhotoPreviewImageSemantics.
  ///
  /// In es, this message translates to:
  /// **'Fotografía del carné de {name}, {date}'**
  String vaccinationCardPhotoPreviewImageSemantics(String name, String date);

  /// No description provided for @vaccinationCardPhotoPreviewMeta.
  ///
  /// In es, this message translates to:
  /// **'{name} · {date}'**
  String vaccinationCardPhotoPreviewMeta(String name, String date);

  /// No description provided for @vaccinationCardPhotoPreviewZoomIn.
  ///
  /// In es, this message translates to:
  /// **'Acercar'**
  String get vaccinationCardPhotoPreviewZoomIn;

  /// No description provided for @vaccinationCardPhotoPreviewZoomOut.
  ///
  /// In es, this message translates to:
  /// **'Alejar'**
  String get vaccinationCardPhotoPreviewZoomOut;

  /// No description provided for @vaccinationCardPhotoPreviewZoomReset.
  ///
  /// In es, this message translates to:
  /// **'Restablecer zoom'**
  String get vaccinationCardPhotoPreviewZoomReset;

  /// No description provided for @vaccinationCardPhotoPreviewZoomLevel.
  ///
  /// In es, this message translates to:
  /// **'{percent} % de zoom'**
  String vaccinationCardPhotoPreviewZoomLevel(int percent);

  /// No description provided for @vaccinationCardPhotoPreviewDelete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar fotografía'**
  String get vaccinationCardPhotoPreviewDelete;

  /// No description provided for @vaccinationCardPhotoPreviewDeleting.
  ///
  /// In es, this message translates to:
  /// **'Eliminando fotografía...'**
  String get vaccinationCardPhotoPreviewDeleting;

  /// No description provided for @vaccinationCardPhotoPreviewDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar fotografía'**
  String get vaccinationCardPhotoPreviewDeleteTitle;

  /// No description provided for @vaccinationCardPhotoPreviewDeleteBody.
  ///
  /// In es, this message translates to:
  /// **'Se eliminará permanentemente esta fotografía del carné de {name} guardada en este dispositivo. Esta acción no se puede deshacer. No se eliminarán ni modificarán los registros de vacunación.'**
  String vaccinationCardPhotoPreviewDeleteBody(String name);

  /// No description provided for @vaccinationCardPhotoPreviewDeleteConfirm.
  ///
  /// In es, this message translates to:
  /// **'Eliminar fotografía'**
  String get vaccinationCardPhotoPreviewDeleteConfirm;

  /// No description provided for @vaccinationCardPhotoPreviewDeleteSuccess.
  ///
  /// In es, this message translates to:
  /// **'Fotografía eliminada.'**
  String get vaccinationCardPhotoPreviewDeleteSuccess;

  /// No description provided for @vaccinationCardPhotoPreviewDeleteCleanupPending.
  ///
  /// In es, this message translates to:
  /// **'Fotografía eliminada. La limpieza del archivo pendiente se completará al iniciar la aplicación.'**
  String get vaccinationCardPhotoPreviewDeleteCleanupPending;

  /// No description provided for @vaccinationCardPhotoPreviewDeleteNotFound.
  ///
  /// In es, this message translates to:
  /// **'La fotografía ya no estaba disponible.'**
  String get vaccinationCardPhotoPreviewDeleteNotFound;

  /// No description provided for @vaccinationCardPhotoPreviewDeleteErrorTitle.
  ///
  /// In es, this message translates to:
  /// **'No pudimos eliminar la fotografía'**
  String get vaccinationCardPhotoPreviewDeleteErrorTitle;

  /// No description provided for @vaccinationCardPhotoPreviewOwnershipError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos verificar que esta fotografía pertenezca al perfil activo.'**
  String get vaccinationCardPhotoPreviewOwnershipError;

  /// No description provided for @vaccinationCardPhotoPreviewInvalidPathError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos verificar la ubicación de esta fotografía por seguridad.'**
  String get vaccinationCardPhotoPreviewInvalidPathError;

  /// No description provided for @vaccinationCardPhotoPreviewStorageError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos acceder al archivo de la fotografía. Intenta de nuevo.'**
  String get vaccinationCardPhotoPreviewStorageError;

  /// No description provided for @vaccinationCardPhotoPreviewDatabaseError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos eliminar la fotografía. El archivo se restauró y puedes intentar de nuevo.'**
  String get vaccinationCardPhotoPreviewDatabaseError;

  /// No description provided for @vaccinationCardPhotoPreviewRecoveryPendingTitle.
  ///
  /// In es, this message translates to:
  /// **'Recuperación pendiente'**
  String get vaccinationCardPhotoPreviewRecoveryPendingTitle;

  /// No description provided for @vaccinationCardPhotoPreviewRecoveryPendingBody.
  ///
  /// In es, this message translates to:
  /// **'No pudimos eliminar la fotografía y la recuperación quedó pendiente. La aplicación intentará limpiar el archivo al iniciar.'**
  String get vaccinationCardPhotoPreviewRecoveryPendingBody;

  /// No description provided for @vaccinationCardPhotoPreviewUnexpectedError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos eliminar la fotografía. Intenta de nuevo.'**
  String get vaccinationCardPhotoPreviewUnexpectedError;

  /// No description provided for @vaccinationOverviewProgressTitle.
  ///
  /// In es, this message translates to:
  /// **'Resumen de registros'**
  String get vaccinationOverviewProgressTitle;

  /// No description provided for @vaccinationOverviewProgressSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Conteos organizativos por estado.'**
  String get vaccinationOverviewProgressSubtitle;

  /// No description provided for @vaccinationOverviewItemsTitle.
  ///
  /// In es, this message translates to:
  /// **'Dosis del calendario'**
  String get vaccinationOverviewItemsTitle;

  /// No description provided for @vaccinationSeeCalendar.
  ///
  /// In es, this message translates to:
  /// **'Ver calendario'**
  String get vaccinationSeeCalendar;

  /// No description provided for @vaccinationSourcesAction.
  ///
  /// In es, this message translates to:
  /// **'Fuentes del esquema'**
  String get vaccinationSourcesAction;

  /// No description provided for @vaccinationProgressDisclaimer.
  ///
  /// In es, this message translates to:
  /// **'Este resumen organiza tus registros. No indica que el niño o la niña esté protegido/a ni que corresponda vacunar hoy. No reemplaza una revisión profesional.'**
  String get vaccinationProgressDisclaimer;

  /// No description provided for @vaccinationWarningSubset.
  ///
  /// In es, this message translates to:
  /// **'Más adelante con aviso de registro: {count}'**
  String vaccinationWarningSubset(int count);

  /// No description provided for @vaccinationBucketRegistradas.
  ///
  /// In es, this message translates to:
  /// **'Registradas'**
  String get vaccinationBucketRegistradas;

  /// No description provided for @vaccinationBucketMasAdelante.
  ///
  /// In es, this message translates to:
  /// **'Más adelante'**
  String get vaccinationBucketMasAdelante;

  /// No description provided for @vaccinationBucketEdadAlcanzada.
  ///
  /// In es, this message translates to:
  /// **'Edad alcanzada'**
  String get vaccinationBucketEdadAlcanzada;

  /// No description provided for @vaccinationBucketIntervaloOptimo.
  ///
  /// In es, this message translates to:
  /// **'Intervalo óptimo'**
  String get vaccinationBucketIntervaloOptimo;

  /// No description provided for @vaccinationBucketConRevision.
  ///
  /// In es, this message translates to:
  /// **'Con revisión'**
  String get vaccinationBucketConRevision;

  /// No description provided for @vaccinationScopeNotice.
  ///
  /// In es, this message translates to:
  /// **'Este calendario cubre de 0 a 59 meses. La información de la fuente sigue disponible.'**
  String get vaccinationScopeNotice;

  /// No description provided for @vaccinationPrivacyTitle.
  ///
  /// In es, this message translates to:
  /// **'Solo en este dispositivo'**
  String get vaccinationPrivacyTitle;

  /// No description provided for @vaccinationPrivacyBody.
  ///
  /// In es, this message translates to:
  /// **'Los datos de vacunas y registros se guardan localmente y no se envían a servidores.'**
  String get vaccinationPrivacyBody;

  /// No description provided for @vaccinationStatusOrganizationalNote.
  ///
  /// In es, this message translates to:
  /// **'Estado organizativo, no indicación clínica'**
  String get vaccinationStatusOrganizationalNote;

  /// No description provided for @vaccinationStatusUpcoming.
  ///
  /// In es, this message translates to:
  /// **'Edad recomendada aún no alcanzada'**
  String get vaccinationStatusUpcoming;

  /// No description provided for @vaccinationStatusAgeReached.
  ///
  /// In es, this message translates to:
  /// **'Edad recomendada alcanzada'**
  String get vaccinationStatusAgeReached;

  /// No description provided for @vaccinationStatusIntervalPending.
  ///
  /// In es, this message translates to:
  /// **'Intervalo óptimo no transcurrido'**
  String get vaccinationStatusIntervalPending;

  /// No description provided for @vaccinationStatusIntervalValidated.
  ///
  /// In es, this message translates to:
  /// **'Intervalo óptimo transcurrido'**
  String get vaccinationStatusIntervalValidated;

  /// No description provided for @vaccinationStatusCompleted.
  ///
  /// In es, this message translates to:
  /// **'Registrada'**
  String get vaccinationStatusCompleted;

  /// No description provided for @vaccinationStatusCompletedNeedsReview.
  ///
  /// In es, this message translates to:
  /// **'Registrada · datos por revisar'**
  String get vaccinationStatusCompletedNeedsReview;

  /// No description provided for @vaccinationStatusRequiresProfessionalReview.
  ///
  /// In es, this message translates to:
  /// **'Requiere revisión profesional'**
  String get vaccinationStatusRequiresProfessionalReview;

  /// No description provided for @vaccinationStatusInsufficientInformation.
  ///
  /// In es, this message translates to:
  /// **'Información insuficiente'**
  String get vaccinationStatusInsufficientInformation;

  /// No description provided for @vaccinationIntervalPendingExplanation.
  ///
  /// In es, this message translates to:
  /// **'Según la fecha registrada de la dosis previa, el intervalo óptimo indicado en la fuente aún no se cumple. La aplicación no indica esperar ni administrar antes; consulte con personal de salud.'**
  String get vaccinationIntervalPendingExplanation;

  /// No description provided for @vaccinationIntervalValidatedExplanation.
  ///
  /// In es, this message translates to:
  /// **'El intervalo óptimo indicado en la fuente ya transcurrió según la fecha registrada. Esto no confirma que corresponda vacunar hoy.'**
  String get vaccinationIntervalValidatedExplanation;

  /// No description provided for @vaccinationCompletedNeedsReviewExplanation.
  ///
  /// In es, this message translates to:
  /// **'Hay un registro de esta dosis, pero sus datos o la secuencia no permiten confirmarlo. El registro no se elimina ni se invalida; consulte si necesita aclararlo.'**
  String get vaccinationCompletedNeedsReviewExplanation;

  /// No description provided for @vaccinationRequiresProfessionalReviewExplanation.
  ///
  /// In es, this message translates to:
  /// **'La aplicación no puede evaluar este punto con la información disponible. Lleve el carné y los registros a un establecimiento de salud.'**
  String get vaccinationRequiresProfessionalReviewExplanation;

  /// No description provided for @vaccinationCompletedExplanation.
  ///
  /// In es, this message translates to:
  /// **'La dosis figura como registrada en este dispositivo. Esto no confirma su validez clínica.'**
  String get vaccinationCompletedExplanation;

  /// No description provided for @vaccinationUpcomingExplanation.
  ///
  /// In es, this message translates to:
  /// **'La edad de inicio indicada en la fuente aún no se alcanza según la fecha de nacimiento.'**
  String get vaccinationUpcomingExplanation;

  /// No description provided for @vaccinationAgeReachedExplanation.
  ///
  /// In es, this message translates to:
  /// **'La edad de inicio indicada en la fuente ya se alcanzó según la fecha de nacimiento. Esto no confirma que corresponda vacunar hoy.'**
  String get vaccinationAgeReachedExplanation;

  /// No description provided for @vaccinationInsufficientInformationExplanation.
  ///
  /// In es, this message translates to:
  /// **'Faltan datos indispensables para calcular el estado de esta dosis.'**
  String get vaccinationInsufficientInformationExplanation;

  /// No description provided for @vaccinationReasonDateOfBirthUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Falta la fecha de nacimiento para calcular edades.'**
  String get vaccinationReasonDateOfBirthUnavailable;

  /// No description provided for @vaccinationReasonScheduleDataUnavailable.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar la información del esquema.'**
  String get vaccinationReasonScheduleDataUnavailable;

  /// No description provided for @vaccinationReasonRecordDateUnknown.
  ///
  /// In es, this message translates to:
  /// **'El registro no tiene fecha; no se usa para calcular intervalos.'**
  String get vaccinationReasonRecordDateUnknown;

  /// No description provided for @vaccinationReasonRecordDateEstimated.
  ///
  /// In es, this message translates to:
  /// **'La fecha es estimada; no se usa para calcular intervalos.'**
  String get vaccinationReasonRecordDateEstimated;

  /// No description provided for @vaccinationReasonRecordDateIncoherent.
  ///
  /// In es, this message translates to:
  /// **'La fecha del registro no es coherente con la fecha de nacimiento o con hoy.'**
  String get vaccinationReasonRecordDateIncoherent;

  /// No description provided for @vaccinationReasonRecordIntervalBeforeOptimal.
  ///
  /// In es, this message translates to:
  /// **'La dosis se registró antes del intervalo óptimo indicado en la fuente. El registro se conserva; la aplicación no recomienda repetirla.'**
  String get vaccinationReasonRecordIntervalBeforeOptimal;

  /// No description provided for @vaccinationReasonPreviousDoseNotDocumented.
  ///
  /// In es, this message translates to:
  /// **'No hay registro de la dosis previa en la aplicación. Esto no significa que no se haya administrado.'**
  String get vaccinationReasonPreviousDoseNotDocumented;

  /// No description provided for @vaccinationReasonPreviousDoseDateUnknown.
  ///
  /// In es, this message translates to:
  /// **'La dosis previa no tiene fecha registrada; el intervalo no se puede calcular.'**
  String get vaccinationReasonPreviousDoseDateUnknown;

  /// No description provided for @vaccinationReasonPreviousDoseDateEstimated.
  ///
  /// In es, this message translates to:
  /// **'La fecha de la dosis previa es estimada; el intervalo no se puede calcular.'**
  String get vaccinationReasonPreviousDoseDateEstimated;

  /// No description provided for @vaccinationReasonPreviousDoseDateIncoherent.
  ///
  /// In es, this message translates to:
  /// **'La fecha de la dosis previa no es coherente con la fecha de nacimiento o con hoy.'**
  String get vaccinationReasonPreviousDoseDateIncoherent;

  /// No description provided for @vaccinationReasonPreviousDoseSequenceNotDocumented.
  ///
  /// In es, this message translates to:
  /// **'Falta documentar una dosis anterior de la secuencia.'**
  String get vaccinationReasonPreviousDoseSequenceNotDocumented;

  /// No description provided for @vaccinationReasonMissingDoseSequence.
  ///
  /// In es, this message translates to:
  /// **'La fuente menciona una dosis que no está listada en esta vacuna; no se infiere.'**
  String get vaccinationReasonMissingDoseSequence;

  /// No description provided for @vaccinationReasonProductLimitUnverified.
  ///
  /// In es, this message translates to:
  /// **'El límite por producto no está establecido en la fuente disponible.'**
  String get vaccinationReasonProductLimitUnverified;

  /// No description provided for @vaccinationReasonCampaignRelationshipUnverified.
  ///
  /// In es, this message translates to:
  /// **'La relación entre el calendario y la campaña no está establecida.'**
  String get vaccinationReasonCampaignRelationshipUnverified;

  /// No description provided for @vaccinationReasonCoadministrationGuidanceUnverified.
  ///
  /// In es, this message translates to:
  /// **'La aplicación no infiere la indicación de administración conjunta con SRP.'**
  String get vaccinationReasonCoadministrationGuidanceUnverified;

  /// No description provided for @vaccinationReasonIntervalAssignmentUnconfirmed.
  ///
  /// In es, this message translates to:
  /// **'La relación del intervalo con esta dosis es una interpretación de formato no confirmada.'**
  String get vaccinationReasonIntervalAssignmentUnconfirmed;

  /// No description provided for @vaccinationBlockMissingDoseSequence.
  ///
  /// In es, this message translates to:
  /// **'Secuencia de dosis no documentada en la fuente'**
  String get vaccinationBlockMissingDoseSequence;

  /// No description provided for @vaccinationBlockProductLimitUnverified.
  ///
  /// In es, this message translates to:
  /// **'Límite por producto no establecido en la fuente'**
  String get vaccinationBlockProductLimitUnverified;

  /// No description provided for @vaccinationBlockCampaignRelationshipUnverified.
  ///
  /// In es, this message translates to:
  /// **'Relación entre el calendario y la campaña no establecida en la fuente'**
  String get vaccinationBlockCampaignRelationshipUnverified;

  /// No description provided for @vaccinationBlockIntervalAssignmentUnconfirmed.
  ///
  /// In es, this message translates to:
  /// **'Asignación del intervalo a esta dosis no confirmada en la fuente'**
  String get vaccinationBlockIntervalAssignmentUnconfirmed;

  /// No description provided for @vaccinationBlockCoadministrationGuidanceUnverified.
  ///
  /// In es, this message translates to:
  /// **'Indicación de administración conjunta con SRP no verificada en la fuente'**
  String get vaccinationBlockCoadministrationGuidanceUnverified;

  /// No description provided for @vaccinationBlockNone.
  ///
  /// In es, this message translates to:
  /// **'Sin restricción organizativa'**
  String get vaccinationBlockNone;

  /// No description provided for @vaccinationDisplayOnlyRestrictionLabel.
  ///
  /// In es, this message translates to:
  /// **'Restricción organizativa'**
  String get vaccinationDisplayOnlyRestrictionLabel;

  /// No description provided for @vaccinationDisplayOnlyRestrictionNote.
  ///
  /// In es, this message translates to:
  /// **'Esta dosis no se evalúa automáticamente porque la fuente no permite establecer una regla segura. La aplicación no determina si existe contraindicación, prohibición o indicación.'**
  String get vaccinationDisplayOnlyRestrictionNote;

  /// No description provided for @vaccinationUpperBoundLabel.
  ///
  /// In es, this message translates to:
  /// **'Límite de edad (texto de la fuente)'**
  String get vaccinationUpperBoundLabel;

  /// No description provided for @vaccinationUpperBoundNote.
  ///
  /// In es, this message translates to:
  /// **'Texto reproducido del Manual Técnico PAI 2022. La aplicación no calcula esta fecha ni la usa como plazo automático.'**
  String get vaccinationUpperBoundNote;

  /// No description provided for @vaccinationCalendarTitle.
  ///
  /// In es, this message translates to:
  /// **'Calendario de vacunas'**
  String get vaccinationCalendarTitle;

  /// No description provided for @vaccinationCalendarSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Dosis del calendario infantil agrupadas por edad recomendada en la fuente.'**
  String get vaccinationCalendarSubtitle;

  /// No description provided for @vaccinationCalendarFilterAll.
  ///
  /// In es, this message translates to:
  /// **'Todas'**
  String get vaccinationCalendarFilterAll;

  /// No description provided for @vaccinationCalendarFilterUpcoming.
  ///
  /// In es, this message translates to:
  /// **'Más adelante'**
  String get vaccinationCalendarFilterUpcoming;

  /// No description provided for @vaccinationCalendarFilterRegistered.
  ///
  /// In es, this message translates to:
  /// **'Registradas'**
  String get vaccinationCalendarFilterRegistered;

  /// No description provided for @vaccinationCalendarFilterReview.
  ///
  /// In es, this message translates to:
  /// **'Con revisión'**
  String get vaccinationCalendarFilterReview;

  /// No description provided for @vaccinationCalendarEmptyFilter.
  ///
  /// In es, this message translates to:
  /// **'No hay dosis en este filtro.'**
  String get vaccinationCalendarEmptyFilter;

  /// No description provided for @vaccinationAgeGroupNewborn.
  ///
  /// In es, this message translates to:
  /// **'Recién nacido'**
  String get vaccinationAgeGroupNewborn;

  /// No description provided for @vaccinationAgeGroup2Months.
  ///
  /// In es, this message translates to:
  /// **'2 meses'**
  String get vaccinationAgeGroup2Months;

  /// No description provided for @vaccinationAgeGroup4Months.
  ///
  /// In es, this message translates to:
  /// **'4 meses'**
  String get vaccinationAgeGroup4Months;

  /// No description provided for @vaccinationAgeGroup6Months.
  ///
  /// In es, this message translates to:
  /// **'6 meses'**
  String get vaccinationAgeGroup6Months;

  /// No description provided for @vaccinationAgeGroup7Months.
  ///
  /// In es, this message translates to:
  /// **'7 meses'**
  String get vaccinationAgeGroup7Months;

  /// No description provided for @vaccinationAgeGroup12Months.
  ///
  /// In es, this message translates to:
  /// **'12 meses'**
  String get vaccinationAgeGroup12Months;

  /// No description provided for @vaccinationAgeGroup18To23Months.
  ///
  /// In es, this message translates to:
  /// **'18–23 meses'**
  String get vaccinationAgeGroup18To23Months;

  /// No description provided for @vaccinationAgeGroup4Years.
  ///
  /// In es, this message translates to:
  /// **'4 años'**
  String get vaccinationAgeGroup4Years;

  /// No description provided for @vaccinationAgeGroupMonths.
  ///
  /// In es, this message translates to:
  /// **'{months} meses'**
  String vaccinationAgeGroupMonths(int months);

  /// No description provided for @vaccinationDoseDetailTitle.
  ///
  /// In es, this message translates to:
  /// **'Detalle de la dosis'**
  String get vaccinationDoseDetailTitle;

  /// No description provided for @vaccinationDoseNotFoundTitle.
  ///
  /// In es, this message translates to:
  /// **'Dosis no encontrada'**
  String get vaccinationDoseNotFoundTitle;

  /// No description provided for @vaccinationDoseNotFoundBody.
  ///
  /// In es, this message translates to:
  /// **'La dosis solicitada no existe en el esquema activo.'**
  String get vaccinationDoseNotFoundBody;

  /// No description provided for @vaccinationDoseSourcePage.
  ///
  /// In es, this message translates to:
  /// **'Manual Técnico del PAI 2022 · Tabla N.º 3, p. {page}'**
  String vaccinationDoseSourcePage(int page);

  /// No description provided for @vaccinationDoseSourceVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión activa: PAI Bolivia 2022 · Tabla N.º 3'**
  String get vaccinationDoseSourceVersion;

  /// No description provided for @vaccinationFieldVaccine.
  ///
  /// In es, this message translates to:
  /// **'Vacuna'**
  String get vaccinationFieldVaccine;

  /// No description provided for @vaccinationFieldDose.
  ///
  /// In es, this message translates to:
  /// **'Dosis'**
  String get vaccinationFieldDose;

  /// No description provided for @vaccinationFieldAge.
  ///
  /// In es, this message translates to:
  /// **'Edad (fuente)'**
  String get vaccinationFieldAge;

  /// No description provided for @vaccinationFieldInterval.
  ///
  /// In es, this message translates to:
  /// **'Intervalo óptimo (fuente)'**
  String get vaccinationFieldInterval;

  /// No description provided for @vaccinationFieldConsiderations.
  ///
  /// In es, this message translates to:
  /// **'Consideraciones generales (fuente)'**
  String get vaccinationFieldConsiderations;

  /// No description provided for @vaccinationFieldRule.
  ///
  /// In es, this message translates to:
  /// **'Regla de la aplicación'**
  String get vaccinationFieldRule;

  /// No description provided for @vaccinationFieldSource.
  ///
  /// In es, this message translates to:
  /// **'Fuente'**
  String get vaccinationFieldSource;

  /// No description provided for @vaccinationNoValue.
  ///
  /// In es, this message translates to:
  /// **'—'**
  String get vaccinationNoValue;

  /// No description provided for @vaccinationRuleAgeOnly.
  ///
  /// In es, this message translates to:
  /// **'Edad informativa; no calcula intervalos.'**
  String get vaccinationRuleAgeOnly;

  /// No description provided for @vaccinationRuleAgeAndInterval.
  ///
  /// In es, this message translates to:
  /// **'Edad e intervalo óptimo informativos con validación de secuencia.'**
  String get vaccinationRuleAgeAndInterval;

  /// No description provided for @vaccinationRuleDisplayOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo informativa; no se evalúa automáticamente.'**
  String get vaccinationRuleDisplayOnly;

  /// No description provided for @vaccinationRuleUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Datos de la regla no disponibles.'**
  String get vaccinationRuleUnavailable;

  /// No description provided for @vaccinationDoseDependencyTitle.
  ///
  /// In es, this message translates to:
  /// **'Dependencia de dosis previa'**
  String get vaccinationDoseDependencyTitle;

  /// No description provided for @vaccinationDoseDependencyLine.
  ///
  /// In es, this message translates to:
  /// **'Depende de {vaccine} · {dose}. Intervalo óptimo indicado en la fuente: {interval}.'**
  String vaccinationDoseDependencyLine(
    String vaccine,
    String dose,
    String interval,
  );

  /// No description provided for @vaccinationDoseNoDependency.
  ///
  /// In es, this message translates to:
  /// **'Sin dosis previa vinculada en la fuente.'**
  String get vaccinationDoseNoDependency;

  /// No description provided for @vaccinationDoseDependencyUnavailable.
  ///
  /// In es, this message translates to:
  /// **'Los datos de dependencia no están disponibles.'**
  String get vaccinationDoseDependencyUnavailable;

  /// No description provided for @vaccinationDoseRecordedTitle.
  ///
  /// In es, this message translates to:
  /// **'Datos registrados'**
  String get vaccinationDoseRecordedTitle;

  /// No description provided for @vaccinationDoseNoRecordTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin registro documentado'**
  String get vaccinationDoseNoRecordTitle;

  /// No description provided for @vaccinationDoseNoRecordBody.
  ///
  /// In es, this message translates to:
  /// **'No hay un registro de esta dosis en la aplicación. Esto no significa que no se haya administrado.'**
  String get vaccinationDoseNoRecordBody;

  /// No description provided for @vaccinationRecordUnverifiedBadge.
  ///
  /// In es, this message translates to:
  /// **'Sin verificación oficial'**
  String get vaccinationRecordUnverifiedBadge;

  /// No description provided for @vaccinationRecordUnverifiedNote.
  ///
  /// In es, this message translates to:
  /// **'Información ingresada por ti, sin verificación oficial.'**
  String get vaccinationRecordUnverifiedNote;

  /// No description provided for @vaccinationRecordDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha registrada'**
  String get vaccinationRecordDate;

  /// No description provided for @vaccinationRecordDateEstimated.
  ///
  /// In es, this message translates to:
  /// **'Fecha estimada: {date}'**
  String vaccinationRecordDateEstimated(String date);

  /// No description provided for @vaccinationRecordDateExact.
  ///
  /// In es, this message translates to:
  /// **'Fecha exacta: {date}'**
  String vaccinationRecordDateExact(String date);

  /// No description provided for @vaccinationRecordDateUnknown.
  ///
  /// In es, this message translates to:
  /// **'Fecha desconocida'**
  String get vaccinationRecordDateUnknown;

  /// No description provided for @vaccinationRecordPrecision.
  ///
  /// In es, this message translates to:
  /// **'Precisión de la fecha'**
  String get vaccinationRecordPrecision;

  /// No description provided for @vaccinationRecordPrecisionExact.
  ///
  /// In es, this message translates to:
  /// **'Exacta'**
  String get vaccinationRecordPrecisionExact;

  /// No description provided for @vaccinationRecordPrecisionEstimated.
  ///
  /// In es, this message translates to:
  /// **'Estimada'**
  String get vaccinationRecordPrecisionEstimated;

  /// No description provided for @vaccinationRecordPrecisionUnknown.
  ///
  /// In es, this message translates to:
  /// **'Desconocida'**
  String get vaccinationRecordPrecisionUnknown;

  /// No description provided for @vaccinationRecordFacility.
  ///
  /// In es, this message translates to:
  /// **'Centro de salud'**
  String get vaccinationRecordFacility;

  /// No description provided for @vaccinationRecordFacilityEmpty.
  ///
  /// In es, this message translates to:
  /// **'No indicado'**
  String get vaccinationRecordFacilityEmpty;

  /// No description provided for @vaccinationRecordNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get vaccinationRecordNotes;

  /// No description provided for @vaccinationRecordNotesEmpty.
  ///
  /// In es, this message translates to:
  /// **'Sin notas.'**
  String get vaccinationRecordNotesEmpty;

  /// No description provided for @vaccinationRecordOrigin.
  ///
  /// In es, this message translates to:
  /// **'Origen del registro'**
  String get vaccinationRecordOrigin;

  /// No description provided for @vaccinationRecordOriginCaregiver.
  ///
  /// In es, this message translates to:
  /// **'Ingresado por el cuidador'**
  String get vaccinationRecordOriginCaregiver;

  /// No description provided for @vaccinationRecordOriginPhysicalCard.
  ///
  /// In es, this message translates to:
  /// **'Transcrito del carné físico'**
  String get vaccinationRecordOriginPhysicalCard;

  /// No description provided for @vaccinationRecordOriginUnknown.
  ///
  /// In es, this message translates to:
  /// **'No indicado'**
  String get vaccinationRecordOriginUnknown;

  /// No description provided for @vaccinationReviewAction.
  ///
  /// In es, this message translates to:
  /// **'Revisión profesional'**
  String get vaccinationReviewAction;

  /// No description provided for @vaccinationReviewTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisión profesional'**
  String get vaccinationReviewTitle;

  /// No description provided for @vaccinationReviewIntro.
  ///
  /// In es, this message translates to:
  /// **'La aplicación organiza la información de la fuente y de tus registros. No reemplaza la valoración de personal de salud.'**
  String get vaccinationReviewIntro;

  /// No description provided for @vaccinationReviewWhyTitle.
  ///
  /// In es, this message translates to:
  /// **'Por qué puede necesitar revisión'**
  String get vaccinationReviewWhyTitle;

  /// No description provided for @vaccinationReviewWhyBody.
  ///
  /// In es, this message translates to:
  /// **'Cuando falta un dato, la fecha del registro no es exacta o la fuente no permite establecer una regla segura, la aplicación muestra un estado por revisar en lugar de decidir por ti.'**
  String get vaccinationReviewWhyBody;

  /// No description provided for @vaccinationReviewBringTitle.
  ///
  /// In es, this message translates to:
  /// **'Qué llevar'**
  String get vaccinationReviewBringTitle;

  /// No description provided for @vaccinationReviewBringBody.
  ///
  /// In es, this message translates to:
  /// **'Lleva el carné de vacunas, la fecha de nacimiento y los registros disponibles.'**
  String get vaccinationReviewBringBody;

  /// No description provided for @vaccinationReviewWhereTitle.
  ///
  /// In es, this message translates to:
  /// **'Dónde consultar'**
  String get vaccinationReviewWhereTitle;

  /// No description provided for @vaccinationReviewWhereBody.
  ///
  /// In es, this message translates to:
  /// **'Acude a un establecimiento de salud para que personal capacitado revise el caso.'**
  String get vaccinationReviewWhereBody;

  /// No description provided for @vaccinationReviewDoesNotTitle.
  ///
  /// In es, this message translates to:
  /// **'Qué no hace la aplicación'**
  String get vaccinationReviewDoesNotTitle;

  /// No description provided for @vaccinationReviewDoesNotBody.
  ///
  /// In es, this message translates to:
  /// **'No diagnostica, no prescribe, no determina contraindicaciones ni indica si corresponde vacunar hoy.'**
  String get vaccinationReviewDoesNotBody;

  /// No description provided for @vaccinationReviewDoseReasonsTitle.
  ///
  /// In es, this message translates to:
  /// **'Motivos de revisión de esta dosis'**
  String get vaccinationReviewDoseReasonsTitle;

  /// No description provided for @vaccinationSourcesTitle.
  ///
  /// In es, this message translates to:
  /// **'Fuentes del esquema'**
  String get vaccinationSourcesTitle;

  /// No description provided for @vaccinationSourcesIntro.
  ///
  /// In es, this message translates to:
  /// **'Transcripción de la Tabla N.º 3 y estado de vigencia de las versiones del esquema.'**
  String get vaccinationSourcesIntro;

  /// No description provided for @vaccinationSourcesActiveBadge.
  ///
  /// In es, this message translates to:
  /// **'Versión activa'**
  String get vaccinationSourcesActiveBadge;

  /// No description provided for @vaccinationSourcesAnnouncedBadge.
  ///
  /// In es, this message translates to:
  /// **'Anunciado, no vigente'**
  String get vaccinationSourcesAnnouncedBadge;

  /// No description provided for @vaccinationSourcesNotSelectable.
  ///
  /// In es, this message translates to:
  /// **'Esta versión no es seleccionable y no contiene dosis operativas.'**
  String get vaccinationSourcesNotSelectable;

  /// No description provided for @vaccinationSourcesVersionIssuer.
  ///
  /// In es, this message translates to:
  /// **'Emisor'**
  String get vaccinationSourcesVersionIssuer;

  /// No description provided for @vaccinationSourcesVersionTitle.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get vaccinationSourcesVersionTitle;

  /// No description provided for @vaccinationSourcesVersionEdition.
  ///
  /// In es, this message translates to:
  /// **'Edición'**
  String get vaccinationSourcesVersionEdition;

  /// No description provided for @vaccinationSourcesVersionYear.
  ///
  /// In es, this message translates to:
  /// **'Año de publicación'**
  String get vaccinationSourcesVersionYear;

  /// No description provided for @vaccinationSourcesVersionReference.
  ///
  /// In es, this message translates to:
  /// **'Referencia normativa'**
  String get vaccinationSourcesVersionReference;

  /// No description provided for @vaccinationSourcesVersionDocument.
  ///
  /// In es, this message translates to:
  /// **'Documento fuente'**
  String get vaccinationSourcesVersionDocument;

  /// No description provided for @vaccinationSourcesVersionPublication.
  ///
  /// In es, this message translates to:
  /// **'Fecha de publicación'**
  String get vaccinationSourcesVersionPublication;

  /// No description provided for @vaccinationSourcesVersionEffective.
  ///
  /// In es, this message translates to:
  /// **'Vigencia'**
  String get vaccinationSourcesVersionEffective;

  /// No description provided for @vaccinationSourcesVersionNotEffective.
  ///
  /// In es, this message translates to:
  /// **'Sin fecha efectiva establecida'**
  String get vaccinationSourcesVersionNotEffective;

  /// No description provided for @vaccinationSourcesVersionStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado de verificación'**
  String get vaccinationSourcesVersionStatus;

  /// No description provided for @vaccinationSourcesVersionNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get vaccinationSourcesVersionNotes;

  /// No description provided for @vaccinationSourcesStatusVerifiedTranscription.
  ///
  /// In es, this message translates to:
  /// **'Transcripción contrastada con el PDF'**
  String get vaccinationSourcesStatusVerifiedTranscription;

  /// No description provided for @vaccinationSourcesStatusAnnouncedNotEffective.
  ///
  /// In es, this message translates to:
  /// **'Anunciado, no vigente'**
  String get vaccinationSourcesStatusAnnouncedNotEffective;

  /// No description provided for @vaccinationSourcesCounts.
  ///
  /// In es, this message translates to:
  /// **'35 filas de la tabla · 22 dosis del calendario infantil 0–59 meses'**
  String get vaccinationSourcesCounts;

  /// No description provided for @vaccinationSourcesRowsTitle.
  ///
  /// In es, this message translates to:
  /// **'Tabla N.º 3: 35 filas por vacuna'**
  String get vaccinationSourcesRowsTitle;

  /// No description provided for @vaccinationSourcesRestrictionsTitle.
  ///
  /// In es, this message translates to:
  /// **'Restricciones organizativas de la fuente'**
  String get vaccinationSourcesRestrictionsTitle;

  /// No description provided for @vaccinationSourcesRestrictionsBody.
  ///
  /// In es, this message translates to:
  /// **'Estas dosis no se evalúan automáticamente porque la fuente no permite establecer una regla segura. No implican contraindicación, prohibición ni indicación clínica.'**
  String get vaccinationSourcesRestrictionsBody;

  /// No description provided for @vaccinationSourcesRowTitle.
  ///
  /// In es, this message translates to:
  /// **'Fila {index} · {dose} · p. {page}'**
  String vaccinationSourcesRowTitle(int index, String dose, int page);

  /// No description provided for @vaccinationSourcesRowAge.
  ///
  /// In es, this message translates to:
  /// **'Edad'**
  String get vaccinationSourcesRowAge;

  /// No description provided for @vaccinationSourcesRowInterval.
  ///
  /// In es, this message translates to:
  /// **'Intervalo óptimo'**
  String get vaccinationSourcesRowInterval;

  /// No description provided for @vaccinationSourcesRowConsiderations.
  ///
  /// In es, this message translates to:
  /// **'Consideraciones generales'**
  String get vaccinationSourcesRowConsiderations;

  /// No description provided for @vaccinationSourcesRowOutsideCalendar.
  ///
  /// In es, this message translates to:
  /// **'Fuera del calendario infantil 0–59 meses'**
  String get vaccinationSourcesRowOutsideCalendar;

  /// No description provided for @vaccinationSourcesRowInCalendar.
  ///
  /// In es, this message translates to:
  /// **'En el calendario infantil 0–59 meses'**
  String get vaccinationSourcesRowInCalendar;

  /// No description provided for @vaccinationSourcesRowRestriction.
  ///
  /// In es, this message translates to:
  /// **'Restricción organizativa: {reason}'**
  String vaccinationSourcesRowRestriction(String reason);

  /// No description provided for @vaccinationSourcesRestrictionCount.
  ///
  /// In es, this message translates to:
  /// **'{reason}: {count}'**
  String vaccinationSourcesRestrictionCount(String reason, int count);

  /// No description provided for @vaccinationSourcesTranscriptionVerified.
  ///
  /// In es, this message translates to:
  /// **'Transcripción verificada contra el PDF'**
  String get vaccinationSourcesTranscriptionVerified;

  /// No description provided for @vaccinationSourcesTranscriptionNeedsReview.
  ///
  /// In es, this message translates to:
  /// **'Transcripción por revisar'**
  String get vaccinationSourcesTranscriptionNeedsReview;

  /// No description provided for @vaccinationSourcesRowPage.
  ///
  /// In es, this message translates to:
  /// **'Página {page}'**
  String vaccinationSourcesRowPage(int page);

  /// No description provided for @vaccinationRecordRegisterAction.
  ///
  /// In es, this message translates to:
  /// **'Registrar dosis'**
  String get vaccinationRecordRegisterAction;

  /// No description provided for @vaccinationRecordEditAction.
  ///
  /// In es, this message translates to:
  /// **'Editar registro'**
  String get vaccinationRecordEditAction;

  /// No description provided for @vaccinationRecordDeleteAction.
  ///
  /// In es, this message translates to:
  /// **'Eliminar registro'**
  String get vaccinationRecordDeleteAction;

  /// No description provided for @vaccinationHistoryAction.
  ///
  /// In es, this message translates to:
  /// **'Ver historial'**
  String get vaccinationHistoryAction;

  /// No description provided for @vaccinationHistoryTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial de registros'**
  String get vaccinationHistoryTitle;

  /// No description provided for @vaccinationHistorySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Dosis registradas de este niño o niña, de la más reciente a la más antigua.'**
  String get vaccinationHistorySubtitle;

  /// No description provided for @vaccinationHistoryEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin registros'**
  String get vaccinationHistoryEmptyTitle;

  /// No description provided for @vaccinationHistoryEmptyBody.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay dosis registradas para este niño o niña.'**
  String get vaccinationHistoryEmptyBody;

  /// No description provided for @vaccinationHistoryScopeNote.
  ///
  /// In es, this message translates to:
  /// **'El registro de nuevas dosis está disponible para niños y niñas de 0 a 59 meses. Los registros existentes se conservan y pueden editarse o eliminarse.'**
  String get vaccinationHistoryScopeNote;

  /// No description provided for @vaccinationRecordFormRegisterTitle.
  ///
  /// In es, this message translates to:
  /// **'Registrar dosis'**
  String get vaccinationRecordFormRegisterTitle;

  /// No description provided for @vaccinationRecordFormEditTitle.
  ///
  /// In es, this message translates to:
  /// **'Editar registro'**
  String get vaccinationRecordFormEditTitle;

  /// No description provided for @vaccinationRecordFormSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Ingresa los datos de la dosis según tu registro o el carné físico.'**
  String get vaccinationRecordFormSubtitle;

  /// No description provided for @vaccinationRecordFormLocalNote.
  ///
  /// In es, this message translates to:
  /// **'Este registro se guarda solo en este dispositivo y no tiene verificación oficial.'**
  String get vaccinationRecordFormLocalNote;

  /// No description provided for @vaccinationRecordFormSectionDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha de la dosis'**
  String get vaccinationRecordFormSectionDate;

  /// No description provided for @vaccinationRecordFormSectionDetails.
  ///
  /// In es, this message translates to:
  /// **'Detalles del registro'**
  String get vaccinationRecordFormSectionDetails;

  /// No description provided for @vaccinationRecordFormPrecisionLabel.
  ///
  /// In es, this message translates to:
  /// **'Precisión de la fecha'**
  String get vaccinationRecordFormPrecisionLabel;

  /// No description provided for @vaccinationRecordFormPrecisionExact.
  ///
  /// In es, this message translates to:
  /// **'Exacta'**
  String get vaccinationRecordFormPrecisionExact;

  /// No description provided for @vaccinationRecordFormPrecisionEstimated.
  ///
  /// In es, this message translates to:
  /// **'Estimada'**
  String get vaccinationRecordFormPrecisionEstimated;

  /// No description provided for @vaccinationRecordFormPrecisionUnknown.
  ///
  /// In es, this message translates to:
  /// **'No recuerdo'**
  String get vaccinationRecordFormPrecisionUnknown;

  /// No description provided for @vaccinationRecordFormDateLabel.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get vaccinationRecordFormDateLabel;

  /// No description provided for @vaccinationRecordFormDateHint.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una fecha'**
  String get vaccinationRecordFormDateHint;

  /// No description provided for @vaccinationRecordFormDateUnknownNote.
  ///
  /// In es, this message translates to:
  /// **'La dosis quedó registrada sin fecha. No se usará para calcular intervalos.'**
  String get vaccinationRecordFormDateUnknownNote;

  /// No description provided for @vaccinationRecordValidationDateRequired.
  ///
  /// In es, this message translates to:
  /// **'Selecciona una fecha o elige «No recuerdo».'**
  String get vaccinationRecordValidationDateRequired;

  /// No description provided for @vaccinationRecordValidationDateBeforeBirth.
  ///
  /// In es, this message translates to:
  /// **'La fecha no puede ser anterior al nacimiento.'**
  String get vaccinationRecordValidationDateBeforeBirth;

  /// No description provided for @vaccinationRecordValidationDateAfterToday.
  ///
  /// In es, this message translates to:
  /// **'La fecha no puede ser posterior a hoy.'**
  String get vaccinationRecordValidationDateAfterToday;

  /// No description provided for @vaccinationRecordFormFacilityLabel.
  ///
  /// In es, this message translates to:
  /// **'Centro de salud (opcional)'**
  String get vaccinationRecordFormFacilityLabel;

  /// No description provided for @vaccinationRecordFormFacilityHint.
  ///
  /// In es, this message translates to:
  /// **'Ej. Centro de salud del barrio'**
  String get vaccinationRecordFormFacilityHint;

  /// No description provided for @vaccinationRecordFormNotesLabel.
  ///
  /// In es, this message translates to:
  /// **'Notas (opcional)'**
  String get vaccinationRecordFormNotesLabel;

  /// No description provided for @vaccinationRecordFormNotesHint.
  ///
  /// In es, this message translates to:
  /// **'Detalles que quieras recordar.'**
  String get vaccinationRecordFormNotesHint;

  /// No description provided for @vaccinationRecordFormNotesHelper.
  ///
  /// In es, this message translates to:
  /// **'Máximo 500 caracteres.'**
  String get vaccinationRecordFormNotesHelper;

  /// No description provided for @vaccinationRecordValidationNotesTooLong.
  ///
  /// In es, this message translates to:
  /// **'Las notas no pueden superar los 500 caracteres.'**
  String get vaccinationRecordValidationNotesTooLong;

  /// No description provided for @vaccinationRecordFormOriginLabel.
  ///
  /// In es, this message translates to:
  /// **'Origen del registro'**
  String get vaccinationRecordFormOriginLabel;

  /// No description provided for @vaccinationRecordFormOriginHelper.
  ///
  /// In es, this message translates to:
  /// **'Elige de dónde proviene la información.'**
  String get vaccinationRecordFormOriginHelper;

  /// No description provided for @vaccinationRecordFormSaveCreate.
  ///
  /// In es, this message translates to:
  /// **'Guardar registro'**
  String get vaccinationRecordFormSaveCreate;

  /// No description provided for @vaccinationRecordFormSaveEdit.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get vaccinationRecordFormSaveEdit;

  /// No description provided for @vaccinationRecordFormSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando...'**
  String get vaccinationRecordFormSaving;

  /// No description provided for @vaccinationRecordSaveSuccess.
  ///
  /// In es, this message translates to:
  /// **'Registro guardado.'**
  String get vaccinationRecordSaveSuccess;

  /// No description provided for @vaccinationRecordUpdateSuccess.
  ///
  /// In es, this message translates to:
  /// **'Registro actualizado.'**
  String get vaccinationRecordUpdateSuccess;

  /// No description provided for @vaccinationRecordDeleteSuccess.
  ///
  /// In es, this message translates to:
  /// **'Registro eliminado.'**
  String get vaccinationRecordDeleteSuccess;

  /// No description provided for @vaccinationRecordSaveError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos guardar el registro. Inténtalo de nuevo.'**
  String get vaccinationRecordSaveError;

  /// No description provided for @vaccinationRecordDeleteError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos eliminar el registro. Inténtalo de nuevo.'**
  String get vaccinationRecordDeleteError;

  /// No description provided for @vaccinationRecordRestrictedTitle.
  ///
  /// In es, this message translates to:
  /// **'Registro nuevo no disponible'**
  String get vaccinationRecordRestrictedTitle;

  /// No description provided for @vaccinationRecordRestrictedBody.
  ///
  /// In es, this message translates to:
  /// **'El registro de nuevas dosis está disponible para niños y niñas de 0 a 59 meses. Los registros existentes se conservan y pueden editarse o eliminarse.'**
  String get vaccinationRecordRestrictedBody;

  /// No description provided for @vaccinationRecordDuplicateTitle.
  ///
  /// In es, this message translates to:
  /// **'Esta dosis ya tiene un registro'**
  String get vaccinationRecordDuplicateTitle;

  /// No description provided for @vaccinationRecordDuplicateBody.
  ///
  /// In es, this message translates to:
  /// **'Solo puede existir un registro por dosis y niño o niña. Puedes editar el registro existente.'**
  String get vaccinationRecordDuplicateBody;

  /// No description provided for @vaccinationRecordNotFoundTitle.
  ///
  /// In es, this message translates to:
  /// **'Registro no encontrado'**
  String get vaccinationRecordNotFoundTitle;

  /// No description provided for @vaccinationRecordNotFoundBody.
  ///
  /// In es, this message translates to:
  /// **'El registro solicitado no existe para el niño o la niña activa.'**
  String get vaccinationRecordNotFoundBody;

  /// No description provided for @vaccinationRecordDeleteConfirmTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar registro'**
  String get vaccinationRecordDeleteConfirmTitle;

  /// No description provided for @vaccinationRecordDeleteConfirmBody.
  ///
  /// In es, this message translates to:
  /// **'El registro se eliminará de este dispositivo y dejará de aparecer en el historial. Esta acción no se puede deshacer.'**
  String get vaccinationRecordDeleteConfirmBody;

  /// No description provided for @vaccinationRecordDeleteConfirmAction.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get vaccinationRecordDeleteConfirmAction;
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
