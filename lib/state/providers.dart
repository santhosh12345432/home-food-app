import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import '../core/router/app_router.dart';
import '../models/address.dart';
import '../models/cart_item.dart';
import '../models/food.dart';
import '../repositories/address_repository.dart';
import '../repositories/admin_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/cart_repository.dart';
import '../repositories/catalog_repository.dart';
import '../repositories/delivery_repository.dart';
import '../repositories/favourites_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/seller_repository.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/otp_verification_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/customer/address_form_screen.dart';
import '../screens/customer/addresses_screen.dart';
import '../screens/customer/cart_screen.dart';
import '../screens/customer/category_screen.dart';
import '../screens/customer/checkout_screen.dart';
import '../screens/customer/food_details_screen.dart';
import '../screens/customer/home_screen.dart';
import '../screens/customer/my_orders_screen.dart';
import '../screens/customer/order_status_screen.dart';
import '../screens/customer/search_screen.dart';
import '../screens/customer/seller_profile_screen.dart';
import '../screens/delivery/delivery_dashboard_screen.dart';
import '../screens/delivery/delivery_task_screen.dart';
import '../screens/location/location_permission_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/seller/food_form_screen.dart';
import '../screens/seller/seller_dashboard_screen.dart';
import '../screens/seller/seller_order_detail_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../services/app_prefs.dart';
import '../services/distance_service.dart';
import '../services/location_service.dart';
import '../services/payment_gateway_service.dart';
import '../services/razorpay_service.dart';
import '../services/supabase_service.dart';
import '../state/addresses/addresses_controller.dart';
import '../state/cart/cart_controller.dart';
import '../state/favourites/favourites_controller.dart';
import '../state/search/search_controller.dart';
import 'auth/auth_controller.dart';
import 'auth/auth_state.dart';

// ---- Services ----

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

final appPrefsProvider = Provider<AppPrefs>(
  (ref) => AppPrefs(ref.watch(sharedPreferencesProvider)),
);

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => SupabaseService.client,
);

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(prefs: ref.watch(appPrefsProvider)),
);

// ---- Repositories ----

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(supabaseClientProvider)),
);

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(supabaseClientProvider)),
);

final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => CartRepository(ref.watch(supabaseClientProvider)),
);

final favouritesRepositoryProvider = Provider<FavouritesRepository>(
  (ref) => FavouritesRepository(ref.watch(supabaseClientProvider)),
);

final distanceServiceProvider = Provider<DistanceService>(
  (ref) => DistanceService(),
);

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => AddressRepository(ref.watch(supabaseClientProvider)),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(supabaseClientProvider)),
);

final razorpayServiceProvider = Provider<RazorpayService>(
  (ref) => RazorpayService(),
);

final paymentGatewayServiceProvider = Provider<PaymentGatewayService>(
  (ref) => PaymentGatewayService(ref.watch(supabaseClientProvider)),
);

final sellerRepositoryProvider = Provider<SellerRepository>(
  (ref) => SellerRepository(ref.watch(supabaseClientProvider)),
);

final deliveryRepositoryProvider = Provider<DeliveryRepository>(
  (ref) => DeliveryRepository(ref.watch(supabaseClientProvider)),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(supabaseClientProvider)),
);

// ---- Auth ----

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthState>(AuthController.new);

/// Selected customer bottom-navigation tab (0 home, 1 favourites, 2 profile).
final customerTabIndexProvider = StateProvider<int>((ref) => 0);

/// Selected seller bottom-navigation tab (0 orders, 1 menu, 2 shop).
final sellerTabIndexProvider = StateProvider<int>((ref) => 0);

/// Selected delivery-partner bottom-navigation tab (0 requests, 1 deliveries, 2 profile).
final deliveryTabIndexProvider = StateProvider<int>((ref) => 0);

/// Selected admin tab (0 overview, 1 users, 2 sellers, 3 partners, 4 orders, 5 complaints).
final adminTabIndexProvider = StateProvider<int>((ref) => 0);
final cartControllerProvider =
    AsyncNotifierProvider<CartController, Cart>(CartController.new);

