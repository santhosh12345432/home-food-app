import 'package:equatable/equatable.dart';

import 'user_role.dart';

/// Row from the `profiles` table.
class Profile extends Equatable {
  const Profile({
    required this.id,
    required this.role,
    this.fullName,
    this.email,
    this.phone,
    this.avatarUrl,
    this.locationLat,
    this.locationLng,
    this.isActive = true,
    this.createdAt,
  });

  final String id;
  final UserRole role;
  final String? fullName;
  final String? email;
  final String? phone;
  final String? avatarUrl;
  final double? locationLat;
  final double? locationLng;
  final bool isActive;
  final DateTime? createdAt;

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] as String,
      role: UserRole.fromApiValue(map['role'] as String?),
      fullName: map['full_name'] as String?,
      email: map['email'] as String?,
      phone: map['phone'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      locationLat: (map['location_lat'] as num?)?.toDouble(),
      locationLng: (map['location_lng'] as num?)?.toDouble(),
      isActive: map['is_active'] as bool? ?? true,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'role': role.apiValue,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'avatar_url': avatarUrl,
      'location_lat': locationLat,
      'location_lng': locationLng,
      'is_active': isActive,
    };
  }

  Profile copyWith({
    String? id,
    UserRole? role,
    String? fullName,
    String? email,
    String? phone,
    String? avatarUrl,
    double? locationLat,
    double? locationLng,
    bool? isActive,
  }) {
    return Profile(
      id: id ?? this.id,
      role: role ?? this.role,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      locationLat: locationLat ?? this.locationLat,
      locationLng: locationLng ?? this.locationLng,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        role,
        fullName,
        email,
        phone,
        avatarUrl,
        locationLat,
        locationLng,
        isActive,
      ];
}
