import 'dart:async';

import 'package:flutter/foundation.dart';

/// What the status banner should say.
enum BackendNotice { none, unavailable, recovered }

enum _Health { unknown, ok, degraded }

/// Polls `GET /health/dependencies` and tells the UI when the backend is degraded and when it is back.
///
/// Polling runs for as long as the app is open. The endpoint is public and cheap, and the web build has no
/// lifecycle hook that pauses it in the background, so the service keeps the schedule simple: 15 s while
/// the last answer was not `ok` (or the backend was unreachable), 60 s once it is `ok`.
class BackendStatusService extends ChangeNotifier {
  BackendStatusService({required this._fetch});

  static const healthyInterval = Duration(seconds: 60);
  static const degradedInterval = Duration(seconds: 15);

  final Future<Object?> Function() _fetch;
  Timer? _timer;
  bool _disposed = false;

  _Health _health = _Health.unknown;
  bool _reachable = true;
  bool _recovered = false;
  Map<String, String> _checks = const {};

  /// True once the last answer said `ok`.
  bool get isOk => _health == _Health.ok;

  /// The dependency checks from the last answer: `sql`, `supabase` and `mongo`, each `up`, `down` or `not_configured`.
  Map<String, String> get checks => Map.unmodifiable(_checks);

  /// Writes need Azure SQL, the primary database. When it is down the backend answers in read-only mode.
  bool get writesAvailable => _reachable && _checks['sql'] == 'up';

  /// Reads keep working in read-only mode, so only an unreachable backend stops them.
  bool get readsAvailable => _reachable;

  /// How long to wait before the next poll.
  Duration get pollInterval => _health == _Health.ok ? healthyInterval : degradedInterval;

  /// The notice to show: unavailable while degraded, recovered for the first ok answer after a degraded one.
  BackendNotice get notice {
    if (_health == _Health.degraded) return BackendNotice.unavailable;
    if (_recovered) return BackendNotice.recovered;
    return BackendNotice.none;
  }

  /// Asks the backend once and updates the state. A failed request counts as degraded and unreachable.
  Future<void> poll() async {
    if (_disposed) return;
    final previous = _health;
    var next = _Health.degraded;
    var reachable = true;
    var checks = <String, String>{};
    try {
      final body = await _fetch();
      if (body is! Map) throw const FormatException('health body is not an object');
      next = body['status'] == 'ok' ? _Health.ok : _Health.degraded;
      final rawChecks = body['checks'];
      if (rawChecks is Map) {
        rawChecks.forEach((name, state) {
          if (name is String && state is String) checks[name] = state;
        });
      }
    } on Object {
      reachable = false;
      checks = {};
    }
    if (_disposed) return;
    _recovered = previous == _Health.degraded && next == _Health.ok;
    _health = next;
    _reachable = reachable;
    _checks = checks;
    notifyListeners();
  }

  /// Polls now and then again after [pollInterval], for as long as the service lives.
  void start() {
    if (_disposed) return;
    _timer?.cancel();
    unawaited(_tick());
  }

  Future<void> _tick() async {
    await poll();
    if (_disposed) return;
    _timer = Timer(pollInterval, () => unawaited(_tick()));
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
