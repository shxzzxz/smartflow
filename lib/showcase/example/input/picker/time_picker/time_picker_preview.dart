import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

class TimePickerPlayground extends StatefulWidget {
  const TimePickerPlayground({super.key});

  @override
  State<TimePickerPlayground> createState() => _TimePickerPlaygroundState();
}

class _TimePickerPlaygroundState extends State<TimePickerPlayground> {
  var _use24HourFormat = true;
  var _precision = SfTimePickerPrecision.minute;
  var _time = const SfTimeValue(hour: 9, minute: 30);

  String get _formattedTime {
    final hour = _use24HourFormat
        ? _time.hour.toString().padLeft(2, '0')
        : ((_time.hour + 11) % 12 + 1).toString();
    final minute = _precision == SfTimePickerPrecision.hour
        ? ''
        : ':${_time.minute.toString().padLeft(2, '0')}';
    final second = _precision == SfTimePickerPrecision.second
        ? ':${_time.second.toString().padLeft(2, '0')}'
        : '';
    final period = !_use24HourFormat ? (_time.hour < 12 ? ' 上午' : ' 下午') : '';
    return '$hour$minute$second$period';
  }

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SfTimePicker(
          value: _time,
          use24HourFormat: _use24HourFormat,
          precision: _precision,
          onChanged: (value) => setState(() => _time = value),
        ),
        Text(
          '当前时间：$_formattedTime',
          style: context.appTextStyles.formValueEmphasis,
        ),
        OutlinedButton(onPressed: _open, child: const Text('打开确认弹窗')),
      ],
    ),
    controls: [
      ShowcaseToggle(
        label: '24 小时制',
        property: 'use24HourFormat',
        value: _use24HourFormat,
        onChanged: (value) => setState(() => _use24HourFormat = value),
      ),
      ShowcaseChoice<SfTimePickerPrecision>(
        label: '精度',
        property: 'precision',
        value: _precision,
        options: const {
          SfTimePickerPrecision.hour: '时',
          SfTimePickerPrecision.minute: '时分',
          SfTimePickerPrecision.second: '时分秒',
        },
        onChanged: (value) => setState(() {
          _precision = value;
          _time = _time.withPrecision(value);
        }),
      ),
    ],
  );

  Future<void> _open() async {
    final value = await showSfTimePicker(
      context: context,
      initialTime: _time,
      use24HourFormat: _use24HourFormat,
      precision: _precision,
      useRootNavigator: false,
    );
    if (value != null && mounted) setState(() => _time = value);
  }
}

class TimePickerPreview extends StatefulWidget {
  const TimePickerPreview({super.key});

  @override
  State<TimePickerPreview> createState() => _TimePickerPreviewState();
}

class _TimePickerPreviewState extends State<TimePickerPreview> {
  var _time = const SfTimeValue(hour: 13, minute: 25);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton(
        onPressed: () async {
          final value = await showSfTimePicker(
            context: context,
            initialTime: _time,
            use24HourFormat: false,
            useRootNavigator: false,
          );
          if (value != null && mounted) setState(() => _time = value);
        },
        child: const Text('12 小时制确认选择'),
      ),
      Text(
        '当前时间：${(_time.hour + 11) % 12 + 1}:'
        '${_time.minute.toString().padLeft(2, '0')} '
        '${_time.hour < 12 ? '上午' : '下午'}',
      ),
    ],
  );
}
