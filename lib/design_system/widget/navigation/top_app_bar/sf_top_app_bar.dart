import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as m show ButtonStyle, IconButton;
import 'package:flutter/rendering.dart';
import 'package:remixicon/remixicon.dart';

import '../../../theme/sf_button_theme.dart';
import '../../../token/motion.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import 'package:smartflow/design_system/widget/action/button/sf_button_style.dart';
import 'package:smartflow/design_system/widget/action/icon_button/sf_icon_button.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/theme/app_chrome_theme.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/header.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/surface/frosted_surface/app_frosted_surface.dart';
import 'package:smartflow/design_system/widget/navigation/top_app_bar/sf_top_app_bar_appearance_scope.dart';
import 'package:smartflow/design_system/widget/navigation/top_app_bar/sf_top_app_bar_control_surface.dart';
import 'package:smartflow/design_system/widget/navigation/top_app_bar/sf_top_app_bar_background_scope.dart';

enum SfTopAppBarTitleAlignment { page, remainingSpace, start }

/// 将大标题的 [scrollController] 同时交给下方列表，滚动时标题折叠到工具栏。
class SfTopAppBar extends StatelessWidget {
  const SfTopAppBar({
    required String this.title,
    super.key,
    this.subtitle,
    this.showBackButton = true,
    this.onBack,
    this.leading,
    this.actions = const [],
    this.bottom,
    this.titleAlignment = SfTopAppBarTitleAlignment.page,
    this.material = SfSurfaceFinish.auto,
  }) : titleContent = null,
       singleRow = false,
       large = false,
       scrollController = null;

  const SfTopAppBar.large({
    required String this.title,
    super.key,
    this.subtitle,
    this.showBackButton = true,
    this.onBack,
    this.leading,
    this.actions = const [],
    this.bottom,
    this.titleAlignment = SfTopAppBarTitleAlignment.start,
    this.material = SfSurfaceFinish.auto,
    this.scrollController,
  }) : titleContent = null,
       singleRow = true,
       large = true;

  const SfTopAppBar.custom({
    required Widget this.titleContent,
    super.key,
    this.showBackButton = true,
    this.onBack,
    this.leading,
    this.actions = const [],
    this.bottom,
    this.singleRow = false,
    this.titleAlignment = SfTopAppBarTitleAlignment.page,
    this.material = SfSurfaceFinish.auto,
  }) : title = null,
       subtitle = null,
       large = false,
       scrollController = null;

