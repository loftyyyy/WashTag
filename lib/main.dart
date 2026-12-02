import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/services/auth_provider.dart';
import 'core/services/auth_service.dart';
import 'core/services/inventory_service.dart';
import 'core/services/order_service.dart';
import 'core/services/report_service.dart';
import 'core/services/settings_service.dart';
import 'core/services/staff_service.dart';
import 'core/utils/emulator_host.dart';
import 'firebase_options.dart';

Future<bool?> _isPhysicalDevice() async {
  if (kIsWeb) return null;
  try {
    final info = DeviceInfoPlugin();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return (await info.androidInfo).isPhysicalDevice;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return (await info.iosInfo).isPhysicalDevice;
    }
  } catch (_) {
    // Treat an unknown device as physical; never point it at host-localhost.
  }
  return null;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kDebugMode) {
    const hostOverride = String.fromEnvironment('EMULATOR_HOST');
    final host = resolveEmulatorHost(
      override: hostOverride,
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
      isPhysicalDevice: await _isPhysicalDevice(),
    );
    if (host != null) {
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    }
  }

  final firestore = FirebaseFirestore.instance;
  final authService = AuthService(firestore: firestore);
  final authProvider = AuthProvider(authService);
  final settingsService = SettingsService(firestore: firestore);
  final settingsProvider = SettingsProvider(settingsService, authProvider);
  final inventoryService = InventoryService(firestore: firestore);
  final orderService = OrderService(firestore: firestore);
  final staffService = StaffService(firestore: firestore);
  final reportService = ReportService(
    firestore: firestore,
    inventory: inventoryService,
  );
  final trackingService = TrackingService(firestore: firestore);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: settingsProvider),
        Provider.value(value: settingsService),
        Provider.value(value: orderService),
        Provider.value(value: inventoryService),
        Provider.value(value: staffService),
        Provider.value(value: reportService),
        Provider.value(value: trackingService),
      ],
      child: WashTagApp(auth: authProvider),
    ),
  );
}

class WashTagApp extends StatefulWidget {
  const WashTagApp({super.key, required this.auth});

  final AuthProvider auth;

  @override
  State<WashTagApp> createState() => _WashTagAppState();
}

class _WashTagAppState extends State<WashTagApp> {
  late final _router = buildRouter(widget.auth);

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'WashTag',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        routerConfig: _router,
      );
}
