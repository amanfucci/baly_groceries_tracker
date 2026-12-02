import 'dart:convert';

/// The JSON archive keeps SQLite column names and scalar types so old rows can
/// use database defaults when restored into a newer schema.
class JsonBackup {
  static const _format = 'baly-groceries-tracker';
  static const _version = 1;

  static String encode(Map<String, List<Map<String, Object?>>> tables) =>
      const JsonEncoder.withIndent('  ').convert({
        'format': _format,
        'version': _version,
        'tables': tables,
      });

  static Map<String, List<Map<String, Object?>>> decode(
    String contents,
    Set<String> expectedTables,
  ) {
    final archive = jsonDecode(contents);
    if (archive is! Map<String, dynamic> ||
        archive['format'] != _format ||
        archive['version'] != _version ||
        archive['tables'] is! Map<String, dynamic>) {
      throw const FormatException('Unsupported backup format');
    }
    final tables = archive['tables'] as Map<String, dynamic>;
    if (tables.length != expectedTables.length ||
        !expectedTables.every(tables.containsKey)) {
      throw const FormatException('Missing or unknown backup tables');
    }

    return {
      for (final table in expectedTables) table: _decodeRows(tables[table]),
    };
  }

  static List<Map<String, Object?>> _decodeRows(Object? value) {
    if (value is! List) throw const FormatException('Invalid backup table');
    return value.map((row) {
      if (row is! Map<String, dynamic> ||
          row.values.any(
            (cell) =>
                cell != null &&
                cell is! String &&
                !(cell is num && cell.isFinite),
          )) {
        throw const FormatException('Invalid backup row');
      }
      return Map<String, Object?>.from(row);
    }).toList();
  }
}
