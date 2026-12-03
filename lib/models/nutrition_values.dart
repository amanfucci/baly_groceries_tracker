import 'package:equatable/equatable.dart';

enum Macronutrient {
  protein(4),
  carbohydrates(4),
  fat(9);

  const Macronutrient(this.kcalPerGram);
  final int kcalPerGram;
}

/// Nutrient amounts per tracked stock unit, or totals after scaling.
class NutritionValues extends Equatable {
  const NutritionValues({
    required this.kcal,
    required this.fat,
    required this.carbohydrates,
    required this.protein,
  });

  static const zero =
      NutritionValues(kcal: 0, fat: 0, carbohydrates: 0, protein: 0);

  final double kcal;
  final double fat;
  final double carbohydrates;
  final double protein;

  static const columns = [
    'nutritionKcal',
    'nutritionFat',
    'nutritionCarbs',
    'nutritionProtein'
  ];

  static NutritionValues? fromMap(Map<String, Object?> map) {
    final values = columns.map((key) => map[key]).toList();
    if (values.any((value) => value is! num || !value.isFinite || value < 0)) {
      return null;
    }
    return NutritionValues(
      kcal: (values[0] as num).toDouble(),
      fat: (values[1] as num).toDouble(),
      carbohydrates: (values[2] as num).toDouble(),
      protein: (values[3] as num).toDouble(),
    );
  }

  double grams(Macronutrient macro) => switch (macro) {
        Macronutrient.protein => protein,
        Macronutrient.carbohydrates => carbohydrates,
        Macronutrient.fat => fat,
      };

  double energyShare(Macronutrient macro) {
    final macroEnergy = protein * 4 + carbohydrates * 4 + fat * 9;
    return macroEnergy > 0 ? grams(macro) * macro.kcalPerGram / macroEnergy : 0;
  }

  NutritionValues scaled(double factor) => NutritionValues(
        kcal: kcal * factor,
        fat: fat * factor,
        carbohydrates: carbohydrates * factor,
        protein: protein * factor,
      );

  NutritionValues operator +(NutritionValues other) => NutritionValues(
        kcal: kcal + other.kcal,
        fat: fat + other.fat,
        carbohydrates: carbohydrates + other.carbohydrates,
        protein: protein + other.protein,
      );

  bool get isFinite => props.every((value) => value.isFinite);

  @override
  List<double> get props => [kcal, fat, carbohydrates, protein];
}
