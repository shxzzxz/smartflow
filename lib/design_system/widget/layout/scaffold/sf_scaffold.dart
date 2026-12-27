import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_appearance_theme.dart';
import 'package:smartflow/design_system/token/appearance.dart';
import 'package:smartflow/design_system/widget/navigation/page_header/app_page_header_background_scope.dart';

/// SmartFlow 页面骨架，保留 Flutter Scaffold 的原生布局与交互行为。
class SfScaffold extends StatelessWidget {
  const SfScaffold({
    super.key,
    this.body,
    this.appBar,
    this.backgroundColor,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.extendBody = false,
    this.resizeToAvoidBottomInset,
  });

  final Widget? body;
  final PreferredSizeWidget? appBar;
  final Color? backgroundColor;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool extendBody;
  final bool? resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) => _ScaffoldBackground(
    color: backgroundColor,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: appBar,
      body: body == null
          ? null
          : Builder(
              builder: (context) => AppPageHeaderBackgroundScope(
                topInset: MediaQuery.paddingOf(context).top,
                child: body!,
              ),
            ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      extendBody: extendBody,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    ),
  );
}

class _ScaffoldBackground extends StatelessWidget {
  const _ScaffoldBackground({required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appearance =
        theme.extension<AppAppearanceTheme>() ??
        const AppAppearanceTheme(backgroundStyle: SfPageBackgroundStyle.solid);
    return CustomPaint(
      painter: _PageBackgroundPainter(
        background: color ?? theme.colorScheme.surface,
        tint: appearance.gradientColor,
        secondaryTint: appearance.secondaryGradientColor,
        tertiaryTint: appearance.tertiaryGradientColor,
        depth: appearance.gradientDepth,
        range: appearance.gradientRange,
        style: appearance.backgroundStyle,
        maxOpacity: theme.brightness == Brightness.dark
            ? AppAppearanceTokens.darkGradientOpacity
            : AppAppearanceTokens.lightGradientOpacity,
      ),
      child: child,
    );
  }
}

class _PageBackgroundPainter extends CustomPainter {
  const _PageBackgroundPainter({
    required this.background,
    required this.tint,
    required this.secondaryTint,
    required this.tertiaryTint,
    required this.depth,
    required this.range,
    required this.style,
    required this.maxOpacity,
  });

  final Color background;
  final Color tint;
  final Color secondaryTint;
  final Color tertiaryTint;
  final double depth;
  final double range;
  final SfPageBackgroundStyle style;
  final double maxOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRect(bounds);
    canvas.drawRect(bounds, Paint()..color = background);
    if (style != SfPageBackgroundStyle.solid && depth > 0 && !size.isEmpty) {
      _paintGlow(
        canvas,
        color: tint,
        center: Offset.zero,
        width: size.width * AppAppearanceTokens.primaryGradientWidth,
        height: size.height * range * AppAppearanceTokens.primaryGradientHeight,
        opacity: depth * maxOpacity,
      );
      if (style == SfPageBackgroundStyle.multiGlow) {
        _paintGlow(
          canvas,
          color: secondaryTint,
          center: Offset(
            size.width,
            size.height * AppAppearanceTokens.secondaryGradientTop,
          ),
          width: size.width * AppAppearanceTokens.secondaryGradientWidth,
          height:
              size.height * range * AppAppearanceTokens.secondaryGradientHeight,
          opacity:
              depth * maxOpacity * AppAppearanceTokens.secondaryGradientOpacity,
        );
        _paintGlow(
          canvas,
          color: tertiaryTint,
          center: Offset(0, size.height),
          width: size.width * AppAppearanceTokens.tertiaryGradientWidth,
          height:
              size.height * range * AppAppearanceTokens.tertiaryGradientHeight,
          opacity:
              depth * maxOpacity * AppAppearanceTokens.tertiaryGradientOpacity,
        );
      }
    }
    canvas.restore();
  }

  void _paintGlow(
    Canvas canvas, {
    required Color color,
    required Offset center,
    required double width,
    required double height,
    required double opacity,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(width, height);
    canvas.drawRect(
      const Rect.fromLTRB(-1, -1, 1, 1),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          1,
          AppAppearanceTokens.gradientOpacityFactors
              .map((factor) => color.withValues(alpha: opacity * factor))
              .toList(growable: false),
          AppAppearanceTokens.gradientStops,
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PageBackgroundPainter oldDelegate) =>
      background != oldDelegate.background ||
      tint != oldDelegate.tint ||
      secondaryTint != oldDelegate.secondaryTint ||
      tertiaryTint != oldDelegate.tertiaryTint ||
      depth != oldDelegate.depth ||
      range != oldDelegate.range ||
      style != oldDelegate.style ||
      maxOpacity != oldDelegate.maxOpacity;
}
