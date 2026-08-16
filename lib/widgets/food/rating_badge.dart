import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../utils/formatters.dart';

/// Star rating with count.
class RatingBadge extends StatelessWidget {
  const RatingBadge({super.key, this.rating = 0, this.count});

  final double rating;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 16, color: AppColors.rating),
        const SizedBox(width: 2),
        Text(
          rating > 0 ? Formatters.rating(rating) : 'New',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        if (count != null && count! > 0) ...[
          const SizedBox(width: 2),
          Text(
            '($count)',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
