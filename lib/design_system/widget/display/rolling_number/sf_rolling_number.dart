import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../token/motion.dart';

enum SfNumberAnimation { roll, fade, none }

enum SfNumberDirection { auto, up, down }

/// Displays a formatted number and animates the digits that change.
class SfRollingNumber extends StatefulWidget {
  const SfRollingNumber({
    super.key,
    required this.value,
    this.formatter,
    this.textStyle,
    this.animation = SfNumberAnimation.roll,
    this.direction = SfNumberDirection.auto,
    this.duration,
    this.curve,
    this.animateOnMount = false,
    this.semanticsLabel,
  });

  final num value;
  final String Function(num)? formatter;
  final TextStyle? textStyle;
  final SfNumberAnimation animation;
  final SfNumberDirection direction;
  final Duration? duration;
  final Curve? curve;
  final bool animateOnMount;
  final String? semanticsLabel;

  @override
  State<SfRollingNumber> createState() => _SfRollingNumberState();
}

class _SfRollingNumberState extends State<SfRollingNumber> {
  static final _digit = RegExp(r'^\p{Nd}$', unicode: true);
  static const _separators = {'.', ',', '٫'};

  late String _text = _format();
  late bool _animateIn = widget.animateOnMount;
  bool _increasing = true;
  (TextStyle, TextScaler, Locale?)? _measureKey;
  final _measuredDigits = <String>{};
  double _width = 0;

  String _format() =>
      widget.formatter?.call(widget.value) ?? widget.value.toString();

  @override
  void didUpdateWidget(SfRollingNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    final text = _format();
    _animateIn = text != _text;
    if (_animateIn) _increasing = widget.value >= oldWidget.value;
    _text = text;
  }

  int _decimalIndex(List<String> glyphs) {
    final index = glyphs.lastIndexWhere(_separators.contains);
    if (index < 0) return glyphs.length;
    final separator = glyphs[index];
    final following = glyphs.skip(index + 1).takeWhile(_digit.hasMatch).length;
    if (following == 0) return glyphs.length;
    if (widget.formatter == null || separator == '٫') return index;
    final earlier = glyphs.take(index).where(_separators.contains);
    // A lone separator before three digits can also be a grouping mark.
    if (earlier.contains(separator) || (following == 3 && earlier.isEmpty)) {
      return glyphs.length;
    }
    return index;
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.duration ?? AppMotion.numberRoll;
    final animation =
        MediaQuery.disableAnimationsOf(context) || duration <= Duration.zero
        ? SfNumberAnimation.none
        : widget.animation;
    final sign = switch (widget.direction) {
      SfNumberDirection.up => 1.0,
      SfNumberDirection.down => -1.0,
      SfNumberDirection.auto => _increasing ? 1.0 : -1.0,
    };
    final inherited = DefaultTextStyle.of(
      context,
    ).style.merge(widget.textStyle);
    final style = inherited.copyWith(
      fontFeatures: [
        ...?inherited.fontFeatures,
        const FontFeature.tabularFigures(),
      ],
    );
    final glyphs = _text.characters.toList();
    final decimal = _decimalIndex(glyphs);
    var integerPlace = glyphs.take(decimal).where(_digit.hasMatch).length;
    var fractionPlace = -1;
    final width = _digitWidth(context, style, glyphs.where(_digit.hasMatch));
    final children = <Widget>[];
    for (var index = 0; index < glyphs.length;) {
      final glyph = glyphs[index];
      if (_digit.hasMatch(glyph)) {
        children.add(
          _RollingDigit(
            key: ValueKey(index < decimal ? integerPlace-- : fractionPlace--),
            digit: glyph,
            width: width,
            style: style,
            animation: animation,
            sign: sign,
            duration: duration,
            curve: widget.curve ?? AppMotion.numberDecelerate,
            animateIn: _animateIn,
          ),
        );
        index++;
      } else {
        final start = index++;
        while (index < glyphs.length && !_digit.hasMatch(glyphs[index])) {
          index++;
        }
        children.add(Text(glyphs.getRange(start, index).join(), style: style));
      }
    }
    return Semantics(
      label: widget.semanticsLabel ?? _text,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          textDirection: TextDirection.ltr,
          children: children,
        ),
      ),
    );
  }

  double _digitWidth(
    BuildContext context,
    TextStyle style,
    Iterable<String> digits,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    final key = (style, scaler, locale);
    if (key != _measureKey) {
      _measureKey = key;
      _measuredDigits.clear();
      _width = 0;
    }
    // Measure each glyph once per typography setting, even for proportional fonts.
    final missing = {
      if (_measuredDigits.isEmpty) ...'0123456789'.split(''),
      ...digits,
    }..removeAll(_measuredDigits);
    if (missing.isEmpty) return _width;
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      locale: locale,
    );
    for (final digit in missing) {
      painter.text = TextSpan(text: digit, style: style);
      painter.layout();
      _width = math.max(_width, painter.width);
    }
    painter.dispose();
    _measuredDigits.addAll(missing);
    return _width;
  }
}

