import 'package:flutter/painting.dart';

/// Exact design tokens defined in PROJECT_PLAN.md (Viñeta Dark).
abstract final class AppColors {
  static const Color background = Color(0xFF0E0F12);
  static const Color surface = Color(0xFF17191F);
  static const Color border = Color(0xFF262933);
  static const Color textPrimary = Color(0xFFF1F2F4);
  static const Color textSecondary = Color(0xFF9BA1B0);
  static const Color accent = Color(0xFF4DA89B);

  // Subtle semantic derivations grounded in the dark palette.
  static const Color surfaceElevated = Color(0xFF1D2028);
  static const Color error = Color(0xFFE06C75);
  static const Color warning = Color(0xFFE5C07B);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double cardRadius = 12;
  static const double chipRadius = 8;
}

abstract final class ApiConstants {
  static const String mangaDexBaseUrl = 'https://api.mangadex.org';
  static const String mangaDexUploadsUrl = 'https://uploads.mangadex.org';
  static const String mangaDexReportUrl = 'https://api.mangadex.network/report';
  static const String mangaDexWebsiteUrl = 'https://mangadex.org';

  static const String appVersion = '1.0.0';
  static const String userAgent =
      'Vineta/$appVersion (Android; non-commercial manga reader; https://github.com/overwachos98/Manga)';

  // Conservative limits under MangaDex's documented ~5 req/s global and 40/min at-home caps.
  static const int globalMaxRequestsPerSecond = 3;
  static const int atHomeMaxRequestsPerMinute = 35;
  static const int maxOffsetPlusLimit = 10000;
  static const int defaultPageLimit = 24;

  static const Duration atHomeBaseUrlTtl = Duration(minutes: 12);
  static const Duration defaultConnectTimeout = Duration(seconds: 15);
  static const Duration defaultReceiveTimeout = Duration(seconds: 25);

  static const List<String> defaultChapterLanguages = ['es-la'];
  static const List<String> defaultContentRatings = ['safe', 'suggestive'];
  static const List<String> metadataLanguageFallback = ['es-la', 'es', 'en'];
}

abstract final class SettingsKeys {
  static const String defaultReaderMode = 'reader.default_mode';
  static const String defaultDirection = 'reader.default_direction';
  static const String imageQuality = 'reader.image_quality';
  static const String keepScreenAwake = 'reader.keep_screen_awake';
  static const String volumeKeysPaging = 'reader.volume_keys_paging';
  static const String chapterLanguages = 'content.chapter_languages';
  static const String contentRatings = 'content.ratings';
  static const String activeSourceId = 'content.active_source_id';
  static const String wifiOnlyDownloads = 'storage.wifi_only';
  static const String tempCacheLimitMb = 'storage.temp_cache_limit_mb';
  static const String homeViewMode = 'home.view_mode';
  static const String libraryViewMode = 'library.view_mode';
}
