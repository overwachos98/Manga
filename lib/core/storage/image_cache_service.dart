import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../network/mangadex_http_client.dart';

/// App-private temporary image cache with LRU eviction and MangaDex@Home reporting.
///
/// Images are stored under `<appCacheDir>/img_cache/` with a `.nomedia` marker
/// so Android media scanners never index copyrighted manga pages into galleries.
class ImageCacheService {
  ImageCacheService(
    this._httpClient, {
    Future<Directory> Function()? cacheDirectoryProvider,
    this.maxCacheBytes = 500 * 1024 * 1024,
  }) : _cacheDirectoryProvider = cacheDirectoryProvider ?? getTemporaryDirectory;

  final MangaDexHttpClient _httpClient;
  final Future<Directory> Function() _cacheDirectoryProvider;
  int maxCacheBytes;

  Directory? _cacheDir;

  Future<Directory> _ensureDir() async {
    final existing = _cacheDir;
    if (existing != null && await existing.exists()) return existing;
    final root = await _cacheDirectoryProvider();
    final dir = Directory(p.join(root.path, 'img_cache'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final nomedia = File(p.join(dir.path, '.nomedia'));
    if (!await nomedia.exists()) {
      await nomedia.writeAsString('');
    }
    _cacheDir = dir;
    return dir;
  }

  File _fileFor(Directory dir, String url) {
    final hash = sha256.convert(utf8.encode(url)).toString();
    final ext = _extractExtension(url);
    return File(p.join(dir.path, '$hash$ext'));
  }

  String _extractExtension(String url) {
    final uri = Uri.tryParse(url);
    final ext = uri == null ? '' : p.extension(uri.path).toLowerCase();
    return switch (ext) {
      '.png' || '.jpg' || '.jpeg' || '.webp' || '.gif' => ext,
      _ => '.img',
    };
  }

  /// Reads image bytes from [localPath] if provided, else temp cache, else network.
  Future<List<int>> getImageBytes(
    String url, {
    String? offlineLocalPath,
    bool forceNetwork = false,
    bool reportAtHome = true,
    Map<String, String>? headers,
  }) async {
    if (offlineLocalPath != null && offlineLocalPath.isNotEmpty) {
      final offlineFile = File(offlineLocalPath);
      if (await offlineFile.exists()) {
        return offlineFile.readAsBytes();
      }
    }

    final dir = await _ensureDir();
    final file = _fileFor(dir, url);

    if (!forceNetwork && await file.exists()) {
      try {
        await file.setLastModified(DateTime.now().toUtc());
      } on Object {
        // Ignore mtime failure on restricted filesystems.
      }
      return file.readAsBytes();
    }

    final stopwatch = Stopwatch()..start();
    try {
      final response = await _httpClient.mediaDio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          headers: headers,
        ),
      );
      stopwatch.stop();
      final bytes = response.data ?? const <int>[];
      final xCache = response.headers.value('X-Cache') ?? '';
      final isCacheHit = xCache.toUpperCase().startsWith('HIT');

      if (reportAtHome) {
        unawaited(
          _httpClient.reportAtHomeResult(
            url: url,
            success: bytes.isNotEmpty,
            cached: isCacheHit,
            bytes: bytes.length,
            durationMs: stopwatch.elapsedMilliseconds,
          ),
        );
      }

      if (bytes.isEmpty) {
        throw const HttpException('Empty image response.');
      }

      await file.writeAsBytes(bytes, flush: true);
      unawaited(evictIfNeeded());
      return bytes;
    } on DioException catch (err) {
      stopwatch.stop();
      final data = err.response?.data;
      final byteCount = data is List<int> ? data.length : 0;
      if (reportAtHome) {
        unawaited(
          _httpClient.reportAtHomeResult(
            url: url,
            success: false,
            cached: false,
            bytes: byteCount,
            durationMs: stopwatch.elapsedMilliseconds,
          ),
        );
      }
      rethrow;
    }
  }

  /// Calculates total bytes used by the temporary image cache.
  Future<int> getCacheSizeBytes() async {
    final dir = await _ensureDir();
    var total = 0;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && p.basename(entity.path) != '.nomedia') {
        total += await entity.length();
      }
    }
    return total;
  }

  /// Evicts least-recently-used files when total size exceeds [maxCacheBytes].
  Future<void> evictIfNeeded() async {
    if (maxCacheBytes <= 0) return;
    final dir = await _ensureDir();
    final entries = <({File file, int size, DateTime modified})>[];
    var total = 0;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && p.basename(entity.path) != '.nomedia') {
        final stat = await entity.stat();
        entries.add((file: entity, size: stat.size, modified: stat.modified));
        total += stat.size;
      }
    }
    if (total <= maxCacheBytes) return;

    entries.sort((a, b) => a.modified.compareTo(b.modified));
    for (final entry in entries) {
      if (total <= maxCacheBytes) break;
      try {
        await entry.file.delete();
        total -= entry.size;
      } on Object {
        // Skip locked/missing files safely.
      }
    }
  }

  /// Removes all temporarily cached images while keeping `.nomedia`.
  Future<void> clearCache() async {
    final dir = await _ensureDir();
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && p.basename(entity.path) != '.nomedia') {
        try {
          await entity.delete();
        } on Object {
          // Ignore races during cleanup.
        }
      }
    }
  }
}

/// Formats bytes into a readable MB/GB string for es-419 UI.
String formatStorageBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
  final mb = kb / 1024;
  if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
  final gb = mb / 1024;
  return '${gb.toStringAsFixed(2)} GB';
}
