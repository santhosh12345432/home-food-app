import 'package:equatable/equatable.dart';

/// Row from the `addresses` table.
class Address extends Equatable {
  const Address({
    required this.id,
    required this.profileId,
    this.label = 'Home',
    this.contactName,
    this.contactPhone,
    this.addressLine = '',
    this.city = '',
    this.state,
    this.pincode,
    this.lat,
    this.lng,
    this.isDefault = false,
  });

  final String id;
  final String profileId;
  final String label;
  final String? contactName;
  final String? contactPhone;
  final String addressLine;
  final String city;
  final String? state;
  final String? pincode;
  final double? lat;
  final double? lng;
  final bool isDefault;

  String get fullLine => [
        addressLine,
        city,
        state,
        pincode,
      ]
          .where((part) => part != null && part.trim().isNotEmpty)
          .join(', ');

  factory Address.fromMap(Map<String, dynamic> map) {
    return Address(
      id: map['id'] as String,
      profileId: map['profile_id'] as String,
      label: map['label'] as String? ?? 'Home',
      contactName: map['contact_name'] as String?,
      contactPhone: map['contact_phone'] as String?,
      addressLine: map['address_line'] as String? ?? '',
      city: map['city'] as String? ?? '',
      state: map['state'] as String?,
      pincode: map['pincode'] as String?,
      lat: (map['lat'] as num?)?.toDouble(),
      lng: (map['lng'] as num?)?.toDouble(),
      isDefault: map['is_default'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'profile_id': profileId,
      'label': label,
      'contact_name': contactName,
      'contact_phone': contactPhone,
      'address_line': addressLine,
      'city': city,
      'state': state,
      'pincode': pincode,
      'lat': lat,
      'lng': lng,
      'is_default': isDefault,
    };
  }

  Address copyWith({
    String? label,
    String? contactName,
    String? contactPhone,
    String? addressLine,
    String? city,
    String? state,
    String? pincode,
    double? lat,
    double? lng,
    bool? isDefault,
  }) {
    return Address(
      id: id,
      profileId: profileId,
      label: label ?? this.label,
      contactName: contactName ?? this.contactName,
      contactPhone: contactPhone ?? this.contactPhone,
      addressLine: addressLine ?? this.addressLine,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  List<Object?> get props => [
        id,
        profileId,
        label,
        contactName,
        contactPhone,
        addressLine,
        city,
        state,
        pincode,
        lat,
        lng,
        isDefault,
      ];
}
