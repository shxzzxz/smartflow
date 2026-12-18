import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';
import '../../../token/component.dart';
import '../../../token/motion.dart';
import '../../../token/spacing.dart';
import '../../action/button/sf_button.dart';
import '../../action/button/sf_button_style.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../overlay_surface.dart';

/// 展示 [SfBottomSheet]，保留当前导航器的作用域，取消返回 null。
Future<T?> showSfBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = false,
  bool barrierDismissible = true,
  bool enableDrag = true,
  BoxConstraints? constraints,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: useRootNavigator,
  useSafeArea: true,
  isScrollControlled: true,
  isDismissible: barrierDismissible,
  enableDrag: enableDrag,
  constraints: constraints,
  showDragHandle: false,
  elevation: 0,
  backgroundColor: Colors.transparent,
  barrierColor: overlayScrim(context),
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: AppMotion.bottomEnter,
          reverseDuration: AppMotion.bottomExit,
          curve: AppMotion.dialogDecelerate,
          reverseCurve: FlippedCurve(AppMotion.overlayExit),
        ),
  builder: builder,
);

@immutable
class SfSheetAction<T> {
  const SfSheetAction({
    required this.value,
    required this.label,
    this.icon,
    this.enabled = true,
    this.tone = SfActionTone.neutral,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool enabled;
  final SfActionTone tone;
}

/// 默认按内容高度展示。传入 height 或 heightFactor 固定高度，比例 1 占满可用高度。
/// 可展开面板的滚动内容通过 PrimaryScrollController 与拖拽联动。
class SfBottomSheet<T> extends StatelessWidget {
  const SfBottomSheet({
    super.key,
    required Widget this.child,
    this.title,
    this.leading,
    this.trailing,
    this.footer,
    this.showDragHandle = true,
    this.material = SfSurfaceFinish.auto,
    this.height,
    this.heightFactor,
    this.expandable = false,
    this.scrollable = false,
  }) : items = null,
       cancelLabel = null,
       assert(
         height == null || (height > 0 && heightFactor == null && !expandable),
       ),
       assert(heightFactor == null || (heightFactor > 0 && heightFactor <= 1));

  const SfBottomSheet.actions({
    super.key,
    required List<SfSheetAction<T>> this.items,
    this.title,
    this.cancelLabel = '取消',
    this.showDragHandle = true,
    this.material = SfSurfaceFinish.auto,
  }) : child = null,
       leading = null,
       trailing = null,
       footer = null,
       height = null,
       heightFactor = null,
       expandable = false,
       scrollable = true;

  final String? title, cancelLabel;
  final List<SfSheetAction<T>>? items;
  final Widget? leading, trailing, footer, child;
  final bool showDragHandle, expandable;

  /// 为普通内容提供滚动容器。已有 ListView 等滚动控件时由子组件管理。
  final bool scrollable;
  final SfSurfaceFinish material;
  final double? height, heightFactor;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      duration: media.disableAnimations
          ? Duration.zero
          : AppMotion.durationFast,
      curve: AppMotion.curveDecelerate,
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (expandable) {
              final initial =
                  heightFactor ?? AppComponentTokens.sheetInitialHeightFactor;
              return DraggableScrollableSheet(
                expand: false,
                initialChildSize: initial,
                minChildSize: initial,
                snap: true,
                shouldCloseOnMinExtent: false,
                builder: (context, controller) => PrimaryScrollController(
                  controller: controller,
                  child: _surface(context, controller),
                ),
              );
            }
            return SizedBox(
              height: heightFactor == null
                  ? height
                  : constraints.maxHeight * heightFactor!,
              child: _surface(context, null),
            );
          },
        ),
      ),
    );
  }

  Widget _surface(BuildContext context, ScrollController? controller) {
    final colors = Theme.of(context).colorScheme;
    final body =
        child ??
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in items!)
              ListTile(
                enabled: item.enabled,
                leading: item.icon == null ? null : Icon(item.icon),
                title: Text(item.label),
                textColor: switch (item.tone) {
                  SfActionTone.danger => colors.error,
                  SfActionTone.primary => colors.primary,
                  SfActionTone.neutral => colors.onSurface,
                },
                iconColor: item.tone == SfActionTone.danger
                    ? colors.error
                    : null,
                onTap: item.enabled
                    ? () => Navigator.of(context).pop<T>(item.value)
                    : null,
              ),
          ],
        );
    return OverlaySurface(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppComponentTokens.overlayRadius),
        ),
      ),
      material: material,
      backgroundColor: Theme.of(context).bottomSheetTheme.modalBackgroundColor,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showDragHandle) _SheetHandle(controller: controller),
            if (title != null || leading != null || trailing != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space16,
                  vertical: AppSpacing.space8,
                ),
                child: Row(
                  spacing: AppSpacing.space8,
                  children: [
                    if (leading != null || trailing != null)
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: leading,
                        ),
                      ),
                    if (title != null)
                      Flexible(
                        flex: 2,
                        child: Center(
                          child: Semantics(
                            header: true,
                            child: Text(
                              title!,
                              style: context.appTextStyles.sectionTitle,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    if (leading != null || trailing != null)
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: trailing,
                        ),
                      ),
                  ],
                ),
              ),
            Flexible(
              fit: expandable || heightFactor != null || height != null
                  ? FlexFit.tight
                  : FlexFit.loose,
              child: scrollable
                  ? SingleChildScrollView(
                      controller: controller,
                      physics: expandable
                          ? const AlwaysScrollableScrollPhysics()
                          : null,
                      child: body,
                    )
                  : body,
            ),
            ?footer,
            if (cancelLabel != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.space16),
                child: SfButton(
                  label: cancelLabel!,
                  style: const SfButtonStyle.secondary(),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 可展开模式将指示条上的拖动交给同一滚动位置，复用列表的速度和停靠规则。
class _SheetHandle extends StatefulWidget {
  const _SheetHandle({required this.controller});

  final ScrollController? controller;

  @override
  State<_SheetHandle> createState() => _SheetHandleState();
}

class _SheetHandleState extends State<_SheetHandle> {
  Drag? _drag;

  @override
  Widget build(BuildContext context) {
    final handle = Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.space12),
        width: AppComponentTokens.sheetHandleWidth,
        height: AppSpacing.space4,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(
            alpha: AppComponentTokens.mutedOutlineOpacity,
          ),
          borderRadius: BorderRadius.circular(AppSpacing.space4),
        ),
      ),
    );
    final controller = widget.controller;
    if (controller == null) return handle;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onVerticalDragStart: (details) {
        if (controller.hasClients) {
          _drag = controller.position.drag(details, () => _drag = null);
        }
      },
      onVerticalDragUpdate: (details) => _drag?.update(details),
      onVerticalDragEnd: (details) => _drag?.end(details),
      onVerticalDragCancel: () => _drag?.cancel(),
      child: handle,
    );
  }
}