class _RollingDigit extends StatefulWidget {
  const _RollingDigit({
    required super.key,
    required this.digit,
    required this.width,
    required this.style,
    required this.animation,
    required this.sign,
    required this.duration,
    required this.curve,
    required this.animateIn,
  });

  final String digit;
  final double width, sign;
  final TextStyle style;
  final SfNumberAnimation animation;
  final Duration duration;
  final Curve curve;
  final bool animateIn;

  @override
  State<_RollingDigit> createState() => _RollingDigitState();
}

class _RollingDigitState extends State<_RollingDigit>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, value: 1);
  _DigitPose? _outgoing;
  late _DigitPose _incoming;
  late Curve _curve = widget.curve;
  double _sign = 0;

  @override
  void initState() {
    super.initState();
    _incoming = _DigitPose(widget.digit, 1, 0);
    if (widget.animateIn && widget.animation != SfNumberAnimation.none) {
      _start();
    }
  }

  @override
  void didUpdateWidget(_RollingDigit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animation == SfNumberAnimation.none) {
      _controller.value = 1;
      _incoming = _DigitPose(widget.digit, 1, 0);
      _outgoing = null;
    } else if (widget.digit != oldWidget.digit) {
      final progress = _progress;
      final poses = [
        _incoming.at(progress, 1, 0),
        if (progress < 1)
          if (_outgoing case final outgoing?) outgoing.at(progress, 0, -_sign),
      ];
      // Preserve the visible pose on retargeting, including digit reversals.
      final incoming = poses
          .where((pose) => pose.digit == widget.digit)
          .firstOrNull;
      final outgoing = poses
          .where((pose) => pose.digit != widget.digit)
          .reduce((a, b) => a.opacity >= b.opacity ? a : b);
      _start(outgoing: outgoing, incoming: incoming);
    }
  }

  double get _progress => _curve.transform(_controller.value).clamp(0.0, 1.0);

  void _start({_DigitPose? outgoing, _DigitPose? incoming}) {
    _curve = widget.curve;
    _sign = widget.animation == SfNumberAnimation.roll ? widget.sign : 0;
    _outgoing = outgoing;
    _incoming = incoming ?? _DigitPose(widget.digit, 0, _sign);
    _controller.duration = widget.duration;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _text(String digit) => Text(
    digit,
    maxLines: 1,
    softWrap: false,
    textAlign: TextAlign.center,
    style: widget.style,
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    child: AnimatedBuilder(
      animation: _controller,
      child: _text(widget.digit),
      builder: (context, child) {
        if (_controller.isCompleted) return child!;
        final progress = _progress;
        return ClipRect(
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_outgoing case final outgoing?)
                Positioned.fill(
                  child: _paint(
                    outgoing.at(progress, 0, -_sign),
                    _text(outgoing.digit),
                  ),
                ),
              _paint(_incoming.at(progress, 1, 0), child!),
            ],
          ),
        );
      },
    ),
  );

  Widget _paint(_DigitPose pose, Widget child) => Opacity(
    opacity: pose.opacity,
    child: FractionalTranslation(
      translation: Offset(0, pose.offset),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .002)
          ..rotateX(-pose.offset * (25 * math.pi / 180)),
        child: child,
      ),
    ),
  );
}

class _DigitPose {
  const _DigitPose(this.digit, this.opacity, this.offset);

  final String digit;
  final double opacity, offset;

  _DigitPose at(double t, double targetOpacity, double targetOffset) =>
      _DigitPose(
        digit,
        opacity + (targetOpacity - opacity) * t,
        offset + (targetOffset - offset) * t,
      );
}
