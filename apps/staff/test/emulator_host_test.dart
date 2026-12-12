import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/utils/emulator_host.dart';

void main() {
  test('physical Android uses the real Firebase project', () {
    expect(
      resolveEmulatorHost(
        override: '',
        isWeb: false,
        platform: TargetPlatform.android,
        isPhysicalDevice: true,
      ),
      isNull,
    );
  });

  test('Android emulator uses 10.0.2.2', () {
    expect(
      resolveEmulatorHost(
        override: '',
        isWeb: false,
        platform: TargetPlatform.android,
        isPhysicalDevice: false,
      ),
      '10.0.2.2',
    );
  });

  test('explicit host override wins on physical devices', () {
    expect(
      resolveEmulatorHost(
        override: '192.168.1.20',
        isWeb: false,
        platform: TargetPlatform.android,
        isPhysicalDevice: true,
      ),
      '192.168.1.20',
    );
  });

  test('physical iOS uses the real Firebase project', () {
    expect(
      resolveEmulatorHost(
        override: '',
        isWeb: false,
        platform: TargetPlatform.iOS,
        isPhysicalDevice: true,
      ),
      isNull,
    );
  });

  test('desktop uses localhost and web uses the real project', () {
    for (final target in [TargetPlatform.iOS, TargetPlatform.windows]) {
      expect(
        resolveEmulatorHost(
          override: '',
          isWeb: false,
          platform: target,
          isPhysicalDevice: false,
        ),
        'localhost',
      );
    }
    expect(
      resolveEmulatorHost(
        override: '',
        isWeb: true,
        platform: TargetPlatform.android,
        isPhysicalDevice: null,
      ),
      isNull,
    );
  });

  test('unknown device type is treated as physical', () {
    expect(
      resolveEmulatorHost(
        override: '',
        isWeb: false,
        platform: TargetPlatform.android,
        isPhysicalDevice: null,
      ),
      isNull,
    );
  });
}
