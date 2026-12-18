import 'package:flutter/services.dart';

import '../../domain/import/bluetooth_access.dart';

/// Small platform calls without a pub package (ui-spec §5.6, §5.7).
/// Android: `MainActivity.kt`; iOS: `AppDelegate.swift` (only keepScreenOn).
class DeviceChannel {
  const DeviceChannel([this._channel = const MethodChannel(channelName)]);

  static const channelName = 'io.github.wessleph.divedown/device';

  final MethodChannel _channel;

  /// Android API level; 0 when the platform does not say (T48.6).
  Future<int> sdkInt() async => await _channel.invokeMethod<int>('sdkInt') ?? 0;

  /// Android: whether the Bluetooth radio is on.
  Future<bool> isBluetoothOn() async =>
      await _channel.invokeMethod<bool>('isBluetoothOn') ?? false;

  /// Android: the system dialog „Bluetooth einschalten?“.
  Future<void> requestBluetoothEnable() async {
    try {
      await _channel.invokeMethod<void>('requestBluetoothEnable');
    } on PlatformException {
      // Permission revoked or dialog unavailable: the caller re-checks state.
    } on MissingPluginException {
      // Non-Android / tests without platform handler.
    }
  }

  Future<void> keepScreenOn(bool on) async {
    try {
      await _channel.invokeMethod<void>('keepScreenOn', on);
    } on PlatformException {
      // Keeping the screen awake is best-effort.
    } on MissingPluginException {
      // Non-mobile / tests without platform handler.
    }
  }
}

class ChannelScreenAwake implements ScreenAwake {
  const ChannelScreenAwake([this._channel = const DeviceChannel()]);

  final DeviceChannel _channel;

  @override
  Future<void> keepOn(bool on) => _channel.keepScreenOn(on);
}
