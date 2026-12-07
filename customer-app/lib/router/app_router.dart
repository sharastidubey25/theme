import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/session/session.dart';
import '../features/account/account_screen.dart';
import '../features/account/addresses_common.dart';
import '../features/account/addresses_screen.dart';
import '../features/account/address_form_screen.dart';
import '../features/account/notification_settings_screen.dart';
import '../features/account/web_page_screen.dart';
import '../features/account/orders_screen.dart';
import '../features/account/order_detail_screen.dart';
import '../features/account/wishlist_screen.dart';
import '../features/account/profile_screen.dart';
import '../features/account/wallet_screen.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/book_repair/issue_screen.dart';
import '../features/book_repair/category_screen.dart';
import '../features/book_repair/problem_screen.dart';
import '../features/book_repair/brand_screen.dart';
import '../features/book_repair/review_screen.dart';
import '../features/book_repair/done_screen.dart';
import '../features/book_repair/address_screen.dart';
import '../features/book_repair/new_address_screen.dart';
import '../features/book_repair/when_screen.dart';
import '../features/checkout/cart_screen.dart';
import '../features/checkout/checkout_screen.dart';
import '../features/checkout/payment_status_screen.dart';
import '../features/home/home_screen.dart';
import '../features/amc/amc_screen.dart';
import '../features/ewaste/ewaste_screen.dart';
import '../features/service_centers/service_centers_screen.dart';
import '../features/support/support_common.dart';
import '../features/support/support_screen.dart';
import '../features/support/support_chat_screen.dart';
import '../features/shop/brands_screen.dart';
import '../features/shop/product_detail_screen.dart';
import '../features/shop/product_list_screen.dart';
import '../features/shop/refurbished_screen.dart';
import '../features/shop/search_screen.dart';
import '../features/rental/rental_screen.dart';
import '../features/rental/rental_detail_screen.dart';
import '../features/rental/rental_list_screen.dart';
import '../features/shop/shop_screen.dart';
import '../features/bookings/booking_detail_screen.dart';
import '../features/bookings/bookings_screen.dart';
import '../shared/widgets/main_shell.dart';

final rootNavKey = GlobalKey<NavigatorState>();

/// Screens the RN app only offered to signed-in users (Header / Account menu).
const _authOnly = <String>{
  '/cart', '/checkout', '/checkout/address', '/wishlist', '/orders', '/order', '/wallet', '/addresses', '/address',
  '/branches', '/branch', '/notifications', '/profile', '/ticket', '/search', '/product',
};

