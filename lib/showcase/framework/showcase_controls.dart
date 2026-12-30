import 'package:flutter/material.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';

class ShowcasePropertyNames extends InheritedWidget {
  const ShowcasePropertyNames({
    required this.visible,
    required super.child,
    super.key,
  });

  final bool visible;

  static String? description(BuildContext context, String? property) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ShowcasePropertyNames>();
    return scope?.visible == true ? property : null;
  }

  @override
  bool updateShouldNotify(ShowcasePropertyNames oldWidget) =>
      visible != oldWidget.visible;
}

/// 预览参数复用设置行，属性名用于对应生产组件的公开契约。
class ShowcaseChoice<T> extends StatelessWidget {
  const ShowcaseChoice({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.property,
    this.controlKey,
    super.key,
  });

  final String label;
  final String? property;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final Key? controlKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.space4),
    child: SfListItem.select<T>(
      key: controlKey,
      title: label,
      description: ShowcasePropertyNames.description(context, property),
      value: value,
      options: [
        for (final entry in options.entries)
          SfSelectOption(value: entry.key, label: entry.value),
      ],
      onChanged: onChanged,
    ),
  );
}

class ShowcaseToggle extends StatelessWidget {
  const ShowcaseToggle({
    required this.label,
    required this.value,
    required this.onChanged,
    this.property,
    super.key,
  });

  final String label;
  final String? property;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.space4),
    child: SfListItem.toggle(
      title: label,
      description: ShowcasePropertyNames.description(context, property),
      value: value,
      onChanged: onChanged,
    ),
  );
}

class ShowcaseStepper extends StatelessWidget {
  const ShowcaseStepper({
    required this.label,
    required this.value,
    required this.onChanged,
    this.property,
    this.min,
    this.max,
    this.step = 1,
    super.key,
  });

  final String label;
  final String? property;
  final int value, step;
  final int? min, max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.space4),
    child: SfListItem(
      title: label,
      description: ShowcasePropertyNames.description(context, property),
      trailing: SfStepper(
        semanticLabel: label,
        size: SfStepperSize.small,
        value: value,
        min: min,
        max: max,
        step: step,
        onChanged: onChanged,
      ),
    ),
  );
}

class ShowcaseSlider extends StatelessWidget {
  const ShowcaseSlider({
    required this.label,
    required this.property,
    required this.value,
    required this.max,
    this.min = 0,
    required this.onChanged,
    this.unit = 'dp',
    this.controlKey,
    super.key,
  });

  final String label;
  final String property;
  final double value;
  final double max;
  final double min;
  final String unit;
  final ValueChanged<double> onChanged;
  final Key? controlKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.space4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SfListItem(
          title: label,
          description: ShowcasePropertyNames.description(context, property),
          trailing: Text(
            '${value.round()} $unit',
            style: context.appTextStyles.formValueEmphasis.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space16,
            AppSpacing.space4,
            AppSpacing.space16,
            AppSpacing.space12,
          ),
          child: SfSlider(
            key: controlKey,
            style: const SfSliderStyle(variant: SfSliderVariant.slim),
            value: value,
            min: min,
            max: max,
            showValueIndicator: true,
            semanticLabel: label,
            valueFormatter: (v) => '${v.round()} $unit',
            onChanged: (value) => onChanged(value.roundToDouble()),
          ),
        ),
      ],
    ),
  );
}
