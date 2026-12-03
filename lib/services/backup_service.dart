// lib/services/backup_service.dart

import 'dart:io';
import 'package:automatic_backup_android/automatic_backup_android.dart';
import 'package:baly_groceries_tracker/services/workmanager_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:baly_groceries_tracker/services/storage_service.dart';

/// The single source of truth for SharedPreferences keys included in database
/// backups. Add a key here only when that setting should be backed up/restored.
const backupPreferenceKeys = <String>[
  'language_code',
  'notification_hour',
  'notification_minute',
  'log_retention_option',
  'log_retention_custom_days',
];

class BackupService {
  static String snapshotPath(Directory directory) =>
      p.join(directory.path, 'backup.json');

  static String _databaseFile(Directory directory) =>
      p.join(directory.path, 'backup.db');

  static Future<Directory> createSnapshot() async {
    final cache = await getTemporaryDirectory();
    final directory = await cache.createTemp('baly_backup_');
    try {
      final storage = StorageService();
      final database = _databaseFile(directory);
      await AutomaticBackupAndroid.lockDatabase();
      try {
        final source = await StorageService.databasePath;
        if (!await File(source).exists()) {
          throw const BackupException(BackupErrorType.backupFileNotFound);
        }
        await storage.writeBackupSnapshot(database, source);
      } finally {
        await AutomaticBackupAndroid.unlockDatabase();
      }
      await File(snapshotPath(directory)).writeAsString(
        await storage.exportBackupJson(database),
        flush: true,
      );
      return directory;
    } catch (_) {
      await deleteSnapshot(directory);
      rethrow;
    }
  }

  static Future<void> deleteSnapshot(Directory directory) async {
    try {
      await directory.delete(recursive: true);
    } on FileSystemException {
      // A cache cleanup error should not hide the backup result.
    }
  }

  /// Creates a timestamped database backup using the system save dialog.
  static Future<void> runBackup() async {
    Directory? directory;
    try {
      directory = await createSnapshot();
      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      final filePath = await FlutterFileDialog.saveFile(
        params: SaveFileDialogParams(
          sourceFilePath: snapshotPath(directory),
          fileName: 'baly_groceries_tracker_backup_$timestamp.json',
          mimeTypesFilter: ['application/json'],
        ),
      );
      if (filePath == null) {
        throw const BackupException(BackupErrorType.backupCancelled);
      }
    } on BackupException {
      rethrow;
    } catch (error) {
      throw BackupException(
        BackupErrorType.backupSaveError,
        details: error.toString(),
        cause: error,
      );
    } finally {
      if (directory != null) await deleteSnapshot(directory);
    }
  }

