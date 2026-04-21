import 'dart:math';
import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/widgets/textfield/numeric_field.dart';
import 'package:flutter/material.dart';

class TextFieldWithButtons extends StatelessWidget {
  const TextFieldWithButtons({
    super.key,
    this.value,
    this.minVolume,
    this.maxVolume,
    required this.step,
    this.decimals,
    this.color,
    this.title = '----',
    required this.onChange,
    this.minusButtonDisabled,
    this.plusButtonDisabled,
    this.isRead = false,
    this.width = 180,
  });

  final double? value;
  final double? minVolume;
  final double? maxVolume;
  final double step;
  final String title;
  final Color? color;
  final int? decimals;
  final bool? minusButtonDisabled;
  final bool isRead;
  final double width;

  final bool? plusButtonDisabled;
  final void Function(double value) onChange;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
      SizedBox(
          width: width,
          child: NumericField(
            showIcons: true,
            underLineColor: color,
            showBorder: false,
            isRead: isRead,
            value: value != null
                ? value!.toComaSeparated(decimals: decimals ?? 0)
                : title,
            decimals: decimals ?? 0,
            textStyle: THEME.texts.inputIncremenet.copyWith(
                color: value == null
                    ? Colors.grey
                    : Theme.of(context).iconTheme.color),
            height: 36,
            onChange: _onChangeValue,
            desIncrment: _onTapMinus,
            incrment: _onTapPlus,
          )),
    ]);
  }

  void _onTapMinus([int? multiplier]) {
    if (minusButtonDisabled == true) return;
    if (value == null) {
      onChange(step);
    } else if (minVolume == null || value! > minVolume!) {
      onChange(value! - step * (multiplier ?? 1));
    }
  }

  void _onTapPlus([int? multiplier]) {
    if (plusButtonDisabled == true) return;
    if (value == null) {
      onChange(step);
    } else if (maxVolume == null || value! < maxVolume!) {
      onChange(value! + step * (multiplier ?? 1));
    }
  }

  void _onChangeValue(double value) {
    final double amount = value / step * step;
    onChange(min(maxVolume ?? double.infinity, max(minVolume ?? 0, amount)));
  }
}
