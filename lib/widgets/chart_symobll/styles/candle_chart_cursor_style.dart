import 'package:flutter/material.dart';

class CandleChartCursorStyle {
  const CandleChartCursorStyle({
    this.showCursorCircle = true,
    this.cursorColor = Colors.black,
    this.cursorLabelBoxColor = Colors.black,
    this.cursorTextColor = Colors.white,
    this.cursorJumpToCandleCenter = false,
    this.cursorLineWidth = 0.5,
    this.cursorOffset = const Offset(0, 50),
    this.cursorLineDashed = false,
    this.cursorXAxisFormatString = 'MM/dd/yyyy',
  });

  final bool showCursorCircle;
  final Color cursorColor;
  final Color cursorTextColor;
  final Color cursorLabelBoxColor;
  final double cursorLineWidth;
  final bool cursorLineDashed;
  final bool cursorJumpToCandleCenter;
  final String cursorXAxisFormatString;
  final Offset cursorOffset;

  @override
  bool operator ==(Object o) {
    return o is CandleChartCursorStyle &&
        showCursorCircle == o.showCursorCircle &&
        cursorColor == o.cursorColor &&
        cursorLabelBoxColor == o.cursorLabelBoxColor &&
        cursorTextColor == o.cursorTextColor &&
        cursorJumpToCandleCenter == o.cursorJumpToCandleCenter &&
        cursorLineWidth == o.cursorLineWidth &&
        cursorOffset == o.cursorOffset &&
        cursorLineDashed == o.cursorLineDashed &&
        cursorXAxisFormatString == o.cursorXAxisFormatString;
  }

  @override
  int get hashCode => Object.hash(
        showCursorCircle.hashCode,
        cursorColor.hashCode,
        cursorTextColor.hashCode,
        cursorLabelBoxColor.hashCode,
        cursorLineWidth.hashCode,
        cursorLineDashed.hashCode,
        cursorJumpToCandleCenter.hashCode,
        cursorXAxisFormatString.hashCode,
        cursorOffset.hashCode,
      );
}