  /// Restores the database from a user-selected file.
  ///
  /// JSON is imported into a temporary database. Legacy SQLite files are
  /// accepted by their file header. The current database and its `-wal`/`-shm`
  /// sidecar files are then moved aside (not deleted) before the new
  /// file is copied into place. If anything fails after that point —
  /// the copy, or reopening the database — the original files are
  /// moved back and the database is reopened, so a failed restore
  /// never leaves the app without a working database.
  ///
  /// Throws [BackupException] on failure or cancellation.
  static Future<void> runRestore(StorageService storage) async {
    bool databaseWasClosed = false;
    bool databaseLocked = false;
    File? originalDbBackup;
    String? originalWalBackup;
    String? originalShmBackup;
    Directory? importDirectory;

    try {
      final params = OpenFileDialogParams();

      final filePath = await FlutterFileDialog.pickFile(params: params);

      if (filePath == null) {
        throw const BackupException(BackupErrorType.restoreCancelled);
      }

      var selectedFile = File(filePath);
      if (!await selectedFile.exists()) {
        throw const BackupException(BackupErrorType.restoreFileNotFound);
      }

      if (!await _isSQLite(selectedFile)) {
        final cache = await getTemporaryDirectory();
        importDirectory = await cache.createTemp('baly_restore_');
        final destination = _databaseFile(importDirectory);
        try {
          await storage.importBackupJson(
              await selectedFile.readAsString(), destination);
        } on FormatException catch (error) {
          throw BackupException(BackupErrorType.restoreInvalidFile,
              cause: error);
        } on DatabaseException catch (error) {
          throw BackupException(BackupErrorType.restoreInvalidFile,
              cause: error);
        }
        selectedFile = File(destination);
      }

      // 2. Flush WAL and close the current database to prepare for file replacement
      await AutomaticBackupAndroid.lockDatabase();
      databaseLocked = true;
      await storage.checkpointDatabase();
      await storage.closeDatabase();
      databaseWasClosed = true;

      final targetPath = await StorageService.databasePath;
      final targetFile = File(targetPath);
      final walFile = File('$targetPath-wal');
      final shmFile = File('$targetPath-shm');

      // 3. Rename current files to (.bak) to preserve them and allow rollback on failure
      if (await targetFile.exists()) {
        originalDbBackup = await targetFile.rename('$targetPath.bak');
      }
      if (await walFile.exists()) {
        originalWalBackup = '$targetPath-wal.bak';
        await walFile.rename(originalWalBackup);
      }
      if (await shmFile.exists()) {
        originalShmBackup = '$targetPath-shm.bak';
        await shmFile.rename(originalShmBackup);
      }

      // 4. Copy the selected restore file into the main database path
      await selectedFile.copy(targetPath);

      // 5. Reopen the database with the newly restored data
      await storage.reopenDatabase();
      databaseWasClosed =
          false; // Reopen succeeded; rollback is no longer needed
      await storage.restorePreferencesFromBackup();

      // 6. Safe Cleanup: Delete old backup files.
      // Errors are handled gracefully inside _deleteIfExists to prevent triggering a false rollback.
      await _deleteIfExists(originalDbBackup);
      await _deleteIfExists(
        originalWalBackup == null ? null : File(originalWalBackup),
      );
      await _deleteIfExists(
        originalShmBackup == null ? null : File(originalShmBackup),
      );

      // 7. Update the daily task schedule after restoring preferences
      await WorkmanagerService.updateDailyTaskSchedule();
    } on BackupException {
      await _rollbackRestore(
        storage,
        databaseWasClosed,
        originalDbBackup,
        originalWalBackup,
        originalShmBackup,
      );
      rethrow;
    } on PlatformException catch (e) {
      await _rollbackRestore(
        storage,
        databaseWasClosed,
        originalDbBackup,
        originalWalBackup,
        originalShmBackup,
      );
      throw BackupException(
        BackupErrorType.restoreFailed,
        details: e.message,
        cause: e,
      );
    } catch (e) {
      await _rollbackRestore(
        storage,
        databaseWasClosed,
        originalDbBackup,
        originalWalBackup,
        originalShmBackup,
      );
      throw BackupException(
        BackupErrorType.restoreFailed,
        details: e.toString(),
        cause: e,
      );
    } finally {
      if (databaseLocked) await AutomaticBackupAndroid.unlockDatabase();
      if (importDirectory != null) await deleteSnapshot(importDirectory);
    }
  }

  static Future<bool> _isSQLite(File file) async {
    final handle = await file.open();
    try {
      return String.fromCharCodes(await handle.read(16)) ==
          'SQLite format 3\u0000';
    } finally {
      await handle.close();
    }
  }

  /// Puts the original database (and sidecars) back if they were moved
  /// aside, deleting any partially-restored file at the target path
  /// first, then reopens the database. Best-effort: failures here are
  /// swallowed so the original error from [runRestore] is what surfaces.
  static Future<void> _rollbackRestore(
    StorageService storage,
    bool databaseWasClosed,
    File? originalDbBackup,
    String? originalWalBackup,
    String? originalShmBackup,
  ) async {
    if (!databaseWasClosed) return;
    if (originalDbBackup != null) {
      try {
        final targetPath = await StorageService.databasePath;

        // Delete the partially restored or failed file if it exists
        await _deleteIfExists(File(targetPath));

        // Restore the original files to their proper paths
        await originalDbBackup.rename(targetPath);

        if (originalWalBackup != null) {
          await File(originalWalBackup).rename('$targetPath-wal');
        }
        if (originalShmBackup != null) {
          await File(originalShmBackup).rename('$targetPath-shm');
        }
      } catch (_) {
        // Best effort
      }
    }

    try {
      await storage.reopenDatabase();
    } catch (_) {}
  }

  /// Safely deletes a file if it exists. Swallows errors to ensure
  /// cleanup operations do not crash the app.
  static Future<void> _deleteIfExists(File? file) async {
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}

/// Strongly-typed categories of errors that can occur during backup
/// or restore operations. Replaces fragile string-matching against
/// `Exception.toString()`.
enum BackupErrorType {
  backupFileNotFound,
  backupCancelled,
  backupSaveError,
  restoreCancelled,
  restoreFileNotFound,
  restoreInvalidFile,
  restoreFailed,
  unknown,
}

/// A typed exception thrown by [BackupService] for backup/restore
/// failures. Carries a [type] enum for reliable, compiler-checked
/// handling at the call site, plus optional [details] / [cause] for
/// logging or debugging.
class BackupException implements Exception {
  final BackupErrorType type;
  final String? details;
  final Object? cause;

  const BackupException(this.type, {this.details, this.cause});

  @override
  String toString() {
    final buffer = StringBuffer('BackupException: $type');
    if (details != null) buffer.write(' ($details)');
    if (cause != null) buffer.write(' [cause: $cause]');
    return buffer.toString();
  }
}
