import 'package:baly_groceries_tracker/services/json_backup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('JSON retains nutrients, event snapshots and sequence state', () {
    final tables = <String, List<Map<String, Object?>>>{
      'items': [
        {'id': 'food', 'nutritionKcal': 101.5, 'nutritionProtein': 4.25},
        {'id': 'legacy', 'nutritionKcal': null},
      ],
      'item_change_logs': [
        {
          'id': 8,
          'action_type': 'RESTOCK',
          'previous_state': '{"nutritionFat":1}'
        },
      ],
      'sqlite_sequence': [
        {'name': 'item_change_logs', 'seq': 11},
      ],
    };
    expect(JsonBackup.decode(JsonBackup.encode(tables), tables.keys.toSet()),
        tables);
  });

  test('rejects unknown archives and invalid SQL payloads', () {
    expect(() => JsonBackup.decode('{"items":[]}', {'items'}),
        throwsFormatException);
    final bad = JsonBackup.encode({
      'items': [
        {
          'nested': {'bad': 2}
        }
      ],
    });
    expect(() => JsonBackup.decode(bad, {'items'}), throwsFormatException);
    final missing = JsonBackup.encode({'items': []});
    expect(() => JsonBackup.decode(missing, {'items', 'sqlite_sequence'}),
        throwsFormatException);
  });
}
