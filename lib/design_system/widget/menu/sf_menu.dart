import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:remixicon/remixicon.dart';

import '../../theme/app_text_styles.dart';
import '../../token/component.dart';
import '../../token/header.dart';
import '../../token/motion.dart';
import '../../token/spacing.dart';
import '../../token/typography.dart';
import '../action/button/sf_button.dart';
import '../action/button/sf_button_style.dart';
import '../action/icon_button/sf_icon_button.dart';
import '../action/press_feedback/sf_press_feedback.dart';
import '../overlay/overlay_surface.dart';
import '../selection/switch/sf_switch.dart';
import '../surface/surface_material/sf_surface_material.dart';

part 'popup_menu/sf_popup_menu.dart';
part 'select_menu/sf_select_menu.dart';
part 'sf_menu_item.dart';
part 'menu_anchor.dart';
part 'menu_panel.dart';
part 'menu_row.dart';

enum SfMenuAlignment { auto, start, center, end }

enum SfMenuPosition { auto, above, below }

@immutable
class SfMenuColors {
  const SfMenuColors({
    this.background,
    this.foreground,
    this.selected,
    this.selectedBackground,
    this.danger,
  });

  final Color? background, foreground, selected, selectedBackground, danger;
}

@immutable
class SfMenuStyle {
  const SfMenuStyle({
    this.material = SfSurfaceFinish.auto,
    this.minWidth,
    this.maxWidth,
    this.maxHeight,
    this.cornerRadius = AppComponentTokens.menuRadius,
    this.colors = const SfMenuColors(),
  }) : assert(minWidth == null || minWidth >= 0),
       assert(maxWidth == null || maxWidth > 0),
       assert(minWidth == null || maxWidth == null || minWidth <= maxWidth),
       assert(maxHeight == null || maxHeight > 0),
       assert(cornerRadius >= 0);

  final SfSurfaceFinish material;
  final double? minWidth, maxWidth, maxHeight;
  final double cornerRadius;
  final SfMenuColors colors;
}

Duration _duration(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
