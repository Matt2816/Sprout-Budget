import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/chart_card.dart';
import '../../shared/widgets/segmented_control.dart';
import '../activity/data/activity_fixtures.dart';

/// Spending reports — port of "03 Reports" in
/// `screens-dashboard-activity.html` (Budgets tab).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  var _segmentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          if (context.canPop())
            Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 34,
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 26),
                  onPressed: () => context.pop(),
                ),
                const SizedBox(width: 10),
                Text(
                  'Reports',
                  style: SproutFonts.body(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.ink,
                  ),
                ),
              ],
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'Reports',
                style: SproutFonts.body(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                ),
              ),
            ),
          SproutSegmentedControl(
            labels: const ['Spending', 'Trend'],
            selectedIndex: _segmentIndex,
            onSelected: (index) => setState(() => _segmentIndex = index),
          ),
          const SizedBox(height: 14),
          ChartCard(
            title: 'Spending by category',
            subtitle: 'Stacked by month, last 6 months',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SpendingBarChart(months: ReportsFixtures.stackedMonths),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    ChartLegendItem(color: colors.navy, label: 'Housing'),
                    ChartLegendItem(color: colors.slate, label: 'Transport'),
                    ChartLegendItem(color: colors.gold, label: 'Food'),
                    ChartLegendItem(color: colors.expense, label: 'Other'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ChartCard(
            title: 'Where it went — June',
            subtitle: '6-way split, muted register so no slice fights for attention',
            child: SpendingDonutChart(
              slices: ReportsFixtures.donutSlices(colors),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: TextButton(
              onPressed: () => context.push('/budgets/recurring'),
              child: Text(
                'Recurring income & expenses',
                style: SproutFonts.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.navy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
