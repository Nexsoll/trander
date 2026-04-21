import 'dart:math';

import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/widgets/textfield/numeric_field.dart';
import 'package:flutter/material.dart';

import 'btn_amount.dart';

class AmountFieldText extends StatelessWidget {
  const AmountFieldText({
    super.key,
    this.value,
    this.minVolume,
    this.maxVolume,
    required this.step,
    this.decimals,
    this.isRead = false,
    required this.onChange,
    this.minusButtonDisabled = false,
    this.plusButtonDisabled = false,
  });

  final double? value;
  final double? minVolume;
  final double? maxVolume;
  final double step;
  final int? decimals;
  final bool isRead;
  final bool minusButtonDisabled;
  final bool plusButtonDisabled;
  final void Function(double value) onChange;

  @override
  Widget build(BuildContext context) {
    double currentValue = value ?? 0;
    double minAllowed = minVolume ?? 0;
    double maxAllowed = maxVolume ?? double.infinity;

    bool canDecrease(double amount) =>
        !minusButtonDisabled && currentValue - amount >= minAllowed;
    bool canIncrease(double amount) =>
        !plusButtonDisabled && currentValue + amount <= maxAllowed;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            BtnAmount(
              onTap: () => _onTapMinus(5),
              disabled: !canDecrease(5 * step),
              title: "-${(5 * step).toStringAsFixed(decimals ?? 0)}",
              color: canDecrease(5 * step) ? THEME.blue : null,
            ),
            BtnAmount(
              title: "-${(2 * step).toStringAsFixed(decimals ?? 0)}",
              onTap: () => _onTapMinus(2),
              disabled: !canDecrease(2 * step),
              color: canDecrease(2 * step) ? THEME.blue : null,
            ),
            BtnAmount(
              title: "-${(1 * step).toStringAsFixed(decimals ?? 0)}",
              onTap: () => _onTapMinus(1),
              disabled: !canDecrease(1 * step),
              color: canDecrease(1 * step) ? THEME.blue : null,
            ),
            SizedBox(
                width: 70,
                child: NumericField(
                  showBorder: false,
                  isRead: isRead,
                  value: value != null
                      ? value!.toComaSeparated(decimals: decimals ?? 0)
                      : '----',
                  decimals: decimals ?? 0,
                  textStyle: THEME.texts.inputIncremenet.copyWith(
                      color: value == null
                          ? Colors.grey
                          : Theme.of(context).iconTheme.color),
                  height: 36,
                  onChange: _onChangeValue,
                )),
            BtnAmount(
              onTap: () => _onTapPlus(1),
              disabled: !canIncrease(1 * step),
              title: "+${(1 * step).toStringAsFixed(decimals ?? 0)}",
              color: canIncrease(1 * step) ? THEME.blue : null,
            ),
            BtnAmount(
              title: "+${(2 * step).toStringAsFixed(decimals ?? 0)}",
              onTap: () => _onTapPlus(2),
              disabled: !canIncrease(2 * step),
              color: canIncrease(2 * step) ? THEME.blue : null,
            ),
            BtnAmount(
              title: "+${(5 * step).toStringAsFixed(decimals ?? 0)}",
              onTap: () => _onTapPlus(5),
              disabled: !canIncrease(5 * step),
              color: canIncrease(5 * step) ? THEME.blue : null,
            ),
          ]),
    );
  }

  void _onTapMinus(double multiplier) {
    if (minusButtonDisabled) return;
    double newValue = (value ?? 0) - step * multiplier;
    if (minVolume == null || newValue >= minVolume!) {
      onChange(newValue);
    }
  }

  void _onTapPlus(double multiplier) {
    if (plusButtonDisabled) return;
    double newValue = (value ?? 0) + step * multiplier;
    if (maxVolume == null || newValue <= maxVolume!) {
      onChange(newValue);
    }
  }

  void _onChangeValue(double inputValue) {
    double adjustedValue = (inputValue / step).round() * step;
    onChange(
        min(maxVolume ?? double.infinity, max(minVolume ?? 0, adjustedValue)));
  }
}
