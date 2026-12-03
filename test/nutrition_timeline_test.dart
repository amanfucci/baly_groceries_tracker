import 'package:baly_groceries_tracker/models/item_change_log_model.dart';
import 'package:baly_groceries_tracker/models/item_model.dart';
import 'package:baly_groceries_tracker/models/nutrition_timeline.dart';
import 'package:baly_groceries_tracker/models/nutrition_values.dart';
import 'package:flutter_test/flutter_test.dart';

const profile =
    NutritionValues(kcal: 100, fat: 4, carbohydrates: 12, protein: 6);

ItemModel item({
  required DateTime date,
  double quantity = 4,
  double? rate,
  NutritionValues? nutrition = profile,
  String id = 'a',
}) =>
    ItemModel(
      id: id,
      name: id,
      expectedDays: 2,
      createdAt: DateTime(2026, 11, 30),
      lastRefreshedAt: date,
      nutrition: nutrition,
      quantity: quantity,
      dailyUsage: rate,
    );

ItemChangeLogModel event({
  required String kind,
  required DateTime date,
  required ItemModel before,
  ItemModel? after,
}) =>
    ItemChangeLogModel(
      itemId: before.id,
      actionType: kind,
      timestamp: date.toIso8601String(),
      previousState: before.toJson(),
      newState: after?.toJson(),
    );

void main() {
  test(
      'uses the subsequent refill rate, then caps consumption at available stock',
      () {
    final before = item(date: DateTime(2026, 11, 30), nutrition: null);
    final after = item(date: DateTime(2026, 12, 2), quantity: 3, rate: 2);
    final timeline = NutritionTimeline(
      items: [after],
      history: [
        event(
            kind: ItemActionType.restock,
            date: DateTime(2026, 12, 2),
            before: before,
            after: after),
      ],
      through: DateTime(2026, 12, 4),
    );

    final days = timeline.totalsBy(NutritionPeriod.day);
    expect(days[DateTime.utc(2026, 11, 30)]?.kcal, 200);
    expect(days[DateTime.utc(2026, 12, 1)]?.protein, 12);
    expect(days[DateTime.utc(2026, 12, 2)]?.kcal, 200);
    expect(days[DateTime.utc(2026, 12, 3)]?.kcal, 100);
    expect(days[DateTime.utc(2026, 12, 4)], isNull);

    final totals = timeline.totalsBy(NutritionPeriod.month);
    expect(totals[DateTime.utc(2026, 11)]?.kcal, 200);
    expect(totals[DateTime.utc(2026, 12)]?.kcal, 500);
    final average =
        timeline.dailyAverage(NutritionPeriod.month, DateTime.utc(2026, 12));
    expect(average.single.values.kcal, 125);
    expect(average.single.values.protein, 7.5);
  });

  test('counts the latest measurement once and stops deleted items', () {
    final before = item(date: DateTime(2026, 11, 30), quantity: 10, rate: 1);
    final restock = item(date: DateTime(2026, 11, 30), quantity: 1, rate: 1);
    final unknown = item(id: 'unknown', date: DateTime(2026, 11, 30));
    final timeline = NutritionTimeline(
      items: [unknown],
      history: [
        event(
            kind: ItemActionType.restock,
            date: DateTime(2026, 11, 30, 18),
            before: before,
            after: restock),
        event(
            kind: ItemActionType.delete,
            date: DateTime(2026, 12, 1),
            before: restock),
      ],
      through: DateTime(2026, 12, 6),
    );
    final weeks = timeline.totalsBy(NutritionPeriod.week);
    expect(weeks.keys.single, DateTime.utc(2026, 11, 30));
    expect(weeks.values.single.kcal, 100);
  });

  test('contributions stay separate and macro percentages use energy', () {
    final first = item(date: DateTime(2026, 12, 1), rate: 1);
    final second = item(id: 'b', date: DateTime(2026, 12, 1), rate: 2);
    final timeline = NutritionTimeline(
      items: [first, second],
      history: [],
      through: DateTime(2026, 12, 1),
    );
    final average =
        timeline.dailyAverage(NutritionPeriod.day, DateTime.utc(2026, 12, 1));
    expect(average.map((entry) => entry.values.grams(Macronutrient.protein)),
        [6, 12]);
    expect(profile.energyShare(Macronutrient.fat), closeTo(1 / 3, 0.0001));
    expect(profile.energyShare(Macronutrient.carbohydrates),
        closeTo(4 / 9, 0.0001));
  });

  test('legacy rows have no profile and new history states round trip', () {
    final first = item(date: DateTime(2026, 12, 1), rate: 1);
    final oldRow = first.toMap()
      ..removeWhere((key, _) => NutritionValues.columns.contains(key));
    expect(ItemModel.fromMap(oldRow).nutrition, isNull);
    expect(ItemModel.fromJson(first.toJson()).nutrition, profile);
    expect(first.copyWith(clearNutrition: true).nutrition, isNull);
  });
}
