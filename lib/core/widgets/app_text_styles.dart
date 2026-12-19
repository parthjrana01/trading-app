import 'package:material_ui/material_ui.dart';

/// Shared text styles for dense numeric UI (docs/DESIGN.md §1).
abstract final class AppTextStyles {
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  /// Stock symbol: 15 / w600.
  static const TextStyle symbol = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  /// Company name and other secondary labels: 12 / w400.
  static const TextStyle caption = TextStyle(fontSize: 12);

  /// Prices and money: 15 / w600, fixed-width digits.
  static const TextStyle price = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );

  /// Change and change %: 12 / w500, fixed-width digits.
  static const TextStyle change = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );

  /// Large headline numbers (balance, total P&L).
  static const TextStyle hero = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );

  /// Any style with fixed-width digits added.
  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: _tabular);
}
