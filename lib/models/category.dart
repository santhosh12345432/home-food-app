import 'package:equatable/equatable.dart';

import '../core/constants/category_icons.dart';
import 'package:flutter/material.dart';

/// Row from the `categories` table.
class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.icon,
    this.imageUrl,
    this.description,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String slug;
  final String? icon;
  final String? imageUrl;
  final String? description;
  final int sortOrder;

  IconData get iconData => CategoryIcons.fromSlug(slug);

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      slug: map['slug'] as String,
      icon: map['icon'] as String?,
      imageUrl: map['image_url'] as String?,
      description: map['description'] as String?,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props =>
      [id, name, slug, icon, imageUrl, description, sortOrder];
}
