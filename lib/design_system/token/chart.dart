abstract final class SfChartGeometry {
  static const double primaryPlotHeight = 180;
  static const double secondaryPlotHeight = 148;
  static const double donutPlotHeight = 176;
  static const double barWidthMin = 1;
  static const double barWidthMax = 14;
  static const double barWidthRatio = .48;
  static const double groupedBarGap = 2;
  static const double lineWidth = 2.5;
  static const List<int> dashedLinePattern = [6, 4];
  static const List<int> dottedLinePattern = [2, 3];
  static const double lineDotRadius = 3;
  static const double lineDotStrokeWidth = 2;
  static const double lineDotMinSpacing = 14;
  static const double trendLineMinSlotWidth = 8.5;
  static const double trendBarMinSlotWidth = 10;
  static const double gridLineWidth = 1;
  static const double gridLineOpacity = .45;
  static const double zeroLineOpacity = .9;
  static const double areaFillOpacity = .23;
  static const double areaFadeOpacity = .015;
  static const double barEndOpacity = .72;
  static const double hiddenLegendMarkerOpacity = .35;
  static const double hiddenLegendLabelOpacity = .55;
  static const double donutWidthRatio = .4;
  static const double sliceGap = 3;
  static const double sliceCornerRadius = 4;
  static const double selectedSliceBump = 5;
  static const double dimmedSliceOpacity = .55;
  static const double centerInsetRatio = 1.55;
  static const double legendMarkerWidth = 18;
  static const double legendMarkerSize = 10;
  static const double leftAxisReservedWidth = 60;
  static const double leftAxisMinReservedWidth = 20;
  static const double leftAxisLabelGap = 6;
  static const double expandIconSize = 18;
  static const double expandButtonVisualSize = 32;
  static const double expandButtonHitSize = 44;
  static const double legendItemHeight = 32;
  static const double bottomAxisBaseReservedHeight = 28;
  static const int defaultAxisLabelLimit = 5;
  static const int weekdayAxisLabelLimit = 7;
  static const double adaptiveAxisLabelMinSpacing = 56;
  static const int adaptiveAxisLabelLimitMax = 10;

  static int adaptiveAxisLabelLimit(double width) {
    if (!width.isFinite || width <= 0) return defaultAxisLabelLimit;
    return (width / adaptiveAxisLabelMinSpacing)
        .floor()
        .clamp(2, adaptiveAxisLabelLimitMax)
        .toInt();
  }
}

/// 热力底色透明度区间。强度按 0..1 线性映射到 [minAlpha, maxAlpha]。
/// 上限保持在浅色区间，避免格子铺成实色块压掉格内文字。
abstract final class AppHeatScale {
  static const double minAlpha = .08;
  static const double maxAlpha = .42;

  static double alphaForIntensity(double intensity) {
    return minAlpha + (maxAlpha - minAlpha) * intensity.clamp(0.0, 1.0);
  }
}
