part of '../sf_form.dart';

enum SfFormSectionVariant { filled, outlined, plain }

enum SfFormDivider { none, inset, full }

@immutable
class SfFormSectionStyle {
  const SfFormSectionStyle({
    this.material = SfSurfaceFinish.auto,
    this.background,
    this.borderColor,
    this.dividerColor,
    this.radius = AppRadius.radiusXl,
  });
  final SfSurfaceFinish material;
  final Color? background, borderColor, dividerColor;
  final double radius;
}

class SfFormSection extends StatelessWidget {
  const SfFormSection({
    super.key,
    required this.children,
    this.title,
    this.description,
    this.trailing,
    this.variant = SfFormSectionVariant.filled,
    this.divider = SfFormDivider.none,
    this.layout = SfFormLayout.horizontal,
    this.labelWidth = AppFormTokens.labelWidth,
    this.labelAlign = TextAlign.start,
    this.contentAlignment,
    this.spacing = AppSpacing.space4,
    this.padding,
    this.enabled = true,
    this.style = const SfFormSectionStyle(),
  }) : assert(labelWidth >= 0),
       assert(spacing >= 0);

  final List<Widget> children;
  final String? title, description;
  final Widget? trailing;
  final SfFormSectionVariant variant;
  final SfFormDivider divider;
  final SfFormLayout layout;
  final double labelWidth, spacing;
  final TextAlign labelAlign;
  final TextAlign? contentAlignment;
  final EdgeInsetsGeometry? padding;
  final bool enabled;
  final SfFormSectionStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final active = enabled && (_FormScope.of(context)?.enabled ?? true);
    final plain = variant == SfFormSectionVariant.plain;
    final filled = variant == SfFormSectionVariant.filled;
    final contrast = MediaQuery.highContrastOf(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(plain ? 0 : style.radius),
    );
    final material = style.material.resolve(
      context,
      automatic: filled ? SfSurfaceFinish.soft : SfSurfaceFinish.flat,
    );
    final insets =
        padding ??
        (plain
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(
                horizontal: AppSpacing.space16,
                vertical: AppSpacing.space12,
              ));
    final rule = divider == SfFormDivider.none
        ? SizedBox(height: spacing)
        : Divider(
            height: math.max(spacing, AppComponentTokens.outlineWidth),
            indent:
                divider == SfFormDivider.inset &&
                    layout == SfFormLayout.horizontal
                ? labelWidth
                : 0,
            thickness: AppComponentTokens.outlineWidth,
            color:
                style.dividerColor ??
                (contrast ? colors.outline : colors.outlineVariant),
          );
    return _FormScope(
      enabled: active,
      section: this,
      child: _FormInteraction(
        enabled: active,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null || description != null || trailing != null) ...[
              if (title != null)
                SfSectionHeader(
                  title: title!,
                  description: description,
                  trailing: trailing,
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        description ?? '',
                        style: context.appTextStyles.formSupporting,
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              const SizedBox(height: AppSpacing.space8),
            ],
            DecoratedBox(
              decoration: ShapeDecoration(
                shape: shape,
                shadows: filled && !contrast
                    ? [
                        BoxShadow(
                          color: colors.shadow.withValues(
                            alpha: AppElevation.surfaceShadowOpacity,
                          ),
                          blurRadius: AppElevation.surfaceShadowBlur,
                          offset: AppElevation.surfaceShadowOffset,
                        ),
                      ]
                    : null,
              ),
              child: SfSurfaceLayer(
                shape: shape,
                material: plain ? SfSurfaceFinish.flat : material,
                backdrop: !plain,
                color: plain
                    ? Colors.transparent
                    : style.background ?? colors.surfaceContainerLowest,
                child: Material(
                  type: MaterialType.transparency,
                  shape: shape.copyWith(
                    side: !plain && (!filled || contrast)
                        ? BorderSide(
                            color:
                                style.borderColor ??
                                (contrast
                                    ? colors.outline
                                    : colors.outlineVariant),
                          )
                        : BorderSide.none,
                  ),
                  child: Padding(
                    padding: insets,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < children.length; i++) ...[
                          if (i > 0) rule,
                          children[i],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
