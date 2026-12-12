import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';
import '../features/scan/scan_screen.dart';
import '../features/tracking/not_found_screen.dart';
import '../features/tracking/tracking_screen.dart';
import '../features/upload/upload_screen.dart';

GoRouter buildRouter() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/scan', builder: (context, state) => const ScanScreen()),
    GoRoute(path: '/upload', builder: (context, state) => const UploadScreen()),
    GoRoute(
      path: '/track/:token',
      builder: (context, state) =>
          TrackingScreen(token: state.pathParameters['token'] ?? ''),
    ),
    GoRoute(
      path: '/not-found',
      builder: (context, state) => const NotFoundScreen(),
    ),
  ],
);
