import 'package:baly_groceries_tracker/l10n/app_localizations.dart';
import 'package:baly_groceries_tracker/models/item_model.dart';
import 'package:baly_groceries_tracker/models/nutrition_timeline.dart';
import 'package:baly_groceries_tracker/models/nutrition_values.dart';
import 'package:baly_groceries_tracker/providers/nutrition_provider.dart';
import 'package:baly_groceries_tracker/screens/nutrition/macros_screen.dart';
import 'package:baly_groceries_tracker/screens/nutrition/nutrients_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(Widget screen) => ProviderScope(
      overrides: [
        nutritionProvider.overrideWith((ref) => NutritionTimeline(
              items: [
                ItemModel(
                  id: 'oats',
                  name: 'Oats',
                  expectedDays: 11,
                  createdAt: DateTime(2026, 11, 23),
                  quantity: 11,
                  dailyUsage: 1,
                  nutrition: const NutritionValues(
                      kcal: 100, fat: 4, carbohydrates: 12, protein: 6),
                ),
                ItemModel(
                  id: 'milk',
                  name: 'Milk',
                  expectedDays: 1,
                  createdAt: DateTime(2026, 12, 1),
                  quantity: 1,
                  dailyUsage: 1,
                  nutrition: const NutritionValues(
                      kcal: 50, fat: 3, carbohydrates: 6, protein: 4),
                ),
              ],
              history: [],
              through: DateTime(2026, 12, 1),
            )),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    );

void main() {
  testWidgets('nutrients period selection and tapping a point show its totals',
      (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app(const NutrientsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('150 kcal'), findsOneWidget);

    await tester.tap(find.text('11/30'));
    await tester.pumpAndSettle();
    expect(find.text('100 kcal'), findsOneWidget);

    final chartScroll = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.left,
    );
    await tester.drag(chartScroll, const Offset(135, 0));
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(chartScroll).position.pixels,
        greaterThan(0));

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text('250 kcal'), findsOneWidget);
  });

  testWidgets('macros switch nutrient and navigate the past period',
      (tester) async {
    await tester.pumpWidget(app(const MacrosScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Oats'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('6 g · 60%'), findsOneWidget);

    await tester.tap(find.text('Fat'));
    await tester.pumpAndSettle();
    expect(find.text('7 g'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous period'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsNothing);
    expect(find.text('4 g · 100%'), findsOneWidget);

    await tester.tap(find.byTooltip('Next period'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsOneWidget);
  });
}
