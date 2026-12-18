import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';

class CheckboxPreview extends StatefulWidget {
  const CheckboxPreview({super.key});
  @override
  State<CheckboxPreview> createState() => _CheckboxPreviewState();
}

class _CheckboxPreviewState extends State<CheckboxPreview> {
  final _selected = {'餐饮'};
  static const _items = ['餐饮', '交通', '购物'];
  @override
  Widget build(BuildContext context) => Column(
    children: [
      SfCheckbox.tile(
        title: const Text('全部分类'),
        value: _selected.isEmpty
            ? false
            : _selected.length == _items.length
            ? true
            : null,
        onChanged: (checked) => setState(() {
          _selected.clear();
          if (checked) _selected.addAll(_items);
        }),
      ),
      for (final item in _items)
        SfCheckbox.tile(
          title: Text(item),
          value: _selected.contains(item),
          onChanged: (checked) => setState(() {
            if (checked) {
              _selected.add(item);
            } else {
              _selected.remove(item);
            }
          }),
        ),
      SfCheckbox.tile(title: const Text('禁用'), value: true, onChanged: null),
    ],
  );
}
