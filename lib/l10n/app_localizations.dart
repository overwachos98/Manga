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
/// import 'l10n/app_localizations.dart';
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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('es', '419'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In es, this message translates to:
  /// **'Viñeta'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navHome;

  /// No description provided for @navExplore.
  ///
  /// In es, this message translates to:
  /// **'Explorar'**
  String get navExplore;

  /// No description provided for @navLibrary.
  ///
  /// In es, this message translates to:
  /// **'Biblioteca'**
  String get navLibrary;

  /// No description provided for @navSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get navSettings;

  /// No description provided for @homeTitle.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get homeTitle;

  /// No description provided for @homeContinueReading.
  ///
  /// In es, this message translates to:
  /// **'Continuar leyendo'**
  String get homeContinueReading;

  /// No description provided for @homeRecentUpdates.
  ///
  /// In es, this message translates to:
  /// **'Actualizados recientemente'**
  String get homeRecentUpdates;

  /// No description provided for @homePopular.
  ///
  /// In es, this message translates to:
  /// **'Populares'**
  String get homePopular;

  /// No description provided for @homeNewTitles.
  ///
  /// In es, this message translates to:
  /// **'Recién agregados'**
  String get homeNewTitles;

  /// No description provided for @homeHistoryTooltip.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get homeHistoryTooltip;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu lectura empieza aquí'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptySubtitle.
  ///
  /// In es, this message translates to:
  /// **'El catálogo de MangaDex se conectará en la Fase 3.'**
  String get homeEmptySubtitle;

  /// No description provided for @exploreTitle.
  ///
  /// In es, this message translates to:
  /// **'Explorar'**
  String get exploreTitle;

  /// No description provided for @exploreSearchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar manga por título...'**
  String get exploreSearchHint;

  /// No description provided for @exploreFilters.
  ///
  /// In es, this message translates to:
  /// **'Filtros'**
  String get exploreFilters;

  /// No description provided for @exploreEmptySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Busca y filtra por género, estado, clasificación e idioma en la Fase 3.'**
  String get exploreEmptySubtitle;

  /// No description provided for @mangaDetailsTitle.
  ///
  /// In es, this message translates to:
  /// **'Detalles'**
  String get mangaDetailsTitle;

  /// No description provided for @mangaDetailsAttribution.
  ///
  /// In es, this message translates to:
  /// **'Fuente: MangaDex · Respeta a los grupos de traducción'**
  String get mangaDetailsAttribution;

  /// No description provided for @mangaDetailsChapters.
  ///
  /// In es, this message translates to:
  /// **'Capítulos'**
  String get mangaDetailsChapters;

  /// No description provided for @mangaDetailsStartReading.
  ///
  /// In es, this message translates to:
  /// **'Comenzar a leer'**
  String get mangaDetailsStartReading;

  /// No description provided for @mangaDetailsResume.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get mangaDetailsResume;

  /// No description provided for @mangaDetailsPlaceholder.
  ///
  /// In es, this message translates to:
  /// **'Detalles, sinopsis, atribución y capítulos se conectarán en la Fase 3.'**
  String get mangaDetailsPlaceholder;

  /// No description provided for @readerTitle.
  ///
  /// In es, this message translates to:
  /// **'Lector'**
  String get readerTitle;

  /// No description provided for @readerModeVertical.
  ///
  /// In es, this message translates to:
  /// **'Vertical'**
  String get readerModeVertical;

  /// No description provided for @readerModePaginated.
  ///
  /// In es, this message translates to:
  /// **'Paginado'**
  String get readerModePaginated;

  /// No description provided for @readerDirectionRtl.
  ///
  /// In es, this message translates to:
  /// **'Derecha a izquierda (RTL)'**
  String get readerDirectionRtl;

  /// No description provided for @readerDirectionLtr.
  ///
  /// In es, this message translates to:
  /// **'Izquierda a derecha (LTR)'**
  String get readerDirectionLtr;

  /// No description provided for @readerPlaceholder.
  ///
  /// In es, this message translates to:
  /// **'Motor de lectura vertical/paginado, RTL/LTR y progreso se conectarán en la Fase 4.'**
  String get readerPlaceholder;

  /// No description provided for @libraryTitle.
  ///
  /// In es, this message translates to:
  /// **'Biblioteca'**
  String get libraryTitle;

  /// No description provided for @libraryTabAll.
  ///
  /// In es, this message translates to:
  /// **'Todo'**
  String get libraryTabAll;

  /// No description provided for @libraryTabFavorites.
  ///
  /// In es, this message translates to:
  /// **'Favoritos'**
  String get libraryTabFavorites;

  /// No description provided for @libraryStatusReading.
  ///
  /// In es, this message translates to:
  /// **'Leyendo'**
  String get libraryStatusReading;

  /// No description provided for @libraryStatusPlanToRead.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get libraryStatusPlanToRead;

  /// No description provided for @libraryStatusCompleted.
  ///
  /// In es, this message translates to:
  /// **'Completado'**
  String get libraryStatusCompleted;

  /// No description provided for @libraryStatusOnHold.
  ///
  /// In es, this message translates to:
  /// **'En pausa'**
  String get libraryStatusOnHold;

  /// No description provided for @libraryStatusDropped.
  ///
  /// In es, this message translates to:
  /// **'Abandonado'**
  String get libraryStatusDropped;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu biblioteca está vacía'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Agrega títulos desde Explorar o Detalles para seguir tu progreso.'**
  String get libraryEmptySubtitle;

  /// No description provided for @favoritesTitle.
  ///
  /// In es, this message translates to:
  /// **'Favoritos'**
  String get favoritesTitle;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin favoritos aún'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Marca tus manga preferidos para encontrarlos rápido.'**
  String get favoritesEmptySubtitle;

  /// No description provided for @historyTitle.
  ///
  /// In es, this message translates to:
  /// **'Historial'**
  String get historyTitle;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin historial de lectura'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Los capítulos que abras aparecerán aquí ordenados por fecha.'**
  String get historyEmptySubtitle;

  /// No description provided for @historyClear.
  ///
  /// In es, this message translates to:
  /// **'Limpiar'**
  String get historyClear;

  /// No description provided for @downloadsTitle.
  ///
  /// In es, this message translates to:
  /// **'Caché sin conexión'**
  String get downloadsTitle;

  /// No description provided for @downloadsEmptyTitle.
  ///
  /// In es, this message translates to:
  /// **'Sin capítulos descargados'**
  String get downloadsEmptyTitle;

  /// No description provided for @downloadsEmptySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Los capítulos guardados se almacenan solo dentro de la app.'**
  String get downloadsEmptySubtitle;

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsTitle;

  /// No description provided for @settingsSectionReader.
  ///
  /// In es, this message translates to:
  /// **'Lector'**
  String get settingsSectionReader;

  /// No description provided for @settingsDefaultMode.
  ///
  /// In es, this message translates to:
  /// **'Modo predeterminado'**
  String get settingsDefaultMode;

  /// No description provided for @settingsDefaultDirection.
  ///
  /// In es, this message translates to:
  /// **'Dirección predeterminada'**
  String get settingsDefaultDirection;

  /// No description provided for @settingsImageQuality.
  ///
  /// In es, this message translates to:
  /// **'Calidad de imagen'**
  String get settingsImageQuality;

  /// No description provided for @settingsQualityData.
  ///
  /// In es, this message translates to:
  /// **'Original (data)'**
  String get settingsQualityData;

  /// No description provided for @settingsQualityDataSaver.
  ///
  /// In es, this message translates to:
  /// **'Ahorro de datos (data-saver)'**
  String get settingsQualityDataSaver;

  /// No description provided for @settingsSectionContent.
  ///
  /// In es, this message translates to:
  /// **'Contenido e idioma'**
  String get settingsSectionContent;

  /// No description provided for @settingsChapterLanguages.
  ///
  /// In es, this message translates to:
  /// **'Idiomas de capítulos'**
  String get settingsChapterLanguages;

  /// No description provided for @settingsContentRatings.
  ///
  /// In es, this message translates to:
  /// **'Clasificación de contenido'**
  String get settingsContentRatings;

  /// No description provided for @settingsSectionStorage.
  ///
  /// In es, this message translates to:
  /// **'Caché y descargas'**
  String get settingsSectionStorage;

  /// No description provided for @settingsWifiOnly.
  ///
  /// In es, this message translates to:
  /// **'Descargar solo por Wi-Fi'**
  String get settingsWifiOnly;

  /// No description provided for @settingsCacheLimit.
  ///
  /// In es, this message translates to:
  /// **'Límite de caché temporal'**
  String get settingsCacheLimit;

  /// No description provided for @settingsClearCache.
  ///
  /// In es, this message translates to:
  /// **'Limpiar caché temporal'**
  String get settingsClearCache;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In es, this message translates to:
  /// **'Información'**
  String get settingsSectionAbout;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In es, this message translates to:
  /// **'Acerca de Viñeta'**
  String get settingsAboutTitle;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Atribución de MangaDex, licencias y privacidad'**
  String get settingsAboutSubtitle;

  /// No description provided for @aboutTitle.
  ///
  /// In es, this message translates to:
  /// **'Acerca de Viñeta'**
  String get aboutTitle;

  /// No description provided for @aboutDescription.
  ///
  /// In es, this message translates to:
  /// **'Viñeta es un lector de manga minimalista sin cuentas, sin anuncios y sin backend propio.'**
  String get aboutDescription;

  /// No description provided for @aboutAttributionTitle.
  ///
  /// In es, this message translates to:
  /// **'Atribución y derechos de autor'**
  String get aboutAttributionTitle;

  /// No description provided for @aboutAttributionBody.
  ///
  /// In es, this message translates to:
  /// **'Los metadatos y capítulos provienen de la API pública de MangaDex y sus grupos de traducción. Viñeta respeta los enlaces externos y no redistribuye archivos fuera del almacenamiento privado de la app.'**
  String get aboutAttributionBody;

  /// No description provided for @aboutPrivacyTitle.
  ///
  /// In es, this message translates to:
  /// **'Privacidad'**
  String get aboutPrivacyTitle;

  /// No description provided for @aboutPrivacyBody.
  ///
  /// In es, this message translates to:
  /// **'Todos tus datos (biblioteca, favoritos, historial, progreso y ajustes) se guardan únicamente en tu dispositivo.'**
  String get aboutPrivacyBody;

  /// No description provided for @commonRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get commonSave;

  /// No description provided for @errorGeneric.
  ///
  /// In es, this message translates to:
  /// **'Ocurrió un error inesperado.'**
  String get errorGeneric;

  /// No description provided for @errorRateLimited.
  ///
  /// In es, this message translates to:
  /// **'Demasiadas solicitudes a MangaDex. Intenta de nuevo en unos segundos.'**
  String get errorRateLimited;

  /// No description provided for @errorForbiddenCooldown.
  ///
  /// In es, this message translates to:
  /// **'Acceso temporalmente limitado por MangaDex. Pausa las solicitudes e intenta más tarde.'**
  String get errorForbiddenCooldown;

  /// No description provided for @errorNetwork.
  ///
  /// In es, this message translates to:
  /// **'Sin conexión o error de red. Revisa tu internet.'**
  String get errorNetwork;

  /// No description provided for @phaseBadge.
  ///
  /// In es, this message translates to:
  /// **'Base Fase 2'**
  String get phaseBadge;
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
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'es':
      {
        switch (locale.countryCode) {
          case '419':
            return AppLocalizationsEs419();
        }
        break;
      }
  }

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
