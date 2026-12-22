import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:remixicon/remixicon.dart';

import '../../theme/app_text_styles.dart';
import '../../token/component.dart';
import '../../token/elevation.dart';
import '../../token/form.dart';
import '../../token/motion.dart';
import '../../token/radius.dart';
import '../../token/spacing.dart';
import '../../token/typography.dart';
import '../../util/app_disabled_opacity.dart';
import '../action/button/sf_button.dart';
import '../action/button/sf_button_style.dart';
import '../action/icon_button/sf_icon_button.dart';
import '../list/section_header/app_section_header.dart';
import '../menu/sf_menu.dart';
import '../selection/switch/sf_switch.dart';
import '../surface/surface_material/sf_surface_material.dart';
import 'controlled_form_field/sf_controlled_form_field.dart';

export 'controlled_form_field/sf_controlled_form_field.dart';

part 'form_section/sf_form_section.dart';
part 'form_item/sf_form_item.dart';
part 'field_surface.dart';
part 'text_field/sf_text_field.dart';
part 'select_field/sf_select_field.dart';
part 'search_field/sf_search_field.dart';

enum SfFormLayout { horizontal, vertical }

enum SfSupportingPlacement { content, label }

enum SfFieldVariant { auto, plain, filled, outlined }

enum SfClearButtonMode { never, focused, always }

enum SfFieldSize {
  small(36, AppSpacing.space12, 10, AppTypography.fontSizeSm),
  medium(44, AppSpacing.space14, AppRadius.radiusLg, AppTypography.fontSizeMd),
  large(
    52,
    AppSpacing.space16,
    AppRadius.radiusXl,
    AppTypography.fontSizeMdLarge,
  );

  const SfFieldSize(this.height, this.padding, this.radius, this.fontSize);
  final double height, padding, radius, fontSize;
}

Duration _motion(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

class _FormScope extends InheritedWidget {
  const _FormScope({
    required this.enabled,
    required super.child,
    this.section,
    this.embedded = false,
  });
  final SfFormSection? section;
  final bool enabled, embedded;

  static _FormScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FormScope>();

  @override
  bool updateShouldNotify(_FormScope oldWidget) =>
      section != oldWidget.section ||
      enabled != oldWidget.enabled ||
      embedded != oldWidget.embedded;
}

/// 保持子树位置稳定，切换可用状态时保留焦点节点、表单初值和编辑内容。
class _FormInteraction extends StatelessWidget {
  const _FormInteraction({required this.enabled, required this.child});
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    excluding: !enabled,
    child: IgnorePointer(
      ignoring: !enabled,
      child: AppDisabledOpacity.boundary(
        context,
        enabled: enabled,
        child: child,
      ),
    ),
  );
}
