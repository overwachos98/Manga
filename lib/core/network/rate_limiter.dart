import 'dart:async';
import 'dart:collection';

/// Lightweight token-bucket / sliding-window rate limiter for MangaDex compliance.
///
/// Enforces spacing so requests stay strictly below [maxRequests] per [window].
class SlidingWindowRateLimiter {
  SlidingWindowRateLimiter({
    required this.maxRequests,
    required this.window,
    DateTime Function()? now,
  }) : assert(maxRequests > 0),
       _now = now ?? DateTime.now;

  final int maxRequests;
  final Duration window;
  final DateTime Function() _now;

  final Queue<DateTime> _timestamps = Queue<DateTime>();
  Future<void> _serialChain = Future<void>.value();

  /// Waits until a request slot is available inside the current window.
  Future<void> acquire() {
    final completer = Completer<void>();
    _serialChain = _serialChain.then((_) async {
      await _waitForSlot();
      completer.complete();
    }).catchError((Object error, StackTrace stack) {
      completer.completeError(error, stack);
    });
    return completer.future;
  }

  Future<void> _waitForSlot() async {
    while (true) {
      final current = _now();
      _evictExpired(current);

      if (_timestamps.length < maxRequests) {
        _timestamps.addLast(current);
        return;
      }

      final earliest = _timestamps.first;
      final elapsed = current.difference(earliest);
      final wait = window - elapsed;
      if (wait > Duration.zero) {
        await Future<void>.delayed(wait);
      } else {
        _timestamps.removeFirst();
      }
    }
  }

  void _evictExpired(DateTime current) {
    while (_timestamps.isNotEmpty &&
        current.difference(_timestamps.first) >= window) {
      _timestamps.removeFirst();
    }
  }
}
