import 'package:flutter/animation.dart';

abstract final class AppMotion {
  static const durationFast = Duration(milliseconds: 150);
  static const durationStandard = Duration(milliseconds: 200);
  static const curveDecelerate = Curves.easeOutCubic;
}
