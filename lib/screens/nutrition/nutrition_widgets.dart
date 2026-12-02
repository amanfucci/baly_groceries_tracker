import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/utils/context_extensions.dart';
import '../../models/nutrition_timeline.dart';
import '../../models/nutrition_values.dart';

String macroLabel(BuildContext context, Macronutrient macro) => switch (macro) {
      Macronutrient.protein => context.loc.nutritionProtein,
      Macronutrient.carbohydrates => context.loc.nutritionCarbs,
      Macronutrient.fat => context.loc.nutritionFat,
    };

String periodLabel(
    BuildContext context, NutritionPeriod period, DateTime start) {
  final locale = context.loc.localeName;
  final date = DateFormat.yMMMd(locale);
  return switch (period) {
    NutritionPeriod.day => date.format(start),
    NutritionPeriod.week =>
      '${date.format(start)} – ${date.format(start.add(const Duration(days: 6)))}',
    NutritionPeriod.month => DateFormat.yMMMM(locale).format(start),
  };
}

NumberFormat nutritionNumber(BuildContext context, {int precision = 4}) =>
    NumberFormat.decimalPattern(context.loc.localeName)
      ..maximumFractionDigits = precision;

class NutritionPeriodPicker extends StatelessWidget {
  const NutritionPeriodPicker({
    super.key,
    required this.period,
    required this.onChanged,
  });

  final NutritionPeriod period;
  final ValueChanged<NutritionPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<NutritionPeriod>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
            value: NutritionPeriod.day, label: Text(context.loc.nutritionDay)),
        ButtonSegment(
            value: NutritionPeriod.week,
            label: Text(context.loc.nutritionWeek)),
        ButtonSegment(
            value: NutritionPeriod.month,
            label: Text(context.loc.nutritionMonth)),
      ],
      selected: {period},
      onSelectionChanged: (selected) => onChanged(selected.single),
    );
  }
}
