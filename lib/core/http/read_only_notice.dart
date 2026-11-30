import 'package:flutter/foundation.dart';

/// Copy shown while the API answers in read-only mode. Same text as the Angular staff system.
const readOnlyNoticeTitle = 'El sistema está en modo de solo lectura';
const readOnlyNoticeText =
    'La base principal no responde por ahora. Puedes consultar la información, pero no guardar cambios hasta que el servicio se restablezca.';

/// The database the reads are served from in read-only mode, from the dependency checks of
/// `GET /health/dependencies`: Supabase's read replica when it is up, otherwise MongoDB Atlas.
/// Null when neither answers, so the notice says nothing it cannot back up.
String? fallbackBaseName(Map<String, String> checks) {
  if (checks['supabase'] == 'up') return 'Supabase (réplica de lectura)';
  if (checks['mongo'] == 'up') return 'MongoDB Atlas';
  return null;
}

/// Whether the API is answering in read-only mode. The API client feeds it; the status banner shows it.
class ReadOnlyNotice extends ChangeNotifier {
  bool _active = false;

  bool get active => _active;

  void enter() {
    if (_active) return;
    _active = true;
    notifyListeners();
  }

  void leave() {
    if (!_active) return;
    _active = false;
    notifyListeners();
  }
}
