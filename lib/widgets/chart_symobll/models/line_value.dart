import 'package:flutter/material.dart';

class LineValue {
  LineValue({
    required this.value,
    this.textColor = Colors.white,
    this.lineColor = Colors.black,
    this.dashed = false,
    this.lineWidth = 0.5,
  });

  final double value;
  final Color textColor;
  final Color lineColor;
  final bool dashed;
  final double lineWidth;

  bool operator ==(o) {
    return o is LineValue &&
        value == o.value &&
        textColor == o.textColor &&
        lineColor == o.lineColor &&
        dashed == o.dashed &&
        lineWidth == o.lineWidth;
  }

  int get hashCode => hashList([
        value.hashCode,
        textColor.hashCode,
        lineColor.hashCode,
        dashed.hashCode,
        lineWidth.hashCode,
      ]);
}
