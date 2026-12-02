import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../core/utils/context_extensions.dart';
import '../../models/nutrition_timeline.dart';
import '../../models/nutrition_values.dart';
import '../../providers/nutrition_provider.dart';
import 'nutrition_widgets.dart';

class MacrosScreen extends ConsumerStatefulWidget {
  const MacrosScreen({super.key});

  @override
  ConsumerState<MacrosScreen> createState() => _MacrosScreenState();
}

class _MacrosScreenState extends ConsumerState<MacrosScreen> {
  NutritionPeriod _period = NutritionPeriod.day;
  DateTime? _selection;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return DefaultTabController(
      length: Macronutrient.values.length,
      child: Scaffold(
        appBar: AppBar(title: Text(loc.macrosTab)),
        body: ref.watch(nutritionProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, stackTrace) =>
                  Center(child: Text(loc.nutritionLoadError)),
              data: (timeline) {
                final latest = _period.startOf(timeline.today);
                final earliest =
                    _period.startOf(timeline.firstDay ?? timeline.today);
                final start = (_selection?.isBefore(earliest) ?? false)
                    ? earliest
                    : _selection ?? latest;
                final contributions = timeline.dailyAverage(_period, start);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: NutritionPeriodPicker(
                        period: _period,
                        onChanged: (period) => setState(() {
                          _period = period;
                          _selection = period.startOf(start);
                        }),
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          tooltip: loc.nutritionPreviousPeriod,
                          onPressed: !start.isAfter(earliest)
                              ? null
                              : () => setState(
                                  () => _selection = _period.shift(start, -1)),
                          icon: const Icon(Icons.arrow_back_ios_new),
                        ),
                        Expanded(
                          child: Text(periodLabel(context, _period, start),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleSmall),
                        ),
                        IconButton(
                          tooltip: loc.nutritionNextPeriod,
                          onPressed: !start.isBefore(latest)
                              ? null
                              : () => setState(
                                  () => _selection = _period.shift(start, 1)),
                          icon: const Icon(Icons.arrow_forward_ios),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(loc.nutritionDailyAverage),
                    TabBar(
                      tabs: [
                        for (final macro in Macronutrient.values)
                          Tab(
                              child: FittedBox(
                                  child: Text(macroLabel(context, macro)))),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          for (final macro in Macronutrient.values)
                            _MacroList(
                                macro: macro, contributions: contributions),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
      ),
    );
  }
}

class _MacroList extends StatelessWidget {
  const _MacroList({required this.macro, required this.contributions});

  final Macronutrient macro;
  final List<NutritionContribution> contributions;

  @override
  Widget build(BuildContext context) {
    final entries = contributions
        .where((item) => item.values.grams(macro) > 0)
        .toList()
      ..sort((left, right) =>
          right.values.grams(macro).compareTo(left.values.grams(macro)));
    if (entries.isEmpty) {
      return Center(
          child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(context.loc.nutritionNoContributions,
            textAlign: TextAlign.center),
      ));
    }
    final total =
        entries.fold(0.0, (sum, item) => sum + item.values.grams(macro));
    final grams = nutritionNumber(context);
    final percent = NumberFormat.percentPattern(context.loc.localeName)
      ..maximumFractionDigits = 1;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return ListTile(
            title: Text(context.loc.nutritionTotal),
            trailing:
                Text(context.loc.nutritionGramsValue(grams.format(total))),
          );
        }
        final item = entries[index - 1];
        final value = item.values.grams(macro);
        return ListTile(
          title: Text(item.name),
          trailing: Text(context.loc.nutritionMacroValue(
            grams.format(value),
            percent.format(value / total),
          )),
        );
      },
    );
  }
}
