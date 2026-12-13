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
