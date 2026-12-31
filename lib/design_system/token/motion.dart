import 'package:flutter/animation.dart';

abstract final class AppMotion {
  static const chartUpdate = Duration(milliseconds: 380);
  static const chartDecelerate = Cubic(.18, .88, .24, 1);
  static const numberRoll = Duration(milliseconds: 280);
  static const numberDecelerate = Cubic(.22, 1, .36, 1);
  static const listExpand = Duration(milliseconds: 280);
  static const listCollapse = Duration(milliseconds: 220);
  static const listArrow = Duration(milliseconds: 240);
  static const listPress = Cubic(.2, 0, 0, 1);
  static const listRelease = Cubic(.22, 1.18, .4, 1);
  static const swipeResponse = .28;
  static const formPress = Duration(milliseconds: 100);
  static const formExit = Duration(milliseconds: 180);
  static const searchExpand = Duration(milliseconds: 280);
  static const menuEnter = Duration(milliseconds: 240);
  static const menuFade = Duration(milliseconds: 120);
  static const dialogEnter = Duration(milliseconds: 240);
  static const bottomEnter = Duration(milliseconds: 320);
  static const bottomExit = Duration(milliseconds: 180);
  static const bottomSpring = Cubic(.22, 1.28, .4, 1);
  static const dialogDecelerate = Cubic(.2, .8, .2, 1);
  static const overlayExit = Cubic(.4, 0, .9, .6);
  static const durationFast = Duration(milliseconds: 150);
  static const durationStandard = Duration(milliseconds: 200);
  static const curveDecelerate = Curves.easeOutCubic;
}