final favouritesControllerProvider =
    AsyncNotifierProvider<FavouritesController, FavouritesState>(
        FavouritesController.new);

final searchControllerProvider =
    AsyncNotifierProvider<SearchController, FoodSearchState>(SearchController.new);

final addressesControllerProvider =
    AsyncNotifierProvider<AddressesController, List<Address>>(
        AddressesController.new);

// ---- Router ----

/// Bridges Riverpod auth state changes to GoRouter so redirects re-evaluate
/// without recreating the router (which would reset navigation state).
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AsyncValue<AuthState>>(
      authControllerProvider,
      (_, __) => notifyListeners(),
    );
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) =>
        _redirect(ref.read(authControllerProvider).valueOrNull, state),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: AppRoutes.otpVerification,
        builder: (context, state) => OtpVerificationScreen(
          args: state.extra as OtpVerificationArgs?,
        ),
      ),
      GoRoute(
        path: AppRoutes.locationPermission,
        builder: (context, state) => const LocationPermissionScreen(),
      ),
      GoRoute(
        path: AppRoutes.customerHome,
        builder: (context, state) => const CustomerHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.search,
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) => const CartScreen(),
      ),
      GoRoute(
        path: '/food/:foodId',
        builder: (context, state) => FoodDetailsScreen(
          foodId: state.pathParameters['foodId']!,
        ),
      ),
      GoRoute(
        path: '/shop/:sellerId',
        builder: (context, state) => SellerProfileScreen(
          sellerId: state.pathParameters['sellerId']!,
        ),
      ),
      GoRoute(
        path: '/category/:slug',
        builder: (context, state) => CategoryScreen(
          slug: state.pathParameters['slug']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: AppRoutes.addresses,
        builder: (context, state) => AddressesScreen(
          selectable: state.extra == true,
        ),
      ),
      GoRoute(
        path: AppRoutes.newAddress,
        builder: (context, state) => const AddressFormScreen(),
      ),
      GoRoute(
        path: '/addresses/:id',
        builder: (context, state) => AddressFormScreen(
          existing: state.extra as Address?,
        ),
      ),
      GoRoute(
        path: AppRoutes.myOrders,
        builder: (context, state) => const MyOrdersScreen(),
      ),
      GoRoute(
        path: '/order/:orderId',
        builder: (context, state) => OrderStatusScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.seller,
        builder: (context, state) => const SellerDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.sellerNewFood,
        builder: (context, state) => const FoodFormScreen(),
      ),
      GoRoute(
        path: '/seller/foods/:foodId',
        builder: (context, state) => FoodFormScreen(
          foodId: state.pathParameters['foodId'],
          food: state.extra as Food?,
        ),
      ),
      GoRoute(
        path: '/seller/orders/:orderId',
        builder: (context, state) => SellerOrderDetailScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.delivery,
        builder: (context, state) => const DeliveryDashboardScreen(),
      ),
      GoRoute(
        path: '/delivery/task/:assignmentId',
        builder: (context, state) => DeliveryTaskScreen(
          assignmentId: state.pathParameters['assignmentId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (context, state) => const AdminDashboardScreen(),
      ),
    ],
  );
});

/// Route-level guard: unauthenticated users are sent to auth screens and
/// authenticated users to their own role's landing screen.
String? _redirect(AuthState? auth, GoRouterState state) {
  final location = state.matchedLocation;

  if (location == '/' || location == AppRoutes.splash) return null;

  final authenticated = auth is AuthAuthenticated;

  if (!authenticated) {
    const publicRoutes = <String>{
      AppRoutes.onboarding,
      AppRoutes.login,
      AppRoutes.signup,
      AppRoutes.otpVerification,
    };
    return publicRoutes.contains(location) ? null : AppRoutes.login;
  }

  final ownHome = auth.user.role.homeRoute;
  const roleRoutes = <String>[AppRoutes.customerHome, AppRoutes.seller, AppRoutes.delivery, AppRoutes.admin];
  for (final route in roleRoutes) {
    if (location.startsWith(route) && ownHome != route) {
      return ownHome;
    }
  }

  return null;
}
