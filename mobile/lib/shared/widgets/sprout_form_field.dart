import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Form field scaffold — `.field` / `.field-label` / `.field-input` in
/// `screens-manage-forms.html`.
class SproutFormField extends StatelessWidget {
  const SproutFormField({
    super.key,
    required this.label,
    required this.child,
    this.hint,
  });

  final String label;
  final Widget child;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: SproutFonts.body(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colors.inkSoft,
            ),
          ),
          const SizedBox(height: 7),
          child,
          if (hint != null) ...[
            const SizedBox(height: 6),
            Text(
              hint!,
              style: SproutFonts.body(
                fontSize: 10.5,
                color: colors.inkSoft,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Text input styled as `.field-input`.
class SproutTextInput extends StatelessWidget {
  const SproutTextInput({
    super.key,
    this.controller,
    this.initialValue,
    this.hintText,
    this.onChanged,
    this.readOnly = false,
    this.onTap,
    this.keyboardType,
    this.inputFormatters,
    this.amountStyle = false,
    this.obscureText = false,
    this.autofillHints,
    this.textInputAction,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.onFieldSubmitted,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final VoidCallback? onTap;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool amountStyle;
  final bool obscureText;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final bool autocorrect;
  final bool enableSuggestions;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return TextFormField(
      controller: controller,
      initialValue: controller == null ? initialValue : null,
      onChanged: onChanged,
      readOnly: readOnly,
      onTap: onTap,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      autofillHints: autofillHints,
      textInputAction: textInputAction,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      onFieldSubmitted: onFieldSubmitted,
      style: amountStyle
          ? SproutFonts.mono(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: colors.ink,
            )
          : SproutFonts.body(
              fontSize: 13.5,
              color: colors.ink,
            ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: SproutFonts.body(
          fontSize: 13.5,
          color: colors.inkSoft,
        ),
        filled: true,
        fillColor: colors.paper,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 13,
          vertical: amountStyle ? 13 : 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.hair),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.hair),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colors.navy),
        ),
        constraints: const BoxConstraints(minHeight: 44),
      ),
    );
  }
}
