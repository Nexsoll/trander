import 'package:flutter/material.dart';

class ChartEventStyle {
  const ChartEventStyle({
    this.textStyle,
    this.circleRadius = 10.0, // Added default value
    this.circlePaint,
    this.circleBorderPaint,
  });
  final TextStyle? textStyle;
  final double circleRadius;
  final Paint? circlePaint;
  final Paint? circleBorderPaint;

  @override // Added @override annotation
  bool operator ==(Object o) {
    // Changed parameter type to Object
    return o is ChartEventStyle &&
        textStyle == o.textStyle &&
        circleRadius == o.circleRadius &&
        circlePaint == o.circlePaint &&
        circleBorderPaint == o.circleBorderPaint;
  }

  @override // Added @override annotation
  int get hashCode => Object.hash(
        // Using Object.hash for better hash code generation
        textStyle,
        circleRadius,
        circlePaint,
        circleBorderPaint,
      );
}
