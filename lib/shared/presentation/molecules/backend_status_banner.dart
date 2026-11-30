import 'package:flutter/material.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/core/http/backend_status.dart';
import 'package:medicalbooking_portal/core/http/read_only_notice.dart';

/// Shows one line above the whole app while the backend is degraded, and a short "back" line once it recovers.
///
/// While the API answers in read-only mode, the notice says so and names the database the reads come from,
/// which is the single place the person sees read-only mode.
///
/// The app content keeps the same place in the tree whether or not a notice is shown, so the navigation state
/// survives the notice appearing and clearing.
class BackendStatusBanner extends StatelessWidget {
  const BackendStatusBanner({super.key, required this.status, required this.child, this.readOnly});

  final BackendStatusService status;
  final Widget? child;

  /// Turned on by a READ_ONLY_MODE answer. Null when the app is not wired to read-only mode (tests, demo).
  final ReadOnlyNotice? readOnly;

  static const unavailableText = 'El servicio no está disponible. Reintentamos automáticamente.';
  static const recoveredText = 'Servicio restablecido.';

  /// The read-only line, with the database the reads come from when a fallback answers.
  static String readOnlyText(Map<String, String> checks) {
    final base = fallbackBaseName(checks);
    final source = base == null ? '' : ' Lecturas desde $base.';
    return '$readOnlyNoticeTitle.$source $readOnlyNoticeText';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(<Listenable?>[status, readOnly]),
    builder: (context, _) {
      final Widget notice;
      if (readOnly?.active ?? false) {
        notice = _Notice(
          text: readOnlyText(status.checks),
          background: Tokens.orangeTint,
          foreground: Tokens.orangeDeep,
        );
      } else {
        notice = switch (status.notice) {
          BackendNotice.none => const SizedBox.shrink(),
          BackendNotice.unavailable => const _Notice(
            text: unavailableText,
            background: Tokens.orangeTint,
            foreground: Tokens.orangeDeep,
          ),
          BackendNotice.recovered => const _Notice(
            text: recoveredText,
            background: Tokens.blueTint,
            foreground: Tokens.blueDeep,
          ),
        };
      }
      return Column(
        children: [
          notice,
          Expanded(child: child ?? const SizedBox.shrink()),
        ],
      );
    },
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.background, required this.foreground});

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Material(
      color: background,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: foreground, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ),
  );
}
