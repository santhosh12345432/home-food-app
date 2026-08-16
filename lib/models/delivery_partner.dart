import 'package:equatable/equatable.dart';

/// Row from the `delivery_partners` table.
class DeliveryPartner extends Equatable {
  const DeliveryPartner({
    required this.id,
    required this.profileId,
    this.vehicleType,
    this.vehicleNumber,
    this.drivingLicenseNumber,
    this.isVerified = false,
    this.isActive = true,
    this.isOnline = false,
    this.avgRating = 0,
    this.createdAt,
  });

  final String id;
  final String profileId;
  final String? vehicleType;
  final String? vehicleNumber;
  final String? drivingLicenseNumber;
  final bool isVerified;
  final bool isActive;
  final bool isOnline;
  final double avgRating;
  final DateTime? createdAt;

  factory DeliveryPartner.fromMap(Map<String, dynamic> map) {
    return DeliveryPartner(
      id: map['id'] as String,
      profileId: map['profile_id'] as String,
      vehicleType: map['vehicle_type'] as String?,
      vehicleNumber: map['vehicle_number'] as String?,
      drivingLicenseNumber: map['driving_license_number'] as String?,
      isVerified: map['is_verified'] as bool? ?? false,
      isActive: map['is_active'] as bool? ?? true,
      isOnline: map['is_online'] as bool? ?? false,
      avgRating: (map['avg_rating'] as num?)?.toDouble() ?? 0,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
    );
  }

  DeliveryPartner copyWith({bool? isOnline}) {
    return DeliveryPartner(
      id: id,
      profileId: profileId,
      vehicleType: vehicleType,
      vehicleNumber: vehicleNumber,
      drivingLicenseNumber: drivingLicenseNumber,
      isVerified: isVerified,
      isActive: isActive,
      isOnline: isOnline ?? this.isOnline,
      avgRating: avgRating,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        profileId,
        vehicleType,
        vehicleNumber,
        drivingLicenseNumber,
        isVerified,
        isActive,
        isOnline,
        avgRating,
        createdAt,
      ];
}

/// Delivery partner fields editable from the app.
class DeliveryPartnerDraft extends Equatable {
  const DeliveryPartnerDraft({
    required this.vehicleType,
    required this.vehicleNumber,
    this.drivingLicenseNumber,
  });

  final String vehicleType;
  final String vehicleNumber;
  final String? drivingLicenseNumber;

  Map<String, dynamic> toMap() {
    return {
      'vehicle_type': vehicleType,
      'vehicle_number': vehicleNumber,
      'driving_license_number': drivingLicenseNumber,
    };
  }

  @override
  List<Object?> get props => [vehicleType, vehicleNumber, drivingLicenseNumber];
}
