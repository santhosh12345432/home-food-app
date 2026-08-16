import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Quantity stepper: minus / value / plus.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onChanged,
    this.min = 0,
    this.compact = false,
  });

  final int quantity;
  final ValueChanged<int> onChanged;
  final int min;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 30.0 : 34.0;

    Widget button(IconData icon, VoidCallback? onTap) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(size / 2),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: compact ? 16 : 18, color: AppColors.primary),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove, quantity > min ? () => onChanged(quantity - 1) : null),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
          child: Text(
            '$quantity',
            style: TextStyle(
              fontSize: compact ? 14 : 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        button(Icons.add, () => onChanged(quantity + 1)),
      ],
    );
  }
}
