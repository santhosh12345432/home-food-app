/// Centralised route paths. Screens navigate via these constants.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String otpVerification = '/otp-verification';
  static const String locationPermission = '/location-permission';

  // Role landing screens
  static const String customerHome = '/home';
  static const String seller = '/seller';
  static const String delivery = '/delivery';
  static const String admin = '/admin';

  // Seller flows (Phase 4)
  static const String sellerNewFood = '/seller/foods/new';
  static String sellerEditFood(String foodId) => '/seller/foods/$foodId';
  static String sellerOrderDetail(String orderId) => '/seller/orders/$orderId';

  // Delivery flows (Phase 5)
  static String deliveryTask(String assignmentId) => '/delivery/task/$assignmentId';

  // Customer flows
  static const String search = '/search';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String addresses = '/addresses';
  static const String newAddress = '/addresses/new';
  static const String myOrders = '/orders';
  static String foodDetail(String foodId) => '/food/$foodId';
  static String sellerProfile(String sellerId) => '/shop/$sellerId';
  static String category(String slug) => '/category/$slug';
  static String editAddress(String id) => '/addresses/$id';
  static String orderStatus(String orderId) => '/order/$orderId';
}
