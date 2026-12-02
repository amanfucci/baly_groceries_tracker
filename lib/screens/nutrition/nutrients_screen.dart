import 'dart:ui' show PointMode;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

import '../../core/utils/context_extensions.dart';
import '../../models/nutrition_timeline.dart';
import '../../models/nutrition_values.dart';
import '../../providers/nutrition_provider.dart';
import 'nutrition_widgets.dart';

const _plotHeight = 204.0;
const _macroColors = [Color(0xFF6AC5F0), Color(0xFF80D5A6), Color(0xFFFFB771)];

class NutrientsScreen extends ConsumerStatefulWidget {
  const NutrientsScreen({super.key});

  @override
  ConsumerState<NutrientsScreen> createState() => _NutrientsScreenState();
}

class _NutrientsScreenState extends ConsumerState<NutrientsScreen> {
  NutritionPeriod _period = NutritionPeriod.day;
  DateTime? _selection;
  NutritionTimeline? _seriesTimeline;
  NutritionPeriod? _seriesPeriod;
  Map<DateTime, NutritionValues> _series = {};

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return Scaffold(
      appBar: AppBar(title: Text(loc.nutritionTab)),
      body: ref.watch(nutritionProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, stackTrace) =>
                Center(child: Text(loc.nutritionLoadError)),
            data: (timeline) => ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                Text(loc.nutritionEstimateDescription,
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 16),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: NutritionPeriodPicker(
                    period: _period,
                    onChanged: (value) => setState(() {
                      _period = value;
                      _selection = null;
                    }),
                  ),
                ),
                const SizedBox(height: 20),
                if (timeline.firstDay case final firstDay?)
                  ..._chart(context, timeline, firstDay)
                else
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
                    child: Text(loc.nutritionNoData),
                  ),
              ],
            ),
          ),
    );
  }

  List<Widget> _chart(
      BuildContext context, NutritionTimeline timeline, DateTime firstDay) {
    if (_seriesTimeline != timeline || _seriesPeriod != _period) {
      _seriesTimeline = timeline;
      _seriesPeriod = _period;
      _series = timeline.totalsBy(_period);
    }
    final first = _period.startOf(firstDay);
    final latest = _period.startOf(timeline.today);
    final count = _period.distance(first, latest) + 1;
    final selected = _selection ?? latest;
    final selectedValues = _series[selected];
    final theme = Theme.of(context);
    final axis = NumberFormat.compact(locale: context.loc.localeName);
    final date = _period == NutritionPeriod.month
        ? DateFormat.yMMM(context.loc.localeName)
        : DateFormat.Md(context.loc.localeName);
    final maxKcal =
        _series.values.fold(1.0, (max, values) => math.max(max, values.kcal));

    return [
      Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          _LegendItem(theme.colorScheme.onSurface, context.loc.nutritionKcal),
          for (final macro in Macronutrient.values)
            _LegendItem(_macroColors[macro.index], macroLabel(context, macro)),
        ],
      ),
      const SizedBox(height: 14),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AxisLabels([axis.format(maxKcal), axis.format(maxKcal / 2), '0']),
            Expanded(
              child: SizedBox(
                height: _plotHeight + 34,
                child: ListView.builder(
                  key: ValueKey(_period),
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  itemExtent: 64,
                  itemCount: count,
                  itemBuilder: (context, index) {
                    final start = _period.shift(latest, -index);
                    final values = _series[start] ?? NutritionValues.zero;
                    final earlier = _series[_period.shift(start, -1)] ??
                        NutritionValues.zero;
                    final later = _series[_period.shift(start, 1)] ??
                        NutritionValues.zero;
                    return InkWell(
                      onTap: () => setState(() => _selection = start),
                      child: Semantics(
                        button: true,
                        selected: start == selected,
                        label: periodLabel(context, _period, start),
                        child: Column(
                          children: [
                            CustomPaint(
                              size: const Size(64, _plotHeight),
                              painter: _PlotColumn(
                                earlier: index + 1 == count ? values : earlier,
                                values: values,
                                later: index == 0 ? values : later,
                                maxKcal: maxKcal,
                                lineColor: theme.colorScheme.onSurface,
                                gridColor: theme.colorScheme.outlineVariant,
                                selected: start == selected,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(date.format(start),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const _AxisLabels(['100%', '50%', '0%']),
          ],
        ),
      ),
      const SizedBox(height: 8),
      _NutritionDetails(
        label: periodLabel(context, _period, selected),
        values: selectedValues,
      ),
    ];
  }
}

class _AxisLabels extends StatelessWidget {
  const _AxisLabels(this.labels);

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 39,
      height: _plotHeight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final label in labels)
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 9, color: color),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      );
}

class _NutritionDetails extends StatelessWidget {
  const _NutritionDetails({required this.label, required this.values});

  final String label;
  final NutritionValues? values;

  @override
  Widget build(BuildContext context) {
    final values = this.values;
    final format = nutritionNumber(context);
    final percent = NumberFormat.percentPattern(context.loc.localeName)
      ..maximumFractionDigits = 1;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            if (values == null)
              Text(context.loc.nutritionNoPeriodData)
            else ...[
              Text(context.loc.nutritionKcalValue(format.format(values.kcal))),
              for (final macro in Macronutrient.values)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Row(
                    children: [
                      Expanded(child: Text(macroLabel(context, macro))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.loc.nutritionMacroValue(
                            format.format(values.grams(macro)),
                            percent.format(values.energyShare(macro)),
                          ),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlotColumn extends CustomPainter {
  const _PlotColumn({
    required this.earlier,
    required this.values,
    required this.later,
    required this.maxKcal,
    required this.lineColor,
    required this.gridColor,
    required this.selected,
  });

  final NutritionValues earlier;
  final NutritionValues values;
  final NutritionValues later;
  final double maxKcal;
  final Color lineColor;
  final Color gridColor;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    final bottom = size.height - 4;
    double y(double fraction) => bottom - fraction.clamp(0, 1) * (bottom - 4);
    final grid = Paint()..color = gridColor;
    for (final fraction in [0.0, .5, 1.0]) {
      canvas.drawLine(
          Offset(0, y(fraction)), Offset(size.width, y(fraction)), grid);
    }

    var bases = [0.0, 0.0, 0.0];
    final data = [earlier, values, later];
    for (final macro in Macronutrient.values) {
      final tops = [
        for (var index = 0; index < data.length; index++)
          bases[index] + data[index].energyShare(macro),
      ];
      final upper = _points(size.width, y, tops);
      final lower = _points(size.width, y, bases);
      final shape = Path()..addPolygon([...upper, ...lower.reversed], true);
      final color = _macroColors[macro.index];
      canvas.drawPath(shape, Paint()..color = color.withValues(alpha: .42));
      canvas.drawPoints(
          PointMode.polygon,
          upper,
          Paint()
            ..color = color
            ..strokeWidth = 1.4);
      bases = tops;
    }

    if (selected) {
      canvas.drawLine(Offset(middle, 4), Offset(middle, bottom),
          Paint()..color = lineColor.withValues(alpha: .48));
    }
    final calories = _points(
        size.width, y, data.map((item) => item.kcal / maxKcal).toList());
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2;
    canvas.drawPoints(PointMode.polygon, calories, line);
    canvas.drawCircle(calories[1], selected ? 4 : 2.5, line);
  }

  List<Offset> _points(
          double width, double Function(double) y, List<double> samples) =>
      [
        Offset(0, y((samples[0] + samples[1]) / 2)),
        Offset(width / 2, y(samples[1])),
        Offset(width, y((samples[1] + samples[2]) / 2)),
      ];

  @override
  bool shouldRepaint(covariant _PlotColumn old) =>
      old.earlier != earlier ||
      old.values != values ||
      old.later != later ||
      old.maxKcal != maxKcal ||
      old.selected != selected ||
      old.lineColor != lineColor ||
      old.gridColor != gridColor;
}
