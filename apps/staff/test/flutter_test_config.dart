import 'dart:async';

import 'package:provider/provider.dart';

/// Widget tests supply mock AuthProvider/SettingsProvider values through plain
/// Provider. Disable provider's ChangeNotifier debug check for those fakes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Provider.debugCheckInvalidValueType = null;
  await testMain();
}