class _SessionListenable extends ChangeNotifier {
  _SessionListenable(Ref ref) {
    ref.listen(isLoggedInProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _SessionListenable(ref);
  return GoRouter(
    navigatorKey: rootNavKey,
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loggedIn = ref.read(isLoggedInProvider);
      final path = state.uri.path;
      if (!loggedIn && _authOnly.contains(path)) return '/login?from=${Uri.encodeComponent(state.uri.toString())}';
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/bookings', builder: (_, s) => TicketsScreen(initialStatus: s.uri.queryParameters['status']))]),
          StatefulShellBranch(routes: [GoRoute(path: '/shop', builder: (_, _) => const ShopScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/account', builder: (_, _) => const AccountScreen())]),
        ],
      ),
      // auth
      GoRoute(path: '/login', builder: (_, s) => LoginScreen(from: s.uri.queryParameters['from'])),
      GoRoute(path: '/otp', builder: (_, s) => OtpScreen(mobile: s.uri.queryParameters['mobile'] ?? '', from: s.uri.queryParameters['from'])),
      GoRoute(path: '/register', builder: (_, s) => RegisterScreen(from: s.uri.queryParameters['from'], mobile: s.uri.queryParameters['mobile'])),
      // book a repair
      GoRoute(path: '/book', builder: (_, s) => BookCategoryScreen(categoryId: s.uri.queryParameters['category'])),
      GoRoute(path: '/book/brand', builder: (_, _) => const BookBrandScreen()),
      GoRoute(path: '/book/problem', builder: (_, _) => const BookProblemScreen()),
      GoRoute(path: '/book/issue', builder: (_, _) => const BookIssueScreen()),
      GoRoute(path: '/book/address', builder: (_, _) => const BookAddressScreen()),
      GoRoute(path: '/book/address/new', builder: (_, _) => const BookNewAddressScreen()),
      GoRoute(path: '/book/when', builder: (_, _) => const BookWhenScreen()),
      GoRoute(path: '/book/review', builder: (_, _) => const BookReviewScreen()),
      GoRoute(path: '/book/done', builder: (_, s) => BookDoneScreen(result: s.extra as Map<String, dynamic>? ?? const {})),
      // tickets
      GoRoute(path: '/ticket', builder: (_, s) => TicketDetailScreen(serviceCallID: s.uri.queryParameters['id'] ?? '')),
      // shop
      GoRoute(
        path: '/products',
        builder: (_, s) => ProductListScreen(
          title: s.uri.queryParameters['title'],
          type: s.uri.queryParameters['type'] ?? '',
          category: s.uri.queryParameters['category'] ?? '',
          brand: s.uri.queryParameters['brand'] ?? '',
        ),
      ),
      GoRoute(path: '/refurbished', builder: (_, s) => RefurbishedScreen(category: s.uri.queryParameters['category'] ?? '')),
      GoRoute(path: '/search', builder: (_, _) => const SearchProductScreen()),
      GoRoute(path: '/product', builder: (_, s) => ProductDetailScreen(slug: s.uri.queryParameters['slug'] ?? '', productID: s.uri.queryParameters['pid'] ?? '', title: s.uri.queryParameters['title'])),
      GoRoute(path: '/rental', builder: (_, _) => const RentalScreen()),
      GoRoute(path: '/rental/list', builder: (_, s) => RentalListScreen(category: s.uri.queryParameters['category'] ?? '')),
      GoRoute(path: '/rental/product', builder: (_, s) => RentalDetailScreen(productUniqueID: s.uri.queryParameters['id'] ?? '')),
      GoRoute(path: '/brands', builder: (_, _) => const BrandsScreen()),
      // checkout
      GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
      GoRoute(path: '/checkout', builder: (_, _) => const CheckoutScreen()),
      GoRoute(path: '/checkout/address', builder: (_, s) => AddressFormScreen(kind: s.uri.queryParameters['type'] == 'branch' ? AddressKind.branch : AddressKind.address, returnToCheckout: true)),
      GoRoute(path: '/payment-status', builder: (_, s) => PaymentStatusScreen(args: s.extra as PaymentStatusArgs)),
      // services
      GoRoute(path: '/amc', builder: (_, _) => const AmcScreen()),
      GoRoute(path: '/ewaste', builder: (_, _) => const EwasteScreen()),
      GoRoute(path: '/service-centers', builder: (_, _) => const ServiceCentersScreen()),
      GoRoute(path: '/support', builder: (_, _) => const SupportScreen()),
      GoRoute(path: '/support/chat', builder: (_, s) => SupportChatScreen(args: s.extra as ChatArgs)),
      // account
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(path: '/wallet', builder: (_, _) => const WalletScreen()),
      GoRoute(path: '/orders', builder: (_, _) => const OrdersScreen()),
      GoRoute(path: '/order', builder: (_, s) => OrderDetailScreen(orderNumber: s.uri.queryParameters['number'] ?? '')),
      GoRoute(path: '/wishlist', builder: (_, _) => const WishlistScreen()),
      GoRoute(path: '/addresses', builder: (_, _) => const AddressesScreen(kind: AddressKind.address)),
      GoRoute(path: '/branches', builder: (_, _) => const AddressesScreen(kind: AddressKind.branch)),
      GoRoute(path: '/address', builder: (_, s) => AddressFormScreen(kind: AddressKind.address, initial: s.extra as Map<String, dynamic>?)),
      GoRoute(path: '/branch', builder: (_, s) => AddressFormScreen(kind: AddressKind.branch, initial: s.extra as Map<String, dynamic>?)),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationSettingsScreen()),
      GoRoute(path: '/web', builder: (_, s) => WebPageScreen(url: s.uri.queryParameters['url'] ?? '', title: s.uri.queryParameters['title'] ?? 'FixPapa')),
    ],
  );
});
