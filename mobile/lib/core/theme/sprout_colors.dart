import 'package:flutter/material.dart';

/// Sprout Budget product token set.
///
/// Source of truth: `brand/sprout/designV1/css_tokens.css` ("Ledger" color
/// system) — paper-and-ink base; income/expense told apart by temperature
/// (teal vs rust), never a red/green stoplight. Values below are the exact
/// light/dark token pairs from that file. This is the *only* place a hex
/// value should ever appear — every widget reads colors from this
/// [ThemeExtension] via [SproutColorsX.sproutColors].
@immutable
class SproutColors extends ThemeExtension<SproutColors> {
  const SproutColors({
    required this.paper,
    required this.card,
    required this.ink,
    required this.inkSoft,
    required this.hair,
    required this.navy,
    required this.navyDeep,
    required this.income,
    required this.incomeTint,
    required this.expense,
    required this.expenseTint,
    required this.gold,
    required this.goldTint,
    required this.plum,
    required this.plumTint,
    required this.slate,
    required this.slateTint,
    required this.shadowPhone,
    required this.shadowCard,
  });

  /// App background (`--paper`).
  final Color paper;

  /// Card / surface background (`--card`).
  final Color card;

  /// Primary text (`--ink`).
  final Color ink;

  /// Secondary / muted text (`--ink-soft`).
  final Color inkSoft;

  /// Hairline borders and dividers (`--hair`).
  final Color hair;

  /// Primary brand navy (`--navy`).
  final Color navy;

  /// Deep navy — phone chrome / high-contrast surfaces (`--navy-deep`).
  final Color navyDeep;

  /// Income teal (`--income`).
  final Color income;

  /// Income tint background (`--income-tint`).
  final Color incomeTint;

  /// Expense rust (`--expense`).
  final Color expense;

  /// Expense tint background (`--expense-tint`).
  final Color expenseTint;

  /// Gold accent, used for review/attention states (`--gold`).
  final Color gold;

  /// Gold tint background (`--gold-tint`).
  final Color goldTint;

  /// Plum accent, used for subscriptions/misc categories (`--plum`).
  final Color plum;

  /// Plum tint background (`--plum-tint`).
  final Color plumTint;

  /// Slate accent, used for neutral/edit affordances (`--slate`).
  final Color slate;

  /// Slate tint background (`--slate-tint`).
  final Color slateTint;

  /// Elevation shadow for the phone/modal chrome (`--shadow-phone`).
  final List<BoxShadow> shadowPhone;

  /// Elevation shadow for cards (`--shadow-card`).
  final List<BoxShadow> shadowCard;

  static const SproutColors light = SproutColors(
    paper: Color(0xFFFAF7F1),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF211F1D),
    inkSoft: Color(0xFF6B6560),
    hair: Color(0xFFE5DFD5),
    navy: Color(0xFF2B3A55),
    navyDeep: Color(0xFF1C2740),
    income: Color(0xFF1E8A6E),
    incomeTint: Color(0xFFE4F3EE),
    expense: Color(0xFFC1502E),
    expenseTint: Color(0xFFFBEAE3),
    gold: Color(0xFFD4A24C),
    goldTint: Color(0xFFF3EEE0),
    plum: Color(0xFF6B4B6E),
    plumTint: Color(0xFFEDEAF0),
    slate: Color(0xFF5C7285),
    slateTint: Color(0xFFEAEEF1),
    shadowPhone: [
      BoxShadow(
        color: Color(0x611C2740),
        offset: Offset(0, 30),
        blurRadius: 60,
        spreadRadius: -22,
      ),
    ],
    shadowCard: [
      BoxShadow(
        color: Color(0x38211F1D),
        offset: Offset(0, 12),
        blurRadius: 28,
        spreadRadius: -18,
      ),
    ],
  );

  static const SproutColors dark = SproutColors(
    paper: Color(0xFF14161B),
    card: Color(0xFF1D2027),
    ink: Color(0xFFEDEAE3),
    inkSoft: Color(0xFF96908A),
    hair: Color(0xFF2B2E36),
    navy: Color(0xFF7C93C4),
    navyDeep: Color(0xFF0E1420),
    income: Color(0xFF3FC59A),
    incomeTint: Color(0xFF12332A),
    expense: Color(0xFFE48064),
    expenseTint: Color(0xFF3B2019),
    gold: Color(0xFFE8B860),
    goldTint: Color(0xFF39301A),
    plum: Color(0xFFB48CBB),
    plumTint: Color(0xFF2E2534),
    slate: Color(0xFF94ACC4),
    slateTint: Color(0xFF20262E),
    shadowPhone: [
      BoxShadow(
        color: Color(0x8C000000),
        offset: Offset(0, 30),
        blurRadius: 60,
        spreadRadius: -22,
      ),
    ],
    shadowCard: [
      BoxShadow(
        color: Color(0x66000000),
        offset: Offset(0, 12),
        blurRadius: 28,
        spreadRadius: -18,
      ),
    ],
  );

  @override
  SproutColors copyWith({
    Color? paper,
    Color? card,
    Color? ink,
    Color? inkSoft,
    Color? hair,
    Color? navy,
    Color? navyDeep,
    Color? income,
    Color? incomeTint,
    Color? expense,
    Color? expenseTint,
    Color? gold,
    Color? goldTint,
    Color? plum,
    Color? plumTint,
    Color? slate,
    Color? slateTint,
    List<BoxShadow>? shadowPhone,
    List<BoxShadow>? shadowCard,
  }) {
    return SproutColors(
      paper: paper ?? this.paper,
      card: card ?? this.card,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      hair: hair ?? this.hair,
      navy: navy ?? this.navy,
      navyDeep: navyDeep ?? this.navyDeep,
      income: income ?? this.income,
      incomeTint: incomeTint ?? this.incomeTint,
      expense: expense ?? this.expense,
      expenseTint: expenseTint ?? this.expenseTint,
      gold: gold ?? this.gold,
      goldTint: goldTint ?? this.goldTint,
      plum: plum ?? this.plum,
      plumTint: plumTint ?? this.plumTint,
      slate: slate ?? this.slate,
      slateTint: slateTint ?? this.slateTint,
      shadowPhone: shadowPhone ?? this.shadowPhone,
      shadowCard: shadowCard ?? this.shadowCard,
    );
  }

  @override
  SproutColors lerp(ThemeExtension<SproutColors>? other, double t) {
    if (other is! SproutColors) return this;
    return SproutColors(
      paper: Color.lerp(paper, other.paper, t)!,
      card: Color.lerp(card, other.card, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      hair: Color.lerp(hair, other.hair, t)!,
      navy: Color.lerp(navy, other.navy, t)!,
      navyDeep: Color.lerp(navyDeep, other.navyDeep, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeTint: Color.lerp(incomeTint, other.incomeTint, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseTint: Color.lerp(expenseTint, other.expenseTint, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldTint: Color.lerp(goldTint, other.goldTint, t)!,
      plum: Color.lerp(plum, other.plum, t)!,
      plumTint: Color.lerp(plumTint, other.plumTint, t)!,
      slate: Color.lerp(slate, other.slate, t)!,
      slateTint: Color.lerp(slateTint, other.slateTint, t)!,
      shadowPhone: BoxShadow.lerpList(shadowPhone, other.shadowPhone, t)!,
      shadowCard: BoxShadow.lerpList(shadowCard, other.shadowCard, t)!,
    );
  }
}

/// Convenience accessor: `context.sproutColors.income`, etc.
extension SproutColorsX on BuildContext {
  SproutColors get sproutColors => Theme.of(this).extension<SproutColors>()!;
}
