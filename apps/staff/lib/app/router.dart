import 'package:go_router/go_router.dart';

import '../features/admin/add_staff_screen.dart';
import '../features/admin/admin_dashboard_screen.dart';
import '../features/admin/inventory_audit_screen.dart';
import '../features/admin/settings_screen.dart';
import '../features/admin/staff_list_screen.dart';
import '../features/auth/staff_login_screen.dart';
import '../features/inventory/inventory_list_screen.dart';
import '../features/inventory/item_details_screen.dart';
import '../features/inventory/restock_screen.dart';
import '../features/orders/add_fee_screen.dart';
import '../features/orders/new_order_screen.dart';
import '../features/orders/order_details_screen.dart';
import '../features/orders/orders_list_screen.dart';
import '../features/orders/qr_slip_screen.dart';
import '../features/orders/softener_picker_screen.dart';
import '../features/orders/staff_scan_screen.dart';
import '../features/reports/daily_summary_screen.dart';
import '../core/services/auth_provider.dart';

GoRouter buildRouter(AuthProvider auth) => GoRouter(
  initialLocation: '/login',
  refreshListenable: auth,
  redirect: (context, state) {
    final path = state.matchedLocation;
    if (!auth.initialized) return null;
    if (path == '/login' && auth.isSignedIn) {
      return auth.isAdmin ? '/admin' : '/staff/orders';
    }
    if (!auth.isSignedIn) return '/login';
    if (path.startsWith('/admin') && !auth.isAdmin) {
      return '/staff/orders';
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      redirect: (context, state) => auth.isSignedIn
          ? (auth.isAdmin ? '/admin' : '/staff/orders')
          : '/login',
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const StaffLoginScreen(),
    ),
    GoRoute(
      path: '/staff/orders',
      builder: (context, state) => const OrdersListScreen(),
    ),
    GoRoute(
      path: '/staff/scan',
      builder: (context, state) => const StaffScanScreen(),
    ),
    GoRoute(
      path: '/staff/new',
      builder: (context, state) => const NewOrderScreen(),
    ),
    GoRoute(
      path: '/staff/orders/:id',
      builder: (context, state) =>
          OrderDetailsScreen(orderId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/staff/orders/:id/fee',
      builder: (context, state) =>
          AddFeeScreen(orderId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/staff/orders/:id/slip',
      builder: (context, state) =>
          QrSlipScreen(orderId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/staff/new/softener',
      builder: (context, state) => const SoftenerPickerScreen(),
    ),
    GoRoute(
      path: '/staff/inventory',
      builder: (context, state) => const InventoryListScreen(),
    ),
    GoRoute(
      path: '/staff/inventory/restock',
      builder: (context, state) => const RestockScreen(),
    ),
    GoRoute(
      path: '/staff/inventory/:id',
      builder: (context, state) =>
          ItemDetailsScreen(itemId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/staff/summary',
      builder: (context, state) => const DailySummaryScreen(),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminDashboardScreen(),
    ),
    GoRoute(
      path: '/admin/staff',
      builder: (context, state) => const StaffListScreen(),
    ),
    GoRoute(
      path: '/admin/staff/new',
      builder: (context, state) => const AddStaffScreen(),
    ),
    GoRoute(
      path: '/admin/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/admin/inventory-audit',
      builder: (context, state) => const InventoryAuditScreen(),
    ),
  ],
);
