import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:medicalbooking_portal/core/domain/input_rules.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/rule_formatter.dart';

/// The longest password the API accepts (`password` fields of its identity module).
const _passwordMax = 256;

/// Password input with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.errorText,
    this.helperText,
    this.prefixIcon,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String label;
  final String? errorText;
  final String? helperText;
  final IconData? prefixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    obscureText: _hidden,
    // Every password of the portal: no emoji, at most the API's 256 characters.
    inputFormatters: widget.inputFormatters ?? [RuleFormatter(stripEmoji)],
    maxLength: _passwordMax,
    buildCounter: hiddenCounter,
    onChanged: widget.onChanged,
    onSubmitted: widget.onSubmitted,
    decoration: InputDecoration(
      labelText: widget.label,
      errorText: widget.errorText,
      helperText: widget.helperText,
      prefixIcon: widget.prefixIcon == null ? null : Icon(widget.prefixIcon, size: 20),
      suffixIcon: IconButton(
        tooltip: _hidden ? 'Mostrar contraseña' : 'Ocultar contraseña',
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
      ),
    ),
  );
}
