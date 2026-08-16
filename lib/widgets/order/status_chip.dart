import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/order.dart';

/// Coloured chip showing an order status.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final OrderStatus status;

  Color get _color => switch (status) {
        OrderStatus.delivered => AppColors.success,
        OrderStatus.cancelled ||
        OrderStatus.refundPending ||
        OrderStatus.refunded =>
          AppColors.error,
        _ => AppColors.primary,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w700, color: _color),
      ),
    );
  }
}
