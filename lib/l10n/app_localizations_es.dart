// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Viñeta';

  @override
  String get navHome => 'Inicio';

  @override
  String get navExplore => 'Explorar';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get homeTitle => 'Inicio';

  @override
  String get homeContinueReading => 'Continuar leyendo';

  @override
  String get homeRecentUpdates => 'Actualizados recientemente';

  @override
  String get homePopular => 'Populares';

  @override
  String get homeNewTitles => 'Recién agregados';

  @override
  String get homeHistoryTooltip => 'Historial';

  @override
  String get homeEmptyTitle => 'Tu lectura empieza aquí';

  @override
  String get homeEmptySubtitle =>
      'El catálogo de MangaDex se conectará en la Fase 3.';

  @override
  String get exploreTitle => 'Explorar';

  @override
  String get exploreSearchHint => 'Buscar manga por título...';

  @override
  String get exploreFilters => 'Filtros';

  @override
  String get exploreEmptySubtitle =>
      'Busca y filtra por género, estado, clasificación e idioma en la Fase 3.';

  @override
  String get mangaDetailsTitle => 'Detalles';

  @override
  String get mangaDetailsAttribution =>
      'Fuente: MangaDex · Respeta a los grupos de traducción';

  @override
  String get mangaDetailsChapters => 'Capítulos';

  @override
  String get mangaDetailsStartReading => 'Comenzar a leer';

  @override
  String get mangaDetailsResume => 'Continuar';

  @override
  String get mangaDetailsPlaceholder =>
      'Detalles, sinopsis, atribución y capítulos se conectarán en la Fase 3.';

  @override
  String get readerTitle => 'Lector';

  @override
  String get readerModeVertical => 'Vertical';

  @override
  String get readerModePaginated => 'Paginado';

  @override
  String get readerDirectionRtl => 'Derecha a izquierda (RTL)';

  @override
  String get readerDirectionLtr => 'Izquierda a derecha (LTR)';

  @override
  String get readerPlaceholder =>
      'Motor de lectura vertical/paginado, RTL/LTR y progreso se conectarán en la Fase 4.';

  @override
  String get libraryTitle => 'Biblioteca';

  @override
  String get libraryTabAll => 'Todo';

  @override
  String get libraryTabFavorites => 'Favoritos';

  @override
  String get libraryStatusReading => 'Leyendo';

  @override
  String get libraryStatusPlanToRead => 'Pendiente';

  @override
  String get libraryStatusCompleted => 'Completado';

  @override
  String get libraryStatusOnHold => 'En pausa';

  @override
  String get libraryStatusDropped => 'Abandonado';

  @override
  String get libraryEmptyTitle => 'Tu biblioteca está vacía';

  @override
  String get libraryEmptySubtitle =>
      'Agrega títulos desde Explorar o Detalles para seguir tu progreso.';

  @override
  String get favoritesTitle => 'Favoritos';

  @override
  String get favoritesEmptyTitle => 'Sin favoritos aún';

  @override
  String get favoritesEmptySubtitle =>
      'Marca tus manga preferidos para encontrarlos rápido.';

  @override
  String get historyTitle => 'Historial';

  @override
  String get historyEmptyTitle => 'Sin historial de lectura';

  @override
  String get historyEmptySubtitle =>
      'Los capítulos que abras aparecerán aquí ordenados por fecha.';

  @override
  String get historyClear => 'Limpiar';

  @override
  String get downloadsTitle => 'Caché sin conexión';

  @override
  String get downloadsEmptyTitle => 'Sin capítulos descargados';

  @override
  String get downloadsEmptySubtitle =>
      'Los capítulos guardados se almacenan solo dentro de la app.';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsSectionReader => 'Lector';

  @override
  String get settingsDefaultMode => 'Modo predeterminado';

  @override
  String get settingsDefaultDirection => 'Dirección predeterminada';

  @override
  String get settingsImageQuality => 'Calidad de imagen';

  @override
  String get settingsQualityData => 'Original (data)';

  @override
  String get settingsQualityDataSaver => 'Ahorro de datos (data-saver)';

  @override
  String get settingsSectionContent => 'Contenido e idioma';

  @override
  String get settingsChapterLanguages => 'Idiomas de capítulos';

  @override
  String get settingsContentRatings => 'Clasificación de contenido';

  @override
  String get settingsSectionStorage => 'Caché y descargas';

  @override
  String get settingsWifiOnly => 'Descargar solo por Wi-Fi';

  @override
  String get settingsCacheLimit => 'Límite de caché temporal';

  @override
  String get settingsClearCache => 'Limpiar caché temporal';

  @override
  String get settingsSectionAbout => 'Información';

  @override
  String get settingsAboutTitle => 'Acerca de Viñeta';

  @override
  String get settingsAboutSubtitle =>
      'Atribución de MangaDex, licencias y privacidad';

  @override
  String get aboutTitle => 'Acerca de Viñeta';

  @override
  String get aboutDescription =>
      'Viñeta es un lector de manga minimalista sin cuentas, sin anuncios y sin backend propio.';

  @override
  String get aboutAttributionTitle => 'Atribución y derechos de autor';

  @override
  String get aboutAttributionBody =>
      'Los metadatos y capítulos provienen de la API pública de MangaDex y sus grupos de traducción. Viñeta respeta los enlaces externos y no redistribuye archivos fuera del almacenamiento privado de la app.';

  @override
  String get aboutPrivacyTitle => 'Privacidad';

  @override
  String get aboutPrivacyBody =>
      'Todos tus datos (biblioteca, favoritos, historial, progreso y ajustes) se guardan únicamente en tu dispositivo.';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get errorGeneric => 'Ocurrió un error inesperado.';

  @override
  String get errorRateLimited =>
      'Demasiadas solicitudes a MangaDex. Intenta de nuevo en unos segundos.';

  @override
  String get errorForbiddenCooldown =>
      'Acceso temporalmente limitado por MangaDex. Pausa las solicitudes e intenta más tarde.';

  @override
  String get errorNetwork => 'Sin conexión o error de red. Revisa tu internet.';

  @override
  String get phaseBadge => 'Base Fase 2';
}

