import 'package:flutter/material.dart';

/// Maps category slugs to Material icons.
class CategoryIcons {
  CategoryIcons._();

  static const Map<String, IconData> _icons = <String, IconData>{
    'biryani': Icons.rice_bowl_rounded,
    'curry': Icons.soup_kitchen_rounded,
    'rice': Icons.rice_bowl_rounded,
    'north-indian': Icons.lunch_dining_rounded,
    'south-indian': Icons.breakfast_dining_rounded,
    'chinese': Icons.ramen_dining_rounded,
    'snacks': Icons.fastfood_rounded,
    'desserts': Icons.cake_rounded,
    'beverages': Icons.local_cafe_rounded,
  };

  static IconData fromSlug(String? slug) {
    final s = slug?.toLowerCase();
    if (s != null && _icons.containsKey(s)) return _icons[s]!;
    return Icons.restaurant_menu_rounded;
  }
}
