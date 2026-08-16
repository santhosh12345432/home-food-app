import 'package:equatable/equatable.dart';

/// Seller-editable fields of a shop, used for setup and profile editing.
class SellerDraft extends Equatable {
  const SellerDraft({
    required this.shopName,
    this.description,
    this.phone,
    this.addressLine,
    this.city,
    this.state,
    this.pincode,
    this.fssaiLicenseNumber,
  });

  final String shopName;
  final String? description;
  final String? phone;
  final String? addressLine;
  final String? city;
  final String? state;
  final String? pincode;
  final String? fssaiLicenseNumber;

  Map<String, dynamic> toMap() {
    return {
      'shop_name': shopName,
      'description': description,
      'phone': phone,
      'address_line': addressLine,
      'city': city,
      'state': state,
      'pincode': pincode,
      'fssai_license_number': fssaiLicenseNumber,
    };
  }

  @override
  List<Object?> get props => [
        shopName,
        description,
        phone,
        addressLine,
        city,
        state,
        pincode,
        fssaiLicenseNumber,
      ];
}
