import 'package:flutter/material.dart';
import 'package:medicalbooking_portal/core/design/tokens.dart';
import 'package:medicalbooking_portal/features/catalog/domain/entities/catalog.dart';
import 'package:medicalbooking_portal/shared/presentation/atoms/gradient_button.dart';

/// One sede in a modal: its name, address and distance, and the option to see the closest sedes on the map.
/// Presentational: the container decides what "closest" shows and moves the map.
class BranchDetailDialog extends StatelessWidget {
  const BranchDetailDialog({
    super.key,
    required this.branch,
    required this.onNearby,
    this.distanceText,
  });

  final Branch branch;

  /// Distance from the device as text, when the device position is known.
  final String? distanceText;

  /// Called after the modal closes, to show the closest sedes on the map.
  final VoidCallback onNearby;

  @override
  Widget build(BuildContext context) {
    final address = branch.address.isEmpty
        ? 'Sin dirección registrada'
        : branch.address;
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                branch.name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Tokens.slate900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                address,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Tokens.slate600,
                ),
              ),
              if (distanceText != null) ...[
                const SizedBox(height: 8),
                Text(
                  'A $distanceText de ti',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Tokens.blueText,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                // Scales the pill down on narrow screens instead of overflowing it.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: GradientButton(
                    label: 'Ver sedes más cercanas',
                    trailing: Icons.near_me_outlined,
                    onPressed: () {
                      Navigator.of(context).pop();
                      onNearby();
                    },
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
