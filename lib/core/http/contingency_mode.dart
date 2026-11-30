import 'package:flutter/foundation.dart';
import 'package:medicalbooking_portal/core/http/backend_status.dart';

/// Whether the screens read from the replicas (contingency mode) instead of the primary database.
///
/// On when the status service reports the SQL check as down, or when a primary read answered 503 READ_ONLY_MODE.
/// Off again only when the status is back and a primary read succeeds: a recovered status alone does not switch
/// it off while a read failed and no read has succeeded since.
class ContingencyMode extends ChangeNotifier {
  ContingencyMode({this._status}) {
    _status?.addListener(_changed);
    _last = active;
  }

  final BackendStatusService? _status;
  bool _readOnlyFailed = false;
  late bool _last;
  bool _disposed = false;

  /// The status service has answered and reports the SQL check as down. Before its first answer, and when the
  /// backend is unreachable (which leaves no checks), this is false and the primary is tried as usual.
  bool get sqlDown {
    final status = _status;
    return status != null && status.checks.containsKey('sql') && !status.writesAvailable;
  }

  /// True while the screens should read from the replicas and refuse writes.
  bool get active => sqlDown || _readOnlyFailed;

  /// A primary read answered 503 READ_ONLY_MODE.
  void markReadOnly() {
    _readOnlyFailed = true;
    _changed();
  }

  /// A primary read succeeded.
  void markPrimaryOk() {
    _readOnlyFailed = false;
    _changed();
  }

  /// Notifies only when [active] actually changed, so listeners do not reload on every poll.
  void _changed() {
    if (_disposed) return;
    final now = active;
    if (now == _last) return;
    _last = now;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _status?.removeListener(_changed);
    super.dispose();
  }
}
