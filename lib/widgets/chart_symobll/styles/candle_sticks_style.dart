import 'package:flutter/material.dart';
import '../models/format_fn.dart';

class CandleSticksStyle {
  const CandleSticksStyle({
    this.shadowLineWidth = 1.0,
    this.labelPrefix = "\$",
    this.increaseColor = Colors.green,
    this.decreaseColor = Colors.red,
    this.xAxisLabelHeight = 22.0,
    this.valueLabelBoxType = ValueLabelBoxType.roundedRect,
    this.valueMarginRatio = 0.10,
  });

  final double shadowLineWidth;
  final String labelPrefix;
  final Color increaseColor;
  final Color decreaseColor;
  final double xAxisLabelHeight;
  final ValueLabelBoxType valueLabelBoxType;
  final double valueMarginRatio;

  @override
  bool operator ==(Object o) {
    return o is CandleSticksStyle &&
        shadowLineWidth == o.shadowLineWidth &&
        labelPrefix == o.labelPrefix &&
        increaseColor == o.increaseColor &&
        decreaseColor == o.decreaseColor &&
        xAxisLabelHeight == o.xAxisLabelHeight &&
        valueLabelBoxType == o.valueLabelBoxType &&
        valueMarginRatio == o.valueMarginRatio;
  }

  @override
  int get hashCode => Object.hash(
        shadowLineWidth,
        labelPrefix,
        increaseColor,
        decreaseColor,
        xAxisLabelHeight,
        valueLabelBoxType,
        valueMarginRatio,
      );
}