/// The translations for Spanish Castilian, as used in Latin America and the Caribbean (`es_419`).
class AppLocalizationsEs419 extends AppLocalizationsEs {
  AppLocalizationsEs419() : super('es_419');

  @override
  String get appTitle => 'Viñeta';

  @override
  String get navHome => 'Inicio';

  @override
  String get navExplore => 'Explorar';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get homeTitle => 'Inicio';

  @override
  String get homeContinueReading => 'Continuar leyendo';

  @override
  String get homeRecentUpdates => 'Actualizados recientemente';

  @override
  String get homePopular => 'Populares';

  @override
  String get homeNewTitles => 'Recién agregados';

  @override
  String get homeHistoryTooltip => 'Historial';

  @override
  String get homeEmptyTitle => 'Tu lectura empieza aquí';

  @override
  String get homeEmptySubtitle =>
      'El catálogo de MangaDex se conectará en la Fase 3.';

  @override
  String get exploreTitle => 'Explorar';

  @override
  String get exploreSearchHint => 'Buscar manga por título...';

  @override
  String get exploreFilters => 'Filtros';

  @override
  String get exploreEmptySubtitle =>
      'Busca y filtra por género, estado, clasificación e idioma en la Fase 3.';

  @override
  String get mangaDetailsTitle => 'Detalles';

  @override
  String get mangaDetailsAttribution =>
      'Fuente: MangaDex · Respeta a los grupos de traducción';

  @override
  String get mangaDetailsChapters => 'Capítulos';

  @override
  String get mangaDetailsStartReading => 'Comenzar a leer';

  @override
  String get mangaDetailsResume => 'Continuar';

  @override
  String get mangaDetailsPlaceholder =>
      'Detalles, sinopsis, atribución y capítulos se conectarán en la Fase 3.';

  @override
  String get readerTitle => 'Lector';

  @override
  String get readerModeVertical => 'Vertical';

  @override
  String get readerModePaginated => 'Paginado';

  @override
  String get readerDirectionRtl => 'Derecha a izquierda (RTL)';

  @override
  String get readerDirectionLtr => 'Izquierda a derecha (LTR)';

