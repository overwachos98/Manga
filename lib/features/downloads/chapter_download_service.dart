import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/core_providers.dart';
import '../../data/providers/manga_provider.dart';
import '../../data/providers/manhwaweb/manhwaweb_provider.dart';

/// Thrown when Wi-Fi-only downloads are enabled and no Wi-Fi/Ethernet is active.
class WifiRequiredException implements Exception {
  const WifiRequiredException();

  @override
  String toString() =>
      'Solo por Wi-Fi está activado. Conéctate a Wi-Fi para descargar.';
}

/// Checks whether the device currently has a Wi-Fi (or Ethernet) connection.
Future<bool> defaultIsWifiConnected() async {
  const channel = MethodChannel('app.vineta.reader/network');
  try {
    final result = await channel.invokeMethod<bool>('isWifiConnected');
    return result ?? true;
  } on MissingPluginException {
    return true;
  } on PlatformException {
    return true;
  }
}

/// Minimal persistent offline chapter downloader reusing `CachedChapters` & `CachedPages`.
class ChapterDownloadService {
  ChapterDownloadService({
    required this._db,
    required this._providerForChapter,
    required this._mediaDio,
    Future<Directory> Function()? supportDirectoryProvider,
    Future<bool> Function()? isWifiConnected,
  }) : _supportDirectoryProvider =
           supportDirectoryProvider ?? getApplicationSupportDirectory,
       _isWifiConnected = isWifiConnected ?? defaultIsWifiConnected;

  final AppDatabase _db;
  final MangaProvider Function(String chapterId) _providerForChapter;
  final Dio _mediaDio;
  final Future<Directory> Function() _supportDirectoryProvider;
  final Future<bool> Function() _isWifiConnected;

  final Map<String, CancelToken> _activeTokens = {};

  bool isActive(String chapterId) => _activeTokens.containsKey(chapterId);

  Future<Directory> _ensureChapterDir(String chapterId) async {
    final root = await _supportDirectoryProvider();
    final offlineRoot = Directory(p.join(root.path, 'offline_chapters'));
    if (!await offlineRoot.exists()) {
      await offlineRoot.create(recursive: true);
    }
    final nomedia = File(p.join(offlineRoot.path, '.nomedia'));
    if (!await nomedia.exists()) {
      await nomedia.writeAsString('');
    }
    final safeKey = sha256.convert(utf8.encode(chapterId)).toString();
    final chapterDir = Directory(p.join(offlineRoot.path, safeKey));
    if (!await chapterDir.exists()) {
      await chapterDir.create(recursive: true);
    }
    return chapterDir;
  }

  String _extractExtension(String url) {
    final uri = Uri.tryParse(url);
    final ext = uri == null ? '' : p.extension(uri.path).toLowerCase();
    return switch (ext) {
      '.png' || '.jpg' || '.jpeg' || '.webp' || '.gif' => ext,
      _ => '.img',
    };
  }

