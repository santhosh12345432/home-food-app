/// Application roles. Maps 1:1 to the `roles` table in the database.
enum UserRole {
  customer('customer', 'Customer'),
  seller('seller', 'Seller'),
  deliveryPartner('delivery_partner', 'Delivery Partner'),
  admin('admin', 'Admin');

  const UserRole(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static UserRole fromApiValue(String? value) => UserRole.values.firstWhere(
        (role) => role.apiValue == value,
        orElse: () => UserRole.customer,
      );

  /// The app route for this role's landing screen.
  String get homeRoute => switch (this) {
        UserRole.customer => '/home',
        UserRole.seller => '/seller',
        UserRole.deliveryPartner => '/delivery',
        UserRole.admin => '/admin',
      };
}
