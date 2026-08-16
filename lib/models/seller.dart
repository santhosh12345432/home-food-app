import 'package:equatable/equatable.dart';

/// Row from the `sellers` table, with an optional computed distance.
class Seller extends Equatable {
  const Seller({
    required this.id,
    required this.profileId,
    required this.shopName,
    this.description,
    this.phone,
    this.addressLine,
    this.city,
    this.state,
    this.pincode,
    this.fssaiLicenseNumber,
    this.lat,
    this.lng,
    this.isVerified = false,
    this.isActive = true,
    this.avgRating = 0,
    this.ratingCount = 0,
    this.distanceKm,
    this.createdAt,
  });

  final String id;
  final String profileId;
  final String shopName;
  final String? description;
  final String? phone;
  final String? addressLine;
  final String? city;
  final String? state;
  final String? pincode;
  final String? fssaiLicenseNumber;
  final double? lat;
  final double? lng;
  final bool isVerified;
  final bool isActive;
  final double avgRating;
  final int ratingCount;
  final double? distanceKm;
  final DateTime? createdAt;

  String get locationLabel =>
      [city, state].where((s) => s != null && s.trim().isNotEmpty).join(', ');

  factory Seller.fromMap(Map<String, dynamic> map) {
    return Seller(
      id: map['id'] as String,
      profileId: map['profile_id'] as String,
      shopName: map['shop_name'] as String,
      description: map['description'] as String?,
      phone: map['phone'] as String?,
      addressLine: map['address_line'] as String?,
      city: map['city'] as String?,
      state: map['state'] as String?,
      pincode: map['pincode'] as String?,
      fssaiLicenseNumber: map['fssai_license_number'] as String?,
      lat: (map['lat'] as num?)?.toDouble(),
      lng: (map['lng'] as num?)?.toDouble(),
      isVerified: map['is_verified'] as bool? ?? false,
      isActive: map['is_active'] as bool? ?? true,
      avgRating: (map['avg_rating'] as num?)?.toDouble() ?? 0,
      ratingCount: map['rating_count'] as int? ?? 0,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
    );
  }

  Seller copyWith({double? distanceKm}) {
    return Seller(
      id: id,
      profileId: profileId,
      shopName: shopName,
      description: description,
      phone: phone,
      addressLine: addressLine,
      city: city,
      state: state,
      pincode: pincode,
      fssaiLicenseNumber: fssaiLicenseNumber,
      lat: lat,
      lng: lng,
      isVerified: isVerified,
      isActive: isActive,
      avgRating: avgRating,
      ratingCount: ratingCount,
      distanceKm: distanceKm ?? this.distanceKm,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        profileId,
        shopName,
        description,
        phone,
        addressLine,
        city,
        state,
        pincode,
        fssaiLicenseNumber,
        lat,
        lng,
        isVerified,
        isActive,
        avgRating,
        ratingCount,
        distanceKm,
      ];
}