  final String? title, subtitle;
  final Widget? titleContent, leading, bottom;
  final List<Widget> actions;
  final bool showBackButton, singleRow, large;
  final VoidCallback? onBack;
  final SfTopAppBarTitleAlignment titleAlignment;
  final SfSurfaceFinish material;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final controller = scrollController;
    if (controller == null) return _buildBar(context, 0);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final offset = controller.hasClients
            ? controller.position.pixels
            : controller.initialScrollOffset;
        final fraction = (offset / AppHeaderTokens.collapseDistance).clamp(
          0.0,
          1.0,
        );
        return _buildBar(
          context,
          AppMotion.dialogDecelerate.transform(fraction),
        );
      },
    );
  }

  Widget _buildBar(BuildContext context, double collapse) {
    final theme = AppChromeTheme.of(context);
    final finish = material.resolve(
      context,
      automatic: theme.usesGlassHeader
          ? SfSurfaceFinish.glass
          : SfSurfaceFinish.flat,
    );
    final appearance = theme.copyWith(
      headerStyle: finish == SfSurfaceFinish.glass
          ? AppChromeStyle.frostedGlass
          : AppChromeStyle.classic,
    );
    final colors = Theme.of(context).colorScheme;
    final showBack =
        showBackButton &&
        (onBack != null || (Navigator.maybeOf(context)?.canPop() ?? false));

    final left =
        leading ??
        (showBack
            ? SfIconButton(
                icon: Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? RemixIcons.arrow_right_s_line
                      : RemixIcons.arrow_left_s_line,
                ),
                tooltip: '返回',
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              )
            : null);

    final leadingControl = left == null
        ? const SizedBox.shrink()
        : SfTopAppBarControlSurface(
            borderRadius: AppHeaderTokens.controlRadius,
            child: IconButtonTheme(
              data: IconButtonThemeData(
                style: _headerIconButtonStyle.copyWith(
                  foregroundColor: WidgetStatePropertyAll(
                    Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              child: _barButtons(left),
            ),
          );
    final centerContent =
        titleContent ??
        (large && collapse == 0
            ? const SizedBox.shrink()
            : ExcludeSemantics(
                excluding: large && collapse < .5,
                child: Opacity(
                  opacity: large ? collapse : 1,
                  child: _buildTitle(context),
                ),
              ));
    final trailingControls = actions.isEmpty
        ? const SizedBox.shrink()
        : _barButtons(_HeaderActions(actions: actions));

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppHeaderTokens.minHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppHeaderTokens.edgeInset,
          vertical: AppHeaderTokens.verticalInset,
        ),
        child: titleAlignment != SfTopAppBarTitleAlignment.page
            ? Row(
                children: [
                  leadingControl,
                  if (left != null)
                    const SizedBox(width: AppHeaderTokens.titleActionGap),
                  Expanded(
                    child: Align(
                      alignment:
                          titleAlignment == SfTopAppBarTitleAlignment.start
                          ? AlignmentDirectional.centerStart
                          : Alignment.center,
                      child: centerContent,
                    ),
                  ),
                  if (actions.isNotEmpty)
                    const SizedBox(width: AppHeaderTokens.titleActionGap),
                  trailingControls,
                ],
              )
            : _HeaderLayout(
                textDirection: Directionality.of(context),
                keepCenterComplete: titleContent != null,
                forceSingleRow: singleRow,
                leading: leadingControl,
                center: centerContent,
                trailing: trailingControls,
              ),
      ),
    );
    return SfTopAppBarAppearanceScope(
      appearance: appearance,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -SfTopAppBarBackgroundScope.topInsetOf(context),
            bottom: 0,
            left: 0,
            right: 0,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (finish == SfSurfaceFinish.glass)
                  AppFrostedSurface(
                    variant: AppFrostedSurfaceVariant.background,
                    borderRadius: AppSpacing.space0,
                    glass: appearance.headerBackgroundGlass,
                    child: const SizedBox.expand(),
                  )
                else
                  SfSurfaceLayer(
                    material: finish,
                    backdrop: true,
                    shape: const RoundedRectangleBorder(),
                    color: colors.surfaceContainerLowest,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: colors.outlineVariant.withValues(
                              alpha: AppComponentTokens.mutedOutlineOpacity,
                            ),
                            width: AppComponentTokens.outlineWidth,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (large)
                  ColoredBox(
                    color: colors.surfaceContainerHigh.withValues(
                      alpha:
                          collapse *
                          AppComponentTokens.frostedBackgroundBottomOpacity,
                    ),
                  ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              content,
              if (large && collapse < 1)
                ClipRect(
                  child: Align(
                    alignment: AlignmentDirectional.bottomStart,
                    heightFactor: 1 - collapse,
                    child: ExcludeSemantics(
                      excluding: collapse >= .5,
                      child: Opacity(
                        opacity: 1 - collapse,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppHeaderTokens.edgeInset,
                            vertical: AppSpacing.space8,
                          ),
                          child: _buildTitle(context, expanded: true),
                        ),
                      ),
                    ),
                  ),
                ),
              ?bottom,
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTitle(BuildContext context, {bool expanded = false}) {
    final start = expanded || titleAlignment == SfTopAppBarTitleAlignment.start;
    final subtitle = this.subtitle;
    final textStyles = context.appTextStyles;
    return Column(
      crossAxisAlignment: start
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title!,
          textAlign: start ? TextAlign.start : TextAlign.center,
          style: expanded
              ? Theme.of(context).textTheme.headlineMedium
              : textStyles.pageTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: AppHeaderTokens.subtitleGap),
          Text(
            subtitle,
            textAlign: start ? TextAlign.start : TextAlign.center,
            style: textStyles.pageSubtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

/// 只在导航与操作槽内应用紧凑样式，标题、页签与底部扩展区独立布局。
Widget _barButtons(Widget child) => SfButtonTheme.merge(
  family: SfButtonFamily.icon,
  data: const SfButtonThemeData(
    style: SfIconButtonStyle.borderless(
      constraints: BoxConstraints.tightFor(
        width: AppHeaderTokens.iconButtonSize,
        height: AppHeaderTokens.iconButtonSize,
      ),
      colors: SfButtonColors(tone: SfActionTone.primary),
      cornerRadius: AppHeaderTokens.controlRadius,
      iconSize: AppHeaderTokens.iconSize,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  ),
  child: SfButtonTheme.merge(
    data: const SfButtonThemeData(
      style: SfButtonStyle.borderless(
        constraints: BoxConstraints(
          minWidth: AppHeaderTokens.iconButtonSize,
          minHeight: AppHeaderTokens.iconButtonSize,
        ),
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.space8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        maxLines: 1,
        cornerRadius: AppRadius.radiusFull,
      ),
    ),
    child: child,
  ),
);

/// 页头图标按钮的共享样式，几何参数由页头 token 提供。
final m.ButtonStyle _headerIconButtonStyle = m.IconButton.styleFrom(
  iconSize: AppHeaderTokens.iconSize,
  fixedSize: const Size.square(AppHeaderTokens.iconButtonSize),
  minimumSize: const Size.square(AppHeaderTokens.iconButtonSize),
  maximumSize: const Size.square(AppHeaderTokens.iconButtonSize),
  padding: EdgeInsets.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  visualDensity: VisualDensity.standard,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppHeaderTokens.controlRadius),
  ),
);

/// 兜底约束操作区尺寸，避免页面塞入未按页头规格声明的图标按钮。
class _HeaderActions extends StatelessWidget {
  const _HeaderActions({required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SfTopAppBarControlSurface(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppHeaderTokens.actionGroupInset,
        ),
        child: IconButtonTheme(
          data: IconButtonThemeData(
            style: _headerIconButtonStyle.copyWith(
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                return states.contains(WidgetState.disabled)
                    ? colors.onSurface.withValues(
                        alpha: AppComponentTokens.disabledContentOpacity,
                      )
                    : colors.primary;
              }),
            ),
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0)
                  SizedBox(
                    width: AppComponentTokens.outlineWidth,
                    height: AppHeaderTokens.actionDividerHeight,
                    child: ColoredBox(
                      color: colors.outlineVariant.withValues(
                        alpha: AppComponentTokens.mutedOutlineOpacity,
                      ),
                    ),
                  ),
                actions[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 两侧按较宽的一组对称留空；默认允许换行，单行模式由核心内容适配宽度。
class _HeaderLayout extends MultiChildRenderObjectWidget {
  _HeaderLayout({
    required this.textDirection,
    required this.keepCenterComplete,
    required this.forceSingleRow,
    required Widget leading,
    required Widget center,
    required Widget trailing,
  }) : super(children: [leading, center, trailing]);

  final TextDirection textDirection;
  final bool keepCenterComplete;
  final bool forceSingleRow;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderHeaderLayout(
    textDirection: textDirection,
    keepCenterComplete: keepCenterComplete,
    forceSingleRow: forceSingleRow,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderHeaderLayout renderObject,
  ) {
    renderObject.update(textDirection, keepCenterComplete, forceSingleRow);
  }
}

class _HeaderParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderHeaderLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _HeaderParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _HeaderParentData> {
  _RenderHeaderLayout({
    required TextDirection textDirection,
    required bool keepCenterComplete,
    required bool forceSingleRow,
  }) : _textDirection = textDirection,
       _keepCenterComplete = keepCenterComplete,
       _forceSingleRow = forceSingleRow;

  TextDirection _textDirection;
  bool _keepCenterComplete;
  bool _forceSingleRow;

  void update(
    TextDirection direction,
    bool keepCenterComplete,
    bool forceSingleRow,
  ) {
    if (_textDirection == direction &&
        _keepCenterComplete == keepCenterComplete &&
        _forceSingleRow == forceSingleRow) {
      return;
    }
    _textDirection = direction;
    _keepCenterComplete = keepCenterComplete;
    _forceSingleRow = forceSingleRow;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _HeaderParentData) {
      child.parentData = _HeaderParentData();
    }
  }

  ({Size size, List<Offset> offsets}) _computeLayout(
    BoxConstraints constraints,
    Size Function(RenderBox, BoxConstraints) layout,
  ) {
    assert(constraints.hasBoundedWidth, '页头需要有界的页面宽度');
    final width = constraints.maxWidth;
    final leading = firstChild!;
    final center = childAfter(leading)!;
    final trailing = childAfter(center)!;
    final sideConstraints = BoxConstraints(maxWidth: width / 2);
    final left = layout(leading, sideConstraints);
    final right = layout(trailing, sideConstraints);
    final sideWidth = math.max(left.width, right.width);
    final gap = sideWidth == 0 ? 0.0 : AppHeaderTokens.titleActionGap;
    final centerWidth = math.max(0.0, width - (sideWidth + gap) * 2);
    var middle = layout(
      center,
      BoxConstraints(maxWidth: _forceSingleRow ? centerWidth : width),
    );
    final secondRow =
        !_forceSingleRow &&
        middle.width > centerWidth &&
        (_keepCenterComplete ||
            centerWidth < AppHeaderTokens.minimumCenterWidth);
    if (!secondRow && middle.width > centerWidth) {
      middle = layout(center, BoxConstraints(maxWidth: centerWidth));
    }
    final sideHeight = math.max(left.height, right.height);
    final contentHeight = secondRow
        ? sideHeight + AppHeaderTokens.titleActionGap + middle.height
        : math.max(sideHeight, middle.height);
    final size = constraints.constrain(Size(width, contentHeight));
    final rowHeight = secondRow ? sideHeight : size.height;
    final rtl = _textDirection == TextDirection.rtl;
    return (
      size: size,
      offsets: [
        Offset(rtl ? width - left.width : 0, (rowHeight - left.height) / 2),
        Offset(
          (width - middle.width) / 2,
          secondRow
              ? sideHeight + AppHeaderTokens.titleActionGap
              : (rowHeight - middle.height) / 2,
        ),
        Offset(rtl ? 0 : width - right.width, (rowHeight - right.height) / 2),
      ],
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _computeLayout(
    constraints,
    (child, childConstraints) => child.getDryLayout(childConstraints),
  ).size;

  @override
  void performLayout() {
    final result = _computeLayout(constraints, (child, childConstraints) {
      child.layout(childConstraints, parentUsesSize: true);
      return child.size;
    });
    size = result.size;
    var child = firstChild;
    for (final offset in result.offsets) {
      (child!.parentData! as _HeaderParentData).offset = offset;
      child = childAfter(child);
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