  /// Downloads all pages of a single chapter persistently to app-private storage.
  ///
  /// Returns immediately if the chapter is already downloading.
  /// Throws [WifiRequiredException] if [wifiOnly] is true and not on Wi-Fi.
  Future<void> downloadChapter({
    required String chapterId,
    required String mangaId,
    required String quality,
    required bool wifiOnly,
  }) async {
    if (_activeTokens.containsKey(chapterId)) return;

    if (wifiOnly) {
      final onWifi = await _isWifiConnected();
      if (!onWifi) {
        throw const WifiRequiredException();
      }
    }

    final token = CancelToken();
    _activeTokens[chapterId] = token;
    final createdAt = DateTime.now().toUtc();

    await _db.upsertCachedChapter(
      CachedChaptersCompanion.insert(
        chapterId: chapterId,
        mangaId: mangaId,
        quality: Value(quality),
        status: const Value('downloading'),
        downloadedPages: const Value(0),
        totalPages: const Value(0),
        bytesSize: const Value(0),
        errorMessage: const Value(null),
        createdAt: createdAt,
        completedAt: const Value(null),
      ),
    );

    try {
      final provider = _providerForChapter(chapterId);
      final pages = await provider.getChapterPages(chapterId);
      if (token.isCancelled) return;

      final dataSaver = quality == 'data-saver';
      var urls = pages.urlsFor(dataSaver: dataSaver);
      if (urls.isEmpty && dataSaver) {
        urls = pages.urlsFor(dataSaver: false);
      }
      if (urls.isEmpty) {
        throw StateError('El capítulo no tiene páginas disponibles.');
      }

      final dir = await _ensureChapterDir(chapterId);
      var totalBytes = 0;

      await _db.upsertCachedChapter(
        CachedChaptersCompanion.insert(
          chapterId: chapterId,
          mangaId: mangaId,
          quality: Value(quality),
          status: const Value('downloading'),
          downloadedPages: const Value(0),
          totalPages: Value(urls.length),
          bytesSize: const Value(0),
          errorMessage: const Value(null),
          createdAt: createdAt,
          completedAt: const Value(null),
        ),
      );

      for (var i = 0; i < urls.length; i++) {
        if (token.isCancelled) return;

        final url = urls[i];
        final headers = ManhwaWebProvider.imageHeadersForUrl(url);
        final response = await _mediaDio.get<List<int>>(
          url,
          cancelToken: token,
          options: Options(
            responseType: ResponseType.bytes,
            headers: headers.isEmpty ? null : headers,
          ),
        );

        if (token.isCancelled) return;
        final bytes = response.data ?? const <int>[];
        if (bytes.isEmpty) {
          throw HttpException('Respuesta vacía en la página ${i + 1}.');
        }

        final fileName =
            'page_${i.toString().padLeft(4, '0')}${_extractExtension(url)}';
        final file = File(p.join(dir.path, fileName));
        await file.writeAsBytes(bytes, flush: true);
        if (token.isCancelled) {
          try {
            if (await file.exists()) await file.delete();
          } on Object {
            // Ignore cleanup failure after cancel.
          }
          return;
        }

        totalBytes += bytes.length;
        await _db.upsertCachedPage(
          CachedPagesCompanion.insert(
            chapterId: chapterId,
            pageIndex: i,
            fileName: fileName,
            localPath: file.path,
            bytesSize: Value(bytes.length),
          ),
        );
        await _db.upsertCachedChapter(
          CachedChaptersCompanion.insert(
            chapterId: chapterId,
            mangaId: mangaId,
            quality: Value(quality),
            status: const Value('downloading'),
            downloadedPages: Value(i + 1),
            totalPages: Value(urls.length),
            bytesSize: Value(totalBytes),
            errorMessage: const Value(null),
            createdAt: createdAt,
            completedAt: const Value(null),
          ),
        );
      }

      if (token.isCancelled) return;
      await _db.upsertCachedChapter(
        CachedChaptersCompanion.insert(
          chapterId: chapterId,
          mangaId: mangaId,
          quality: Value(quality),
          status: const Value('completed'),
          downloadedPages: Value(urls.length),
          totalPages: Value(urls.length),
          bytesSize: Value(totalBytes),
          errorMessage: const Value(null),
          createdAt: createdAt,
          completedAt: Value(DateTime.now().toUtc()),
        ),
      );
    } on DioException catch (err) {
      if (CancelToken.isCancel(err) || token.isCancelled) {
        return;
      }
      await _markFailed(
        chapterId: chapterId,
        mangaId: mangaId,
        quality: quality,
        createdAt: createdAt,
        message: err.message ?? 'Error de red al descargar.',
      );
    } on Object catch (err) {
      if (token.isCancelled) return;
      await _markFailed(
        chapterId: chapterId,
        mangaId: mangaId,
        quality: quality,
        createdAt: createdAt,
        message: err.toString(),
      );
    } finally {
      if (identical(_activeTokens[chapterId], token)) {
        _activeTokens.remove(chapterId);
      }
    }
  }

  Future<void> _markFailed({
    required String chapterId,
    required String mangaId,
    required String quality,
    required DateTime createdAt,
    required String message,
  }) async {
    final existing = await _db.getCachedPages(chapterId);
    var totalBytes = 0;
    for (final page in existing) {
      totalBytes += page.bytesSize;
    }
    await _db.upsertCachedChapter(
      CachedChaptersCompanion.insert(
        chapterId: chapterId,
        mangaId: mangaId,
        quality: Value(quality),
        status: const Value('failed'),
        downloadedPages: Value(existing.length),
        totalPages: Value(existing.length),
        bytesSize: Value(totalBytes),
        errorMessage: Value(message),
        createdAt: createdAt,
        completedAt: const Value(null),
      ),
    );
  }

  /// Cancels an active download and removes any partial files/rows.
  Future<void> cancelDownload(String chapterId) async {
    final token = _activeTokens.remove(chapterId);
    token?.cancel('canceled_by_user');
    await deleteDownload(chapterId);
  }

  /// Deletes persistent files and database rows for a downloaded chapter.
  Future<void> deleteDownload(String chapterId) async {
    final token = _activeTokens.remove(chapterId);
    token?.cancel('deleted_by_user');

    final pages = await _db.getCachedPages(chapterId);
    for (final page in pages) {
      try {
        final file = File(page.localPath);
        if (await file.exists()) await file.delete();
      } on Object {
        // Ignore missing/locked files.
      }
    }

    try {
      final root = await _supportDirectoryProvider();
      final safeKey = sha256.convert(utf8.encode(chapterId)).toString();
      final chapterDir = Directory(
        p.join(root.path, 'offline_chapters', safeKey),
      );
      if (await chapterDir.exists()) {
        await chapterDir.delete(recursive: true);
      }
    } on Object {
      // Ignore cleanup failures.
    }

    await _db.deleteCachedChapter(chapterId);
  }

  void dispose() {
    for (final token in _activeTokens.values) {
      token.cancel('service_disposed');
    }
    _activeTokens.clear();
  }
}

final isWifiConnectedProvider = Provider<Future<bool> Function()>(
  (ref) => defaultIsWifiConnected,
);

final chapterDownloadServiceProvider = Provider<ChapterDownloadService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final client = ref.watch(mangaDexHttpClientProvider);
  final wifiCheck = ref.watch(isWifiConnectedProvider);
  final service = ChapterDownloadService(
    db: db,
    providerForChapter: (chapterId) =>
        ref.read(mangaProviderForIdProvider(chapterId)),
    mediaDio: client.mediaDio,
    isWifiConnected: wifiCheck,
  );
  ref.onDispose(service.dispose);
  return service;
});
