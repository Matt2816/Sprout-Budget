import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/utils/sprout_dates.dart';
import 'sprout_form_field.dart';

/// Read-only text field that opens a themed [showDatePicker] on tap.
class SproutDateField extends StatefulWidget {
  const SproutDateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.hintText,
    this.firstDate,
    this.lastDate,
  });

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final String? hintText;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  State<SproutDateField> createState() => _SproutDateFieldState();
}

class _SproutDateFieldState extends State<SproutDateField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: SproutDates.formatFormDate(widget.value));
  }

  @override
  void didUpdateWidget(SproutDateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.text = SproutDates.formatFormDate(widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showSproutDatePicker(
      context,
      initialDate: widget.value,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
    );
    if (picked != null) {
      widget.onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SproutTextInput(
      controller: _controller,
      readOnly: true,
      onTap: _pickDate,
      hintText: widget.hintText,
    );
  }
}

Future<DateTime?> showSproutDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  final colors = context.sproutColors;
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate ?? DateTime(2000),
    lastDate: lastDate ?? DateTime(2100),
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: colors.navy,
                onPrimary: Colors.white,
              ),
        ),
        child: child!,
      );
    },
  );
}
