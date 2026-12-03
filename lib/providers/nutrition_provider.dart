import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/nutrition_timeline.dart';
import 'items_provider.dart';
import 'storage_service_provider.dart';

final nutritionProvider =
    FutureProvider.autoDispose<NutritionTimeline>((ref) async {
  final storage = ref.watch(storageServiceProvider);
  final items = await ref.watch(itemsProvider.future);
  final history = await storage.getAllItemChangeLogs();
  return NutritionTimeline(
      items: items, history: history, through: DateTime.now());
});
