import 'package:flutter/foundation.dart';

/// Chooses the Firebase Emulator host for debug builds.
///
/// Physical devices get `null` (real Firebase) unless a host is supplied,
/// because `10.0.2.2` and `localhost` only work inside an emulator/simulator.
String? resolveEmulatorHost({
  required String override,
  required bool isWeb,
  required TargetPlatform platform,
  required bool? isPhysicalDevice,
}) {
  if (override.isNotEmpty) return override;
  // Web defaults to the real project; pass EMULATOR_HOST=localhost for emulators.
  if (isWeb) return null;
  switch (platform) {
    case TargetPlatform.android:
      return isPhysicalDevice == false ? '10.0.2.2' : null;
    case TargetPlatform.iOS:
      return isPhysicalDevice == false ? 'localhost' : null;
    default:
      return 'localhost';
  }
}
