import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../shared/widgets/sprout_button.dart';
import '../../../shared/widgets/sprout_date_field.dart';
import '../../../features/insights/insights_state.dart';

/// Date range bottom sheet — `.insights-date-sheet` in `screens-insights.html`.
class InsightsDateRangeSheet extends StatefulWidget {
  const InsightsDateRangeSheet({
    super.key,
    required this.initialState,
  });

  final InsightsUiState initialState;

  static Future<InsightsUiState?> show(
    BuildContext context, {
    required InsightsUiState initialState,
  }) {
    return showModalBottomSheet<InsightsUiState>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => InsightsDateRangeSheet(initialState: initialState),
    );
  }

  @override
  State<InsightsDateRangeSheet> createState() => _InsightsDateRangeSheetState();
}

class _InsightsDateRangeSheetState extends State<InsightsDateRangeSheet> {
  late InsightsPreset _preset;
  late DateTime _start;
  late DateTime _end;

  @override
  void initState() {
    super.initState();
    _preset = widget.initialState.preset;
    final (start, end) = widget.initialState.resolvedDisplayDates();
    _start = start;
    _end = end;
  }

  void _selectPreset(InsightsPreset preset) {
    setState(() {
      _preset = preset;
      final preview = widget.initialState.copyWith(
        preset: preset,
        clearCustom: true,
      );
      final (start, end) = preview.resolvedDisplayDates();
      _start = start;
      _end = end;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: colors.hair)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: colors.hair,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  'Date range',
                  style: SproutFonts.body(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _PresetChip(
                      label: 'This month',
                      selected: _preset == InsightsPreset.thisMonth,
                      onTap: () => _selectPreset(InsightsPreset.thisMonth),
                    ),
                    _PresetChip(
                      label: 'Last 12 mo',
                      selected: _preset == InsightsPreset.trailing12Months,
                      onTap: () => _selectPreset(InsightsPreset.trailing12Months),
                    ),
                    _PresetChip(
                      label: 'All time',
                      selected: _preset == InsightsPreset.allTime,
                      onTap: () => _selectPreset(InsightsPreset.allTime),
                    ),
                    _PresetChip(
                      label: 'Last 30 days',
                      selected: _preset == InsightsPreset.trailing30Days,
                      onTap: () => _selectPreset(InsightsPreset.trailing30Days),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_preset == InsightsPreset.allTime)
                  Text(
                    'Includes all transactions in your ledger.',
                    style: SproutFonts.body(
                      fontSize: 12,
                      color: colors.inkSoft,
                      height: 1.4,
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: _DateFieldWrapper(
                          label: 'Start',
                          value: _start,
                          onChanged: (date) => setState(() {
                            _start = date;
                            _preset = InsightsPreset.custom;
                          }),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DateFieldWrapper(
                          label: 'End',
                          value: _end,
                          onChanged: (date) => setState(() {
                            _end = date;
                            _preset = InsightsPreset.custom;
                          }),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 16),
                SproutButton(
                  label: 'Apply',
                  variant: SproutButtonVariant.primary,
                  expanded: false,
                  onPressed: () {
                    Navigator.pop(
                      context,
                      widget.initialState.copyWith(
                        preset: _preset,
                        customStart:
                            _preset == InsightsPreset.custom ? _start : null,
                        customEnd: _preset == InsightsPreset.custom ? _end : null,
                        clearCustom: _preset != InsightsPreset.custom,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateFieldWrapper extends StatelessWidget {
  const _DateFieldWrapper({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: SproutFonts.mono(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.06,
            color: colors.inkSoft,
          ),
        ),
        const SizedBox(height: 4),
        SproutDateField(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? colors.navy : colors.paper,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? colors.navy : colors.hair),
        ),
        child: Text(
          label,
          style: SproutFonts.body(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : colors.inkSoft,
          ),
        ),
      ),
    );
  }
}
