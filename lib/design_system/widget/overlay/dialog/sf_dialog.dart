import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';
import '../../../theme/sf_button_theme.dart';
import '../../../token/component.dart';
import '../../../token/motion.dart';
import '../../../token/spacing.dart';
import '../../action/button/button_face.dart';
import '../../action/button/sf_button.dart';
import '../../action/button/sf_button_style.dart';
import '../../form/sf_form.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../overlay_surface.dart';

part 'dialog_route.dart';
part 'dialog_shortcuts.dart';

enum SfDialogAlignment {
  auto,
  center,
  bottom;

  bool _atBottom(Size window) => switch (this) {
    auto =>
      window.width < AppComponentTokens.dialogWideBreakpoint &&
          window.height > window.width,
    center => false,
    bottom => true,
  };
}

@immutable
class SfDialogStyle {
  const SfDialogStyle({
    this.material = SfSurfaceFinish.auto,
    this.backgroundColor,
    this.cornerRadius = AppComponentTokens.overlayRadius,
    this.maxWidth = AppComponentTokens.dialogMaxWidth,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.space20,
      AppSpacing.space24,
      AppSpacing.space20,
      AppSpacing.space20,
    ),
    this.titleStyle,
    this.descriptionStyle,
    this.actionSpacing,
  }) : assert(maxWidth > 0),
       assert(cornerRadius >= 0),
       assert(actionSpacing == null || actionSpacing >= 0);

  final SfSurfaceFinish material;
  final Color? backgroundColor;
  final double cornerRadius, maxWidth;
  final EdgeInsetsGeometry padding;
  final TextStyle? titleStyle, descriptionStyle;
  final double? actionSpacing;
}

/// 调用方决定何时关闭对话框。空回调表示禁用。
@immutable
class SfDialogAction {
  const SfDialogAction({
    required this.label,
    required this.onPressed,
    this.tone,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final SfActionTone? tone;
  final bool loading;

  SfButton _button({required bool primary}) {
    final colors = SfButtonColors(
      tone: tone ?? (primary ? SfActionTone.primary : SfActionTone.neutral),
    );
    return SfButton(
      label: label,
      onPressed: onPressed,
      loading: loading,
      style: primary
          ? SfButtonStyle.primary(colors: colors)
          : SfButtonStyle.secondary(colors: colors),
    );
  }
}

/// 配合 [showSfDialog] 使用。长内容独立滚动，底部操作区保持可见。
class SfDialog extends StatelessWidget {
  const SfDialog({
    super.key,
    this.icon,
    this.title,
    this.description,
    this.child,
    this.primaryAction,
    this.secondaryAction,
    this.neutralAction,
    this.footer,
    this.style = const SfDialogStyle(),
  }) : assert(
         footer == null ||
             (primaryAction == null &&
                 secondaryAction == null &&
                 neutralAction == null),
       );

  final Widget? icon, child, footer;
  final String? title, description;
  final SfDialogAction? primaryAction, secondaryAction, neutralAction;
  final SfDialogStyle style;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final dialog = route is _SfDialogRoute ? route : null;
    final bottom = (dialog?.placement ?? SfDialogAlignment.auto)._atBottom(
      MediaQuery.sizeOf(context),
    );
    final reduce = MediaQuery.disableAnimationsOf(context);
    final theme = DialogTheme.of(context);
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(style.cornerRadius),
    );
    final buttons = [
      if (primaryAction != null) primaryAction!._button(primary: true),
      if (neutralAction != null) neutralAction!._button(primary: false),
      if (secondaryAction != null) secondaryAction!._button(primary: false),
    ];
    final content = [
      if (icon != null) Center(child: icon),
      if (title != null)
        Semantics(
          namesRoute: true,
          header: true,
          child: Text(
            title!,
            textAlign: TextAlign.center,
            style:
                style.titleStyle ??
                theme.titleTextStyle ??
                context.appTextStyles.sectionTitle,
          ),
        ),
      if (description != null)
        Text(
          description!,
          textAlign: TextAlign.center,
          style:
              style.descriptionStyle ??
              theme.contentTextStyle ??
              Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
      ?child,
    ];
    final actions =
        footer ?? (buttons.isEmpty ? null : _DialogButtons(buttons));
    final surface = OverlaySurface(
      material: style.material,
      backgroundColor: style.backgroundColor ?? theme.backgroundColor,
      shape: shape,
      child: Padding(
        padding: style.padding,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final gap =
                style.actionSpacing ??
                (constraints.maxHeight < AppSpacing.space48 * 3
                    ? AppSpacing.space8
                    : AppSpacing.space24);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (content.isNotEmpty)
                  Flexible(
                    child: SingleChildScrollView(
                      primary: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.space8,
                        children: content,
                      ),
                    ),
                  ),
                if (actions != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight:
                          constraints.maxHeight * (content.isEmpty ? 1 : .7),
                    ),
                    child: SingleChildScrollView(
                      primary: false,
                      padding: EdgeInsets.only(top: content.isEmpty ? 0 : gap),
                      child: actions,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
    return Dialog(
      shape: shape,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      alignment: bottom ? Alignment.bottomCenter : Alignment.center,
      constraints: BoxConstraints(maxWidth: style.maxWidth),
      insetPadding: const EdgeInsets.all(AppSpacing.space16),
      insetAnimationDuration: reduce ? Duration.zero : AppMotion.durationFast,
      insetAnimationCurve: AppMotion.curveDecelerate,
      child: dialog == null
          ? surface
          : dialog.animateSurface(surface, bottom, reduce),
    );
  }
}

class _DialogButtons extends StatelessWidget {
  const _DialogButtons(this.buttons);
  final List<SfButton> buttons;

  // 按实际按钮主题和系统字号测量，避免按字符数量估算中英文宽度。
  bool _fits(BuildContext context, SfButton button, double width) {
    final face = SfButtonFace(
      context,
      SfButtonFamily.button,
      button.style,
      null,
      button.loading,
    );
    final style = face.materialStyle();
    final padding = style.padding!.resolve({})!;
    final indicator = button.loading
        ? AppComponentTokens.loadingIndicatorSize + face.spacing
        : 0;
    final painter = TextPainter(
      text: TextSpan(text: button.label, style: style.textStyle!.resolve({})),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final fits =
        !painter.didExceedMaxLines &&
        painter.width + padding.horizontal + indicator <= width;
    painter.dispose();
    return fits;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppSpacing.space12;
      final width = (constraints.maxWidth - gap) / 2;
      if (buttons.length == 2 &&
          buttons.every((button) => _fits(context, button, width))) {
        return Row(
          spacing: gap,
          children: [
            for (final button in buttons.reversed) Expanded(child: button),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: buttons,
      );
    },
  );
}
