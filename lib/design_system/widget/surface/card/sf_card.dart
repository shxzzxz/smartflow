import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';
import '../../../token/component.dart';
import '../../../token/radius.dart';
import '../../../token/spacing.dart';
import '../../list/sf_list.dart';
import '../surface/sf_surface.dart';
import '../surface_material/sf_surface_material.dart';

enum SfCardVariant {
  filled(SfSurfaceShadow.low),
  outlined(SfSurfaceShadow.none),
  elevated(SfSurfaceShadow.medium);

  const SfCardVariant(this.shadow);
  final SfSurfaceShadow shadow;
}

@immutable
class SfCardStyle {
  const SfCardStyle({
    this.material = SfSurfaceFinish.auto,
    this.materialBackdrop = true,
    this.radius = AppRadius.radiusXl,
    this.backgroundColor,
    this.foregroundColor,
    this.gradient,
    this.borderColor,
    this.shadow,
    this.titleStyle,
  }) : assert(radius >= 0);

  final SfSurfaceFinish material;
  final bool materialBackdrop;
  final double radius;
  final Color? backgroundColor, foregroundColor, borderColor;
  final Gradient? gradient;
  final SfSurfaceShadow? shadow;
  final TextStyle? titleStyle;

  SfSurfaceStyle _surface(BuildContext context, SfCardVariant variant) {
    final colors = Theme.of(context).colorScheme;
    final outlined = variant == SfCardVariant.outlined;
    return SfSurfaceStyle(
      radius: radius,
      material: material.resolve(
        context,
        automatic: outlined ? SfSurfaceFinish.flat : SfSurfaceFinish.soft,
      ),
      materialBackdrop: materialBackdrop,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      gradient: gradient,
      borderColor:
          borderColor ??
          (outlined
              ? colors.outlineVariant.withValues(
                  alpha: AppComponentTokens.mutedOutlineOpacity,
                )
              : null),
      shadow: shadow ?? variant.shadow,
    );
  }
}

/// 内容区域默认留白 16dp。已有内部留白的行、网格和图表可自行指定 padding。
class SfCard extends StatelessWidget {
  const SfCard({
    super.key,
    required this.child,
    this.title,
    this.description,
    this.trailing,
    this.onTitleTap,
    this.titleActionIcon,
    this.headerPadding = const EdgeInsets.fromLTRB(
      AppSpacing.space16,
      AppSpacing.space16,
      AppSpacing.space16,
      0,
    ),
    this.padding = const EdgeInsets.all(AppSpacing.space16),
    this.variant = SfCardVariant.filled,
    this.style = const SfCardStyle(),
    this.enabled = true,
    this.onTap,
    this.onLongPress,
    this.pressFeedback = SfPressFeedback.tint,
  }) : assert(
         title != null ||
             (description == null && trailing == null && onTitleTap == null),
       ),
       assert(titleActionIcon == null || onTitleTap != null);

  final Widget child;
  final String? title, description;
  final Widget? trailing;
  final VoidCallback? onTitleTap, onTap, onLongPress;
  final IconData? titleActionIcon;
  final EdgeInsetsGeometry headerPadding, padding;
  final SfCardVariant variant;
  final SfCardStyle style;
  final bool enabled;
  final SfPressFeedback pressFeedback;

  @override
  Widget build(BuildContext context) {
    final text = context.appTextStyles;
    final colors = Theme.of(context).colorScheme;
    Widget body = padding == EdgeInsets.zero
        ? child
        : Padding(padding: padding, child: child);
    if (title case final title?) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SfSectionHeader(
            title: title,
            description: description,
            trailing: trailing,
            onTap: onTitleTap,
            titleActionIcon: titleActionIcon,
            style: SfSectionHeaderStyle(
              wrapTrailing: true,
              padding: headerPadding,
              titleStyle: (style.titleStyle ?? text.subsectionTitleStrong)
                  .copyWith(color: style.foregroundColor),
              descriptionStyle: text.listSupporting.copyWith(
                color: style.foregroundColor ?? colors.onSurfaceVariant,
              ),
            ),
          ),
          body,
        ],
      );
    }
    return SfSurface(
      style: style._surface(context, variant),
      enabled: enabled,
      onTap: onTap,
      onLongPress: onLongPress,
      pressFeedback: pressFeedback,
      child: body,
    );
  }
}
