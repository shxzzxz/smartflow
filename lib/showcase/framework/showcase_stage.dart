import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/colors.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';

enum ShowcaseBackground { dots, card, accent, landscape }

/// 预览和固定示例共用同一背景，便于比较材质的采样范围。
class ShowcaseStage extends StatelessWidget {
  const ShowcaseStage({
    super.key,
    this.background = ShowcaseBackground.card,
    this.padding = const EdgeInsets.all(AppSpacing.space16),
    required this.child,
  });
  final ShowcaseBackground background;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.radiusXl),
      child: ColoredBox(
        color: background == ShowcaseBackground.accent
            ? colors.primary
            : colors.surfaceContainerLowest,
        child: CustomPaint(
          painter: switch (background) {
            ShowcaseBackground.dots => _DotGrid(
              colors.onSurfaceVariant.withValues(alpha: .22),
            ),
            ShowcaseBackground.landscape => const _Landscape(),
            _ => null,
          },
          child: Padding(
            padding: padding,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

Widget showcaseGroup(
  String title,
  List<Widget> rows, {
  ShowcaseBackground background = ShowcaseBackground.card,
  EdgeInsetsGeometry padding = const EdgeInsets.all(AppSpacing.space16),
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: AppSpacing.space8,
  children: [
    SfSectionHeader(title: title),
    ShowcaseStage(
      background: background,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space12,
        children: rows,
      ),
    ),
  ],
);

Widget showcasePair(Widget first, Widget second) => LayoutBuilder(
  builder: (context, constraints) {
    if (constraints.maxWidth < MediaQuery.textScalerOf(context).scale(240)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space12,
        children: [first, second],
      );
    }
    return Row(
      spacing: AppSpacing.space12,
      children: [
        Expanded(child: first),
        Expanded(child: second),
      ],
    );
  },
);

class _DotGrid extends CustomPainter {
  const _DotGrid(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const step = AppSpacing.space16;
    final dot = Paint()..color = color;
    final inset = (size.width % step + step) / 2;
    for (var y = AppSpacing.space8; y < size.height; y += step) {
      for (var x = inset; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), .85, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid oldDelegate) => color != oldDelegate.color;
}

/// 离线矢量风景，山脊和日轮在透明表面下形成清晰的明暗分界。
class _Landscape extends CustomPainter {
  const _Landscape();
  @override
  void paint(Canvas canvas, Size size) {
    final sky = Offset.zero & size;
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.chart7, AppColors.chart7Dark, AppColors.chart2Dark],
      ).createShader(sky);
    canvas.drawRect(sky, paint);
    paint.shader = null;
    canvas.drawCircle(
      Offset(size.width * .71, size.height * .3),
      size.shortestSide * .22,
      paint..color = AppColors.chart4Dark,
    );
    canvas.save();
    canvas.scale(size.width, size.height);
    void ridge(Path path, Color color) {
      path
        ..lineTo(1, 1)
        ..lineTo(0, 1)
        ..close();
      paint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color, Color.lerp(color, AppColors.neutral10, .62)!],
      ).createShader(const Rect.fromLTWH(0, .18, 1, .82));
      canvas.drawPath(path, paint);
    }

    ridge(
      Path()
        ..moveTo(0, .32)
        ..lineTo(.14, .14)
        ..lineTo(.29, .42)
        ..lineTo(.45, .23)
        ..lineTo(.64, .57)
        ..lineTo(.89, .18)
        ..lineTo(1, .31),
      AppColors.chart7.withValues(alpha: .62),
    );
    ridge(
      Path()
        ..moveTo(0, .16)
        ..cubicTo(.25, .2, .34, .84, .72, .61)
        ..lineTo(1, .34),
      AppColors.chart7.withValues(alpha: .76),
    );
    ridge(
      Path()
        ..moveTo(0, .58)
        ..cubicTo(.2, .41, .36, 1.14, .84, .55)
        ..lineTo(1, .42),
      AppColors.chart1,
    );
    ridge(
      Path()
        ..moveTo(0, .93)
        ..cubicTo(.49, .61, .58, 1.21, 1, .57),
      AppColors.neutral10.withValues(alpha: .7),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Landscape oldDelegate) => false;
}
