import 'dart:math' as math;

import 'item_change_log_model.dart';
import 'item_model.dart';
import 'nutrition_values.dart';

/// UTC here represents calendar dates, avoiding DST shifts in period math.
DateTime nutritionDay(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

enum NutritionPeriod {
  day,
  week,
  month;

  DateTime startOf(DateTime date) {
    final day = nutritionDay(date);
    return switch (this) {
      NutritionPeriod.day => day,
      NutritionPeriod.week =>
        day.subtract(Duration(days: day.weekday - DateTime.monday)),
      NutritionPeriod.month => DateTime.utc(day.year, day.month),
    };
  }

  DateTime shift(DateTime start, int count) => switch (this) {
        NutritionPeriod.day => start.add(Duration(days: count)),
        NutritionPeriod.week => start.add(Duration(days: count * 7)),
        NutritionPeriod.month => DateTime.utc(start.year, start.month + count),
      };

  int distance(DateTime earlier, DateTime later) => switch (this) {
        NutritionPeriod.day => later.difference(earlier).inDays,
        NutritionPeriod.week => later.difference(earlier).inDays ~/ 7,
        NutritionPeriod.month =>
          (later.year - earlier.year) * 12 + later.month - earlier.month,
      };
}

class NutritionContribution {
  const NutritionContribution(this.name, this.values);

  final String name;
  final NutritionValues values;
}

class NutritionTimeline {
  NutritionTimeline({
    required List<ItemModel> items,
    required List<ItemChangeLogModel> history,
    required DateTime through,
  }) : today = nutritionDay(through) {
    final active = {for (final item in items) item.id: item};
    final observations = <String, Map<DateTime, _Observation>>{};
    final deleted = <String, DateTime>{};
    final ordered = [...history]..sort((left, right) {
        final time = left.timestamp.compareTo(right.timestamp);
        return time != 0 ? time : (left.id ?? 0).compareTo(right.id ?? 0);
      });

    void observe(ItemModel? item,
        {bool previous = false, bool refill = false}) {
      if (item == null) return;
      final date = nutritionDay(item.lastRefreshedAt ?? item.createdAt);
      if (date.isAfter(today)) return;
      final days = observations.putIfAbsent(item.id, () => {});
      if (previous && days.containsKey(date)) return;
      days[date] = _Observation(
        item,
        refill ? item.dailyUsage : days[date]?.refillRate,
      );
    }

    for (final event in ordered) {
      observe(event.parsedPreviousState, previous: true);
      observe(event.parsedNewState,
          refill: event.actionType == ItemActionType.restock);
      if (event.actionType == ItemActionType.delete) {
        final date = DateTime.tryParse(event.timestamp);
        if (date != null) deleted[event.itemId] = nutritionDay(date);
      }
    }
    for (final item in items) {
      observe(item);
    }

    final tomorrow = today.add(const Duration(days: 1));
    for (final entry in observations.entries) {
      final dates = entry.value.keys.toList()..sort();
      final current = active[entry.key];
      final lastKnown = entry.value[dates.last]!.item;
      final removedAt =
          deleted[entry.key] ?? dates.last.add(const Duration(days: 1));
      final end =
          current != null || removedAt.isAfter(tomorrow) ? tomorrow : removedAt;

      for (var index = 0; index < dates.length; index++) {
        final start = dates[index];
        final observation = entry.value[start]!;
        final next = index + 1 < dates.length ? dates[index + 1] : end;
        final stop = next.isBefore(end) ? next : end;
        final measured = observation.item.quantity;
        final profile = observation.item.nutrition ??
            current?.nutrition ??
            lastKnown.nutrition;
        final rate =
            entry.value[next]?.refillRate ?? observation.item.dailyUsage;
        if (!stop.isAfter(start) ||
            measured == null ||
            !measured.isFinite ||
            measured <= 0 ||
            rate == null ||
            !rate.isFinite ||
            rate <= 0 ||
            profile == null) {
          continue;
        }
        // Keep the fractional last day when the modeled stock reaches zero.
        final days = stop.difference(start).inDays;
        final stockedDays = measured / rate;
        final effectiveEnd = stockedDays < days
            ? start.add(Duration(days: math.max(1, stockedDays.ceil())))
            : stop;
        if (!profile.scaled(math.min(measured, rate * days)).isFinite) continue;
        _segments.add(_Consumption(
          itemId: entry.key,
          name: current?.name ?? lastKnown.name,
          start: start,
          end: effectiveEnd,
          quantity: measured,
          rate: rate,
          profile: profile,
        ));
      }
    }
  }

  final DateTime today;
  final _segments = <_Consumption>[];

  DateTime? get firstDay => _segments.fold<DateTime?>(
        null,
        (earliest, segment) =>
            earliest == null || segment.start.isBefore(earliest)
                ? segment.start
                : earliest,
      );

  Map<DateTime, NutritionValues> totalsBy(NutritionPeriod period) {
    final totals = <DateTime, NutritionValues>{};
    for (final segment in _segments) {
      for (var start = period.startOf(segment.start);
          start.isBefore(segment.end);
          start = period.shift(start, 1)) {
        final values = segment.between(start, period.shift(start, 1));
        totals.update(start, (total) => total + values, ifAbsent: () => values);
      }
    }
    return totals;
  }

  /// Average over the elapsed calendar days in the selected period.
  List<NutritionContribution> dailyAverage(
      NutritionPeriod period, DateTime start) {
    final tomorrow = today.add(const Duration(days: 1));
    final periodEnd = period.shift(start, 1);
    final end = periodEnd.isBefore(tomorrow) ? periodEnd : tomorrow;
    final days = end.difference(start).inDays;
    if (days <= 0) return [];

    final byItem = <String, NutritionContribution>{};
    for (final segment in _segments) {
      if (!segment.start.isBefore(end) || !start.isBefore(segment.end)) {
        continue;
      }
      final values = segment.between(start, end).scaled(1 / days);
      byItem.update(
        segment.itemId,
        (current) =>
            NutritionContribution(current.name, current.values + values),
        ifAbsent: () => NutritionContribution(segment.name, values),
      );
    }
    return byItem.values.toList();
  }
}

class _Observation {
  const _Observation(this.item, this.refillRate);

  final ItemModel item;
  final double? refillRate;
}

class _Consumption {
  const _Consumption({
    required this.itemId,
    required this.name,
    required this.start,
    required this.end,
    required this.quantity,
    required this.rate,
    required this.profile,
  });

  final String itemId;
  final String name;
  final DateTime start;
  final DateTime end;
  final double quantity;
  final double rate;
  final NutritionValues profile;

  NutritionValues between(DateTime from, DateTime until) {
    final left = from.isBefore(start) ? start : from;
    final right = until.isAfter(end) ? end : until;
    if (!right.isAfter(left)) return NutritionValues.zero;
    final available =
        math.max(0.0, quantity - rate * left.difference(start).inDays);
    final units = math.min(available, rate * right.difference(left).inDays);
    return profile.scaled(units);
  }
}
