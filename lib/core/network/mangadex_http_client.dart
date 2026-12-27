import 'package:dio/dio.dart';

import '../constants/app_constants.dart';
import 'app_exception.dart';
import 'rate_limiter.dart';

/// Builds and configures isolated Dio clients for MangaDex API & media delivery.
///
/// Enforces:
/// - Non-spoofed `User-Agent` header on every request.
/// - No `Via` header and no auth headers on media/At-Home requests.
/// - Conservative sliding-window rate limits (`<= 3 req/s` global, `<= 35/min` at-home).
/// - `429` (`X-RateLimit-Retry-After`) and `403` cooldown detection.
class MangaDexHttpClient {
  MangaDexHttpClient({
    Dio? apiDio,
    Dio? mediaDio,
    Dio? reportDio,
    SlidingWindowRateLimiter? globalLimiter,
    SlidingWindowRateLimiter? atHomeLimiter,
  }) : globalLimiter =
           globalLimiter ??
           SlidingWindowRateLimiter(
             maxRequests: ApiConstants.globalMaxRequestsPerSecond,
             window: const Duration(seconds: 1),
           ),
       atHomeLimiter =
           atHomeLimiter ??
           SlidingWindowRateLimiter(
             maxRequests: ApiConstants.atHomeMaxRequestsPerMinute,
             window: const Duration(minutes: 1),
           ),
       apiDio =
           apiDio ?? _createBaseDio(baseUrl: ApiConstants.mangaDexBaseUrl),
       mediaDio = mediaDio ?? _createBaseDio(),
       reportDio =
           reportDio ??
           _createBaseDio(
             baseUrl: ApiConstants.mangaDexReportUrl,
             contentType: Headers.jsonContentType,
           ) {
    this.apiDio.interceptors.add(
      _MangaDexComplianceInterceptor(
        globalLimiter: this.globalLimiter,
        atHomeLimiter: this.atHomeLimiter,
      ),
    );
    this.mediaDio.interceptors.add(_MediaHeadersInterceptor());
  }

  final Dio apiDio;
  final Dio mediaDio;
  final Dio reportDio;
  final SlidingWindowRateLimiter globalLimiter;
  final SlidingWindowRateLimiter atHomeLimiter;

  static Dio _createBaseDio({String? baseUrl, String? contentType}) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl ?? '',
        connectTimeout: ApiConstants.defaultConnectTimeout,
        receiveTimeout: ApiConstants.defaultReceiveTimeout,
        contentType: contentType,
        headers: const <String, Object>{
          'User-Agent': ApiConstants.userAgent,
          'Accept': 'application/json',
        },
        validateStatus: (status) => status != null && status >= 200 && status < 400,
      ),
    );
  }

  /// Sends a MangaDex@Home health report for non-`mangadex.org` image hosts.
  Future<void> reportAtHomeResult({
    required String url,
    required bool success,
    required bool cached,
    required int bytes,
    required int durationMs,
  }) async {
    if (url.contains('mangadex.org')) return;
    try {
      await reportDio.post<void>(
        '',
        data: <String, Object>{
          'url': url,
          'success': success,
          'cached': cached,
          'bytes': bytes,
          'duration': durationMs,
        },
        options: Options(contentType: 'application/json'),
      );
    } on Object {
      // Best-effort telemetry required by MangaDex@Home; never block reading UX.
    }
  }

  void dispose() {
    apiDio.close();
    mediaDio.close();
    reportDio.close();
  }
}

class _MangaDexComplianceInterceptor extends Interceptor {
  _MangaDexComplianceInterceptor({
    required this.globalLimiter,
    required this.atHomeLimiter,
  });

  final SlidingWindowRateLimiter globalLimiter;
  final SlidingWindowRateLimiter atHomeLimiter;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Reject plain HTTP to comply with MangaDex TLS requirements.
    if (options.uri.scheme != 'https') {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const ApiException('Only HTTPS requests are permitted.'),
        ),
      );
      return;
    }

    options.headers['User-Agent'] = ApiConstants.userAgent;
    options.headers.remove('Via');

    await globalLimiter.acquire();
    if (options.path.contains('/at-home/server/')) {
      await atHomeLimiter.acquire();
    }

    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    final mapped = switch (status) {
      429 => RateLimitException(
        'MangaDex rate limit exceeded (HTTP 429).',
        retryAfter: _parseRetryAfter(err.response?.headers),
        cause: err,
      ),
      403 => ForbiddenCooldownException(
        'MangaDex returned HTTP 403. Stopping retries to respect cooldown.',
        cause: err,
      ),
      _ when err.type == DioExceptionType.connectionError ||
              err.type == DioExceptionType.connectionTimeout ||
              err.type == DioExceptionType.receiveTimeout =>
        NetworkException('Network error contacting MangaDex.', cause: err),
      _ => ApiException(
        err.message ?? 'MangaDex API error.',
        statusCode: status,
        cause: err,
      ),
    };

    handler.next(err.copyWith(error: mapped));
  }

  DateTime? _parseRetryAfter(Headers? headers) {
    final raw = headers?.value('X-RateLimit-Retry-After');
    final unixSeconds = raw == null ? null : int.tryParse(raw);
    if (unixSeconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      unixSeconds * 1000,
      isUtc: true,
    );
  }
}

class _MediaHeadersInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['User-Agent'] = ApiConstants.userAgent;
    // Security rule: never leak Authorization or Via headers to At-Home volunteer nodes.
    options.headers.remove('Authorization');
    options.headers.remove('Via');
    handler.next(options);
  }
}
