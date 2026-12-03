import 'package:flutter/services.dart';

class AutomaticBackupAndroid {
  static const _channel = MethodChannel(
    'com.baly_groceries_tracker.app/automatic_backup',
  );

  static Future<Map<String, String>?> pickFolder() =>
      _channel.invokeMapMethod<String, String>('pickFolder');

  static Future<void> releaseFolder(String uri) =>
      _channel.invokeMethod<void>('releaseFolder', {'uri': uri});

  static Future<void> writeBackup({
    required String uri,
    required String source,
    required String date,
    required int limit,
  }) =>
      _channel.invokeMethod<void>('writeBackup', {
        'uri': uri,
        'source': source,
        'date': date,
        'limit': limit,
      });

  // Both the foreground app and the worker access this lock through the
  // Android process, since Dart state is independent in each Flutter engine.
  static Future<void> lockDatabase() async {
    while (!((await _channel.invokeMethod<bool>('tryLockDatabase')) ?? false)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  static Future<void> unlockDatabase() =>
      _channel.invokeMethod<void>('unlockDatabase');
}
