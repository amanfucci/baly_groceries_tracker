# Interfaces

## Repository and builds

- Fork is `amanfucci/baly_groceries_tracker`; upstream is [rw-account/baly_groceries_tracker](https://github.com/rw-account/baly_groceries_tracker). Consult STATE for branch availability. Upstream is the source baseline, with no runtime API dependency identified for fork features.
- Flutter 3.44.8 is pinned in `.fvmrc`. Main dependencies include Riverpod, GoRouter, sqflite, SharedPreferences, flutter_file_dialog and WorkManager. The combined branch also uses the local `packages/automatic_backup_android` plugin for document access, writes and database coordination.
- ShelfTally's Android application ID is `io.github.amanfucci.shelftally`. It installs separately from Baly. Use export and restore to move inventory across app IDs. The debug workflow builds `build/app/outputs/flutter-apk/app-debug.apk`; artifact upload and release publication remain subject to the workflow repository conditions.

## Data

- SQLite schema v2 is the main baseline. v3 adds location and nullable quantity/usage. v4 adds nullable `nutritionKcal`, `nutritionFat`, `nutritionCarbs` and `nutritionProtein`. New nutrition profiles take kcal and grams per tracked stock unit, with all four values present or all absent.
- Restocks are `RESTOCK` entries in `item_change_logs` with timestamps and previous/new item JSON. The optional measured remainder feeds rate inference and is not stored separately. Backup includes all extant history rows. Log Management retention defaults to six months. Snapshot rotation is a separate setting, default seven.
- Combined-branch JSON archive root has `format: "baly-groceries-tracker"`, `version: 1`, and `tables` carrying `items`, `shopping_items`, `item_change_logs`, `settings_backup`, and `sqlite_sequence`. Rows use SQLite column names and scalar values. Legacy SQLite `.db` files remain supported through restore and migration. JSON is staged into a temporary database before replacement. Backed-up preferences are allowlisted in `backup_service.dart`.
- ShelfTally writes scheduled snapshots to `ShelfTally Backups/shelftally_auto_YYYY-MM-DD.json` in the selected document tree. Rotation only operates in that directory on names using the ShelfTally prefix. Existing Baly backup files remain available for import. WorkManager timing can shift. Restore replaces active data.
- v4 routes `/nutrients` and `/macros` are bottom navigation destinations. Nutrition calculations use retained observations and period boundaries based on calendar day, Monday-start week, or calendar month.
