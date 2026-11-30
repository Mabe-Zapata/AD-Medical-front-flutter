import 'package:flutter/foundation.dart';

/// Copy shown while the API answers in read-only mode. Same text as the Angular staff system.
const readOnlyNoticeTitle = 'El sistema está en modo de solo lectura';
const readOnlyNoticeText =
    'La base principal no responde por ahora. Puedes consultar la información, pero no guardar cambios hasta que el servicio se restablezca.';

/// Whether the API is answering in read-only mode. The API client feeds it, the page shell shows it.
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
