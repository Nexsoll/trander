// ignore_for_file: prefer_final_locals, always_specify_types, avoid_classes_with_only_static_members

import 'dart:ui';

import 'package:ctrader_example_app/widgets/chart_symobll/models/format_fn.dart';
import 'package:flutter/material.dart';

import '../models/candle_stick_chart_value_format.dart';

class CandleStickChartHelper {
  static double calculateVolumeHeight({
    required Size size,
    required double volumeProp,
    required double xAxisLabelHeight,
  }) {
    return (size.height - xAxisLabelHeight) * volumeProp;
  }

  static double calculateMainChartHeight({
    required Size size,
    required double volumeProp,
    required double xAxisLabelHeight,
  }) {
    return size.height -
        xAxisLabelHeight -
        calculateVolumeHeight(
          size: size,
          volumeProp: volumeProp,
          xAxisLabelHeight: xAxisLabelHeight,
        );
  }

  static ParagraphBuilder getParagraphBuilderFromDouble({
    required double value,
    required Color textColor,
    required double fontSize,
    required String labelPrefix,
    FormatFn? formatValueLabelFn,
    bool formatValueLabelWithK = false, // Added default value
  }) {
    return ParagraphBuilder(
      ParagraphStyle(
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      ),
    )
      ..pushStyle(TextStyle(
        color: textColor,
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
      ).getTextStyle())
      ..addText(
        labelPrefix +
            numCommaParse(
              value,
              formatValueLabelFn: formatValueLabelFn,
              formatValueLabelWithK: formatValueLabelWithK,
            ),
      );
  }

  static ParagraphBuilder getParagraphBuilderFromString({
    required String value,
    required Color textColor,
    required double fontSize,
    TextDirection textDirection = TextDirection.ltr,
    TextAlign textAlign = TextAlign.center,
    FontWeight fontWeight = FontWeight.bold,
  }) {
    return ParagraphBuilder(
      ParagraphStyle(
        textDirection: textDirection,
        textAlign: textAlign,
      ),
    )
      ..pushStyle(TextStyle(
        color: textColor,
        fontSize: fontSize,
        fontWeight: fontWeight,
      ).getTextStyle())
      ..addText(value);
  }

  static String numCommaParse(
    double n, {
    FormatFn? formatValueLabelFn,
    bool formatValueLabelWithK = false, // Added default value
  }) {
    if (formatValueLabelFn != null) {
      return formatValueLabelFn(n);
    }
    if (formatValueLabelWithK) {
      return CandleStickChartValueFormat.formatPricesWithK(
          n); // Corrected to KiloMega for consistency
    }
    return CandleStickChartValueFormat.formatPricesWithComma(n);
  }

  // draws line and value box over x-axis
  static void drawValueLabel({
    required Canvas canvas,
    required Size size,
    required double value,
    required double lineWidth,
    required double chartHeight,
    required double minValue,
    required double maxValue,
    required bool fullscreenGridLine,
    required double valueLabelWidth,
    required ValueLabelBoxType valueLabelBoxType,
    required double valueLabelHeight,
    required double valueLabelFontSize,
    required String labelPrefix,
    FormatFn? formatValueLabelFn,
    bool formatValueLabelWithK = false, // Added default value
    Color lineColor = Colors.black,
    Color boxColor = Colors.black,
    Color textColor = Colors.white,
    bool dashed = false,
    double gridLineExtraWidth = 0,
  }) {
    
    double y = (chartHeight * (value - minValue)) / (maxValue - minValue);
    y = (y - chartHeight) * -1; // invert y value

    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = lineWidth;
    // draw label line
    if (dashed) {
      var max = size.width;
      if (!fullscreenGridLine) {
        max -= valueLabelWidth;
      }
      double dashWidth = 5;
      var dashSpace = 5;
      double startX = 0;
      final space = dashSpace + dashWidth;
      while (startX < max) {
        var endX = startX + dashWidth;
        endX = endX > max ? max : endX;
        canvas.drawLine(
          Offset(startX, y),
          Offset(endX, y),
          paint,
        );
        startX += space;
      }
    } else {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width - valueLabelWidth + gridLineExtraWidth, y),
        paint,
      );
    }

    if (valueLabelBoxType == ValueLabelBoxType.roundedRect) {
      // draw rounded rect
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            size.width - valueLabelWidth,
            y - valueLabelHeight / 2,
            valueLabelWidth,
            valueLabelHeight,
          ),
          Radius.circular(valueLabelHeight / 2),
        ),
        Paint()..color = boxColor,
      );
    } else if (valueLabelBoxType == ValueLabelBoxType.rect) {
      // draw rect
      canvas.drawRect(
        Rect.fromLTWH(
          size.width - valueLabelWidth,
          y - valueLabelHeight / 2,
          valueLabelWidth,
          valueLabelHeight,
        ),
        Paint()..color = boxColor,
      );
    } else if (valueLabelBoxType == ValueLabelBoxType.arrowTag) {
      var tagPath = Path();

      //     |---------- w -----------|
      //     |-w1-|-------- w2 -------|  -> w = w2 + w1
      //          b___________________c     w2 = w *0.85
      //         /                    |
      //        /                     |
      //      a/                      |
      //       \                      |
      //        \                     |
      //         \____________________|
      //         e                    d

      // move to point 'a'
      tagPath.moveTo(size.width - valueLabelWidth,
          y - valueLabelHeight / 2 + valueLabelHeight / 2);
      // line from point 'a' to point 'b'
      tagPath.relativeLineTo(valueLabelWidth * 0.15, -valueLabelHeight / 2);
      // line from point 'b' to point 'c'
      tagPath.relativeLineTo(valueLabelWidth * 0.85, 0);
      // line from point 'c' to point 'd'
      tagPath.relativeLineTo(0, valueLabelHeight);
      // line from point 'd' to point 'e'
      tagPath.relativeLineTo(-valueLabelWidth * 0.85, 0);
      // line from point 'e' to point 'a'
      tagPath.lineTo(size.width - valueLabelWidth,
          y - valueLabelHeight / 2 + valueLabelHeight / 2);
      canvas.drawPath(tagPath, Paint()..color = boxColor);
    } else if (valueLabelBoxType == ValueLabelBoxType.noTag) {
    } else {
      throw 'valueLabelBoxType code not defined';
    }

    // draw value text into rounded rect
    final Paragraph paragraph =
        CandleStickChartHelper.getParagraphBuilderFromDouble(
      value: value,
      textColor: textColor,
      fontSize: valueLabelFontSize,
      labelPrefix: labelPrefix,
      formatValueLabelFn: formatValueLabelFn,
      formatValueLabelWithK: formatValueLabelWithK,
    ).build()
          ..layout(
            ParagraphConstraints(
              width: valueLabelWidth,
            ),
          );
    canvas.drawParagraph(paragraph,
        Offset(size.width - valueLabelWidth, y - valueLabelFontSize / 2));
  }
}
