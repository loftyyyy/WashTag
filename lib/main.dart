import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kDebugMode) {
    const hostOverride = String.fromEnvironment('EMULATOR_HOST');
    final host = hostOverride.isNotEmpty
        ? hostOverride
        : (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? '10.0.2.2'
            : 'localhost');
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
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
