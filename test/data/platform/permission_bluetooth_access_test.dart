import 'package:divedown/data/platform/device_channel.dart';
import 'package:divedown/data/platform/permission_bluetooth_access.dart';
import 'package:divedown/domain/import/bluetooth_access.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const deviceChannel = MethodChannel(DeviceChannel.channelName);
  const permChannel = MethodChannel('flutter.baseflow.com/permissions/methods');

  late Map<int, int> statuses;
  late Map<int, int> services;

  setUp(() {
    statuses = {};
    services = {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permChannel, (call) async {
          switch (call.method) {
            case 'checkPermissionStatus':
              return statuses[call.arguments as int] ??
                  PermissionStatus.denied.index;
            case 'checkServiceStatus':
              return services[call.arguments as int] ??
                  ServiceStatus.disabled.index;
            case 'requestPermissions':
              final list = (call.arguments as List).cast<int>();
              return {
                for (final id in list)
                  id: statuses[id] ?? PermissionStatus.denied.index,
              };
            default:
              return null;
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(deviceChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permChannel, null);
  });

  test('Android 12+ checks BLUETOOTH_SCAN and BLUETOOTH_CONNECT', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(deviceChannel, (call) async {
          return switch (call.method) {
            'sdkInt' => 33,
            'isBluetoothOn' => true,
            _ => null,
          };
        });
    statuses[Permission.bluetoothScan.value] = PermissionStatus.granted.index;
    statuses[Permission.bluetoothConnect.value] =
        PermissionStatus.granted.index;

    final access = PermissionBluetoothAccess(platform: TargetPlatform.android);
    expect(await access.check(), BluetoothReadiness.ready);
  });

  test('Android 11 and below uses location permission', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(deviceChannel, (call) async {
          return switch (call.method) {
            'sdkInt' => 30,
            'isBluetoothOn' => false,
            _ => null,
          };
        });
    statuses[Permission.locationWhenInUse.value] =
        PermissionStatus.granted.index;

    final access = PermissionBluetoothAccess(platform: TargetPlatform.android);
    expect(await access.check(), BluetoothReadiness.off);
  });

  test('iOS uses bluetooth permission and service status', () async {
    statuses[Permission.bluetooth.value] = PermissionStatus.granted.index;
    services[Permission.bluetooth.value] = ServiceStatus.enabled.index;

    final access = PermissionBluetoothAccess(platform: TargetPlatform.iOS);
    expect(await access.check(), BluetoothReadiness.ready);
  });

  test('permanently denied takes precedence over denied', () async {
    statuses[Permission.bluetooth.value] =
        PermissionStatus.permanentlyDenied.index;

    final access = PermissionBluetoothAccess(platform: TargetPlatform.iOS);
    expect(await access.check(), BluetoothReadiness.permanentlyDenied);
  });

  test('requestEnable ignores PlatformException gracefully', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(deviceChannel, (call) async {
          if (call.method == 'requestBluetoothEnable') {
            throw PlatformException(code: 'no_permission');
          }
          return null;
        });

    final access = PermissionBluetoothAccess(platform: TargetPlatform.android);
    await expectLater(access.requestEnable(), completes);
  });
}
