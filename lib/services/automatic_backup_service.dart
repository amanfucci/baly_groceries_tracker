import 'dart:convert';

import 'package:automatic_backup_android/automatic_backup_android.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'backup_service.dart';

class AutomaticBackupSettings {
  const AutomaticBackupSettings({
    this.enabled = false,
    this.folderUri,
    this.folderName,
    this.limit = 7,
  });

  final bool enabled;
  final String? folderUri;
  final String? folderName;
  final int limit;

  AutomaticBackupSettings copyWith({
    bool? enabled,
    String? folderUri,
    String? folderName,
    int? limit,
  }) =>
      AutomaticBackupSettings(
        enabled: enabled ?? this.enabled,
        folderUri: folderUri ?? this.folderUri,
        folderName: folderName ?? this.folderName,
        limit: limit ?? this.limit,
      );
}

class AutomaticBackupService {
  static const task = 'automatic_daily_backup';
  static const _settingsKey = 'automatic_backup_settings';

  static Future<AutomaticBackupSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final value = prefs.getString(_settingsKey);
    if (value == null) return const AutomaticBackupSettings();

    final fields = jsonDecode(value) as Map<String, dynamic>;
    return AutomaticBackupSettings(
      enabled: fields['enabled'] == true,
      folderUri: fields['folderUri'] as String?,
      folderName: fields['folderName'] as String?,
      limit: fields['limit'] as int,
    );
  }

  static Future<void> saveSettings(AutomaticBackupSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      _settingsKey,
      jsonEncode({
        'enabled': settings.enabled,
        'folderUri': settings.folderUri,
        'folderName': settings.folderName,
        'limit': settings.limit,
      }),
    );
    if (!saved) throw StateError('Could not save automatic backup settings');
  }

  static Future<AutomaticBackupSettings?> selectFolder(
    AutomaticBackupSettings settings,
  ) async {
    final folder = await AutomaticBackupAndroid.pickFolder();
    if (folder == null) return null;

    final updated = settings.copyWith(
      folderUri: folder['uri']!,
      folderName: folder['name']!,
    );
    await saveSettings(updated);
    final previousUri = settings.folderUri;
    if (previousUri != null && previousUri != updated.folderUri) {
      try {
        await AutomaticBackupAndroid.releaseFolder(previousUri);
      } on PlatformException catch (error) {
        debugPrint(
            '[AutomaticBackup] Could not release old folder: ${error.code}');
      }
    }
    return updated;
  }

  static Future<void> updateSchedule(bool enabled) async {
    if (!enabled) {
      // Wait for any SQLite transaction to finish before canceling its worker.
      await AutomaticBackupAndroid.lockDatabase();
      try {
        await Workmanager().cancelByUniqueName(task);
      } finally {
        await AutomaticBackupAndroid.unlockDatabase();
      }
      return;
    }

    await Workmanager().registerPeriodicTask(
      task,
      task,
      frequency: const Duration(days: 1),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(minutes: 30),
    );
  }

  static Future<bool> run() async {
    final settings = await loadSettings();
    final uri = settings.folderUri;
    if (!settings.enabled || uri == null) return true;

    // Fixed, ASCII digits make filenames sortable independently of the UI locale.
    final date = DateTime.now().toIso8601String().split('T').first;
    final directory = await BackupService.createSnapshot();
    try {
      final currentSettings = await loadSettings();
      if (!currentSettings.enabled || currentSettings.folderUri != uri) {
        return true;
      }
      await AutomaticBackupAndroid.writeBackup(
        uri: uri,
        source: BackupService.snapshotPath(directory),
        date: date,
        limit: currentSettings.limit,
      );
      return true;
    } on PlatformException catch (error) {
      if (error.code != 'folder_permission_lost') rethrow;
      // A revoked grant needs a new folder selection. Keep the periodic schedule.
      debugPrint('[AutomaticBackup] Folder permission was revoked');
      return true;
    } finally {
      await BackupService.deleteSnapshot(directory);
    }
  }
}
