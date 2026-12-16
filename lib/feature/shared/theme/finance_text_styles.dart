import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/typography.dart';

extension FinanceTextStyleContext on BuildContext {
  FinanceTextStyles get financeTextStyles =>
      FinanceTextStyles._(Theme.of(this));
}

class FinanceTextStyles {
  FinanceTextStyles._(this._theme);

  final ThemeData _theme;

  TextStyle get calendarCellAmount => _theme.textTheme.bodySmall!.copyWith(
    fontSize: AppTypography.fontSizeMicro,
    fontWeight: AppTypography.emphasisWeight,
  );

  TextStyle get amountHero => _theme.textTheme.headlineSmall!.copyWith(
    fontSize: AppTypography.fontSize2xl,
    fontWeight: AppTypography.strongWeight,
    height: 1,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  TextStyle get amountPrimary => _theme.textTheme.titleLarge!.copyWith(
    fontWeight: AppTypography.titleWeight,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  TextStyle get amountDisplay => _theme.textTheme.headlineMedium!.copyWith(
    fontWeight: AppTypography.strongWeight,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  TextStyle get amountList => _theme.textTheme.titleSmall!.copyWith(
    fontSize: AppTypography.fontSizeMd,
    fontWeight: AppTypography.emphasisWeight,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  TextStyle get transactionTitle => _theme.textTheme.titleSmall!.copyWith(
    color: _theme.colorScheme.onSurface,
    fontSize: AppTypography.fontSizeMd,
    fontWeight: AppTypography.emphasisWeight,
    height: AppTypography.lineHeightTitle,
  );

  TextStyle get transactionAmount =>
      amountList.copyWith(height: AppTypography.lineHeightTitle);

  TextStyle get transactionSupporting => _theme.textTheme.bodySmall!.copyWith(
    color: _theme.colorScheme.onSurfaceVariant,
    fontSize: AppTypography.fontSizeXs,
    fontWeight: AppTypography.bodyWeight,
    height: AppTypography.lineHeightSupporting,
  );

  TextStyle get transactionBadge => _theme.textTheme.labelSmall!.copyWith(
    fontSize: AppTypography.fontSizeXs,
    fontWeight: AppTypography.emphasisWeight,
    height: AppTypography.lineHeightTight,
    letterSpacing: AppTypography.letterSpacingTight,
  );

  TextStyle get amountCompact => _theme.textTheme.bodySmall!.copyWith(
    fontSize: AppTypography.fontSizeXs,
    fontWeight: AppTypography.emphasisWeight,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  TextStyle get calendarSummaryAmount => _theme.textTheme.bodySmall!.copyWith(
    fontSize: AppTypography.fontSizeSm,
    fontWeight: AppTypography.titleWeight,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
