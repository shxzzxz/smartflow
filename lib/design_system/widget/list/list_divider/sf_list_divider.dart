part of '../sf_list.dart';

/// Directional horizontal rule for separating rows inside a surface.
class SfListDivider extends StatelessWidget {
  const SfListDivider({
    super.key,
    this.indent = AppSpacing.space16,
    this.endIndent = AppSpacing.space16,
    this.thickness = AppListTokens.dividerThickness,
    this.color,
  }) : assert(indent >= 0),
       assert(endIndent >= 0),
       assert(thickness > 0);

  final double indent, endIndent, thickness;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent, end: endIndent),
      child: ColoredBox(
        color:
            color ??
            (MediaQuery.highContrastOf(context)
                ? colors.outline
                : colors.outlineVariant.withValues(
                    alpha: AppListTokens.dividerOpacity,
                  )),
        child: SizedBox(width: double.infinity, height: thickness),
      ),
    );
  }
}
