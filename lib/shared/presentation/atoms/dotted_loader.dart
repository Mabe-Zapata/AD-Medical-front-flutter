import 'package:flutter/material.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';

/// A line of dots that light up one after another while something loads. It replaces a spinner so the wait
/// reads as progress, and [label] says what is happening.
class DottedLoader extends StatefulWidget {
  const DottedLoader({super.key, required this.label});

  final String label;

  @override
  State<DottedLoader> createState() => _DottedLoaderState();
}

class _DottedLoaderState extends State<DottedLoader> with SingleTickerProviderStateMixin {
  static const _dots = 5;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: widget.label,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < _dots; i++) _dot(i)]),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(widget.label, style: const TextStyle(fontSize: 15, height: 1.4, color: Tokens.slate700)),
        ),
      ],
    ),
  );

  /// Each dot peaks a little after the previous one, so the light travels along the line.
  Widget _dot(int index) {
    final phase = (_controller.value - index * 0.12) % 1.0;
    final lift = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Opacity(
        opacity: 0.25 + 0.75 * lift,
        child: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(color: Tokens.blue, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