  @override
  String get readerPlaceholder =>
      'Motor de lectura vertical/paginado, RTL/LTR y progreso se conectarán en la Fase 4.';

  @override
  String get libraryTitle => 'Biblioteca';

  @override
  String get libraryTabAll => 'Todo';

  @override
  String get libraryTabFavorites => 'Favoritos';

  @override
  String get libraryStatusReading => 'Leyendo';

  @override
  String get libraryStatusPlanToRead => 'Pendiente';

  @override
  String get libraryStatusCompleted => 'Completado';

  @override
  String get libraryStatusOnHold => 'En pausa';

  @override
  String get libraryStatusDropped => 'Abandonado';

  @override
  String get libraryEmptyTitle => 'Tu biblioteca está vacía';

  @override
  String get libraryEmptySubtitle =>
      'Agrega títulos desde Explorar o Detalles para seguir tu progreso.';

  @override
  String get favoritesTitle => 'Favoritos';

  @override
  String get favoritesEmptyTitle => 'Sin favoritos aún';

  @override
  String get favoritesEmptySubtitle =>
      'Marca tus manga preferidos para encontrarlos rápido.';

  @override
  String get historyTitle => 'Historial';

  @override
  String get historyEmptyTitle => 'Sin historial de lectura';

  @override
  String get historyEmptySubtitle =>
      'Los capítulos que abras aparecerán aquí ordenados por fecha.';

  @override
  String get historyClear => 'Limpiar';

  @override
  String get downloadsTitle => 'Caché sin conexión';

  @override
  String get downloadsEmptyTitle => 'Sin capítulos descargados';

  @override
  String get downloadsEmptySubtitle =>
      'Los capítulos guardados se almacenan solo dentro de la app.';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsSectionReader => 'Lector';

  @override
  String get settingsDefaultMode => 'Modo predeterminado';

  @override
  String get settingsDefaultDirection => 'Dirección predeterminada';

  @override
  String get settingsImageQuality => 'Calidad de imagen';

  @override
  String get settingsQualityData => 'Original (data)';

  @override
  String get settingsQualityDataSaver => 'Ahorro de datos (data-saver)';

  @override
  String get settingsSectionContent => 'Contenido e idioma';

  @override
  String get settingsChapterLanguages => 'Idiomas de capítulos';

  @override
  String get settingsContentRatings => 'Clasificación de contenido';

  @override
  String get settingsSectionStorage => 'Caché y descargas';

  @override
  String get settingsWifiOnly => 'Descargar solo por Wi-Fi';

  @override
  String get settingsCacheLimit => 'Límite de caché temporal';

  @override
  String get settingsClearCache => 'Limpiar caché temporal';

  @override
  String get settingsSectionAbout => 'Información';

  @override
  String get settingsAboutTitle => 'Acerca de Viñeta';

  @override
  String get settingsAboutSubtitle =>
      'Atribución de MangaDex, licencias y privacidad';

  @override
  String get aboutTitle => 'Acerca de Viñeta';

  @override
  String get aboutDescription =>
      'Viñeta es un lector de manga minimalista sin cuentas, sin anuncios y sin backend propio.';

  @override
  String get aboutAttributionTitle => 'Atribución y derechos de autor';

  @override
  String get aboutAttributionBody =>
      'Los metadatos y capítulos provienen de la API pública de MangaDex y sus grupos de traducción. Viñeta respeta los enlaces externos y no redistribuye archivos fuera del almacenamiento privado de la app.';

  @override
  String get aboutPrivacyTitle => 'Privacidad';

  @override
  String get aboutPrivacyBody =>
      'Todos tus datos (biblioteca, favoritos, historial, progreso y ajustes) se guardan únicamente en tu dispositivo.';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get errorGeneric => 'Ocurrió un error inesperado.';

  @override
  String get errorRateLimited =>
      'Demasiadas solicitudes a MangaDex. Intenta de nuevo en unos segundos.';

  @override
  String get errorForbiddenCooldown =>
      'Acceso temporalmente limitado por MangaDex. Pausa las solicitudes e intenta más tarde.';

  @override
  String get errorNetwork => 'Sin conexión o error de red. Revisa tu internet.';

  @override
  String get phaseBadge => 'Base Fase 2';
}
