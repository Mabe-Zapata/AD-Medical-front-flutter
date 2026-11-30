import 'package:flutter/material.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/core/http/backend_status.dart';

/// Shows one line above the whole app while the backend is degraded, and a short "back" line once it recovers.
///
/// The app content keeps the same place in the tree whether or not a notice is shown, so the navigation state
/// survives the notice appearing and clearing.
class BackendStatusBanner extends StatelessWidget {
  const BackendStatusBanner({super.key, required this.status, required this.child});

  final BackendStatusService status;
  final Widget? child;

  static const unavailableText = 'El servicio no está disponible. Reintentamos automáticamente.';
  static const recoveredText = 'Servicio restablecido.';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: status,
    builder: (context, _) => Column(
      children: [
        switch (status.notice) {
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
        },
        Expanded(child: child ?? const SizedBox.shrink()),
      ],
    ),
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
