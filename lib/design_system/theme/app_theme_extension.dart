import 'package:flutter/material.dart';

import '../token/colors.dart';

@immutable
class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  const AppThemeExtension({
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.chart1,
    required this.chart2,
    required this.chart3,
    required this.chart4,
    required this.chart5,
    required this.chart6,
    required this.chart7,
    required this.chart8,
    required this.chartOther,
  });

  factory AppThemeExtension.light() {
    return const AppThemeExtension(
      success: AppColors.success,
      warning: AppColors.warning,
      danger: AppColors.danger,
      info: AppColors.info,
      chart1: AppColors.chart1,
      chart2: AppColors.chart2,
      chart3: AppColors.chart3,
      chart4: AppColors.chart4,
      chart5: AppColors.chart5,
      chart6: AppColors.chart6,
      chart7: AppColors.chart7,
      chart8: AppColors.chart8,
      chartOther: AppColors.chartOther,
    );
  }

  factory AppThemeExtension.dark() {
    return const AppThemeExtension(
      success: AppColors.successDark,
      warning: AppColors.warningDark,
      danger: AppColors.dangerDark,
      info: AppColors.infoDark,
      chart1: AppColors.chart1Dark,
      chart2: AppColors.chart2Dark,
      chart3: AppColors.chart3Dark,
      chart4: AppColors.chart4Dark,
      chart5: AppColors.chart5Dark,
      chart6: AppColors.chart6Dark,
      chart7: AppColors.chart7Dark,
      chart8: AppColors.chart8Dark,
      chartOther: AppColors.chartOtherDark,
    );
  }

  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color chart1;
  final Color chart2;
  final Color chart3;
  final Color chart4;
  final Color chart5;
  final Color chart6;
  final Color chart7;
  final Color chart8;
  final Color chartOther;

  @override
  AppThemeExtension copyWith({
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    Color? chart1,
    Color? chart2,
    Color? chart3,
    Color? chart4,
    Color? chart5,
    Color? chart6,
    Color? chart7,
    Color? chart8,
    Color? chartOther,
  }) {
    return AppThemeExtension(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      chart1: chart1 ?? this.chart1,
      chart2: chart2 ?? this.chart2,
      chart3: chart3 ?? this.chart3,
      chart4: chart4 ?? this.chart4,
      chart5: chart5 ?? this.chart5,
      chart6: chart6 ?? this.chart6,
      chart7: chart7 ?? this.chart7,
      chart8: chart8 ?? this.chart8,
      chartOther: chartOther ?? this.chartOther,
    );
  }

  @override
  AppThemeExtension lerp(
    covariant ThemeExtension<AppThemeExtension>? other,
    double t,
  ) {
    if (other is! AppThemeExtension) {
      return this;
    }

    return AppThemeExtension(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
      chart1: Color.lerp(chart1, other.chart1, t)!,
      chart2: Color.lerp(chart2, other.chart2, t)!,
      chart3: Color.lerp(chart3, other.chart3, t)!,
      chart4: Color.lerp(chart4, other.chart4, t)!,
      chart5: Color.lerp(chart5, other.chart5, t)!,
      chart6: Color.lerp(chart6, other.chart6, t)!,
      chart7: Color.lerp(chart7, other.chart7, t)!,
      chart8: Color.lerp(chart8, other.chart8, t)!,
      chartOther: Color.lerp(chartOther, other.chartOther, t)!,
    );
  }
}
