import 'dart:ui';

import 'package:ctrader_example_app/widgets/chart_symobll/models/candle_stick_chart_value_format.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/models/chart_point_mapping.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/models/format_fn.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'candle_stick_chart_helper.dart';
import '../models/candle_stick_chart_data.dart';
import '../models/chart_event.dart';
import '../models/chart_event_style.dart';
import '../models/grid_line_helper.dart';
import '../models/line_value.dart';

class ChartBackgroundPainter extends CustomPainter {
  ChartBackgroundPainter(
    this.data, {
    required this.shadowLineWidth,
    required this.enableGridLines,
    required this.gridLineColor,
    required this.gridLineAmount,
    required this.gridLineWidth,
    required this.gridLineLabelColor,
    required this.volumeProp,
    required this.labelPrefix,
    required this.increaseColor,
    required this.decreaseColor,
    required this.xAxisLabelHeight,
    required this.valueLabelBoxType,
    required this.pointsMappingX,
    required this.pointsMappingY,
    required this.xAxisLabelCount,
    required this.lineValues,
    required this.formatValueLabelWithK,
    required this.formatValueLabelFn,
    required this.fullscreenGridLine,
    required this.showXAxisLabels,
    required this.chartEvents,
    required this.eventRects,
    required this.chartEventStyle,
    required this.maxValue,
    required this.minValue,
    required this.maxVolume,
    this.showCandles = true,
    this.showLongitudeLines = true,
  });

  final List<CandleStickChartData> data;
  final double shadowLineWidth;
  final bool enableGridLines;
  final Color gridLineColor;
  final int gridLineAmount;
  final double gridLineWidth;
  final Color gridLineLabelColor;
  final String labelPrefix;
  final double volumeProp;
  final Color increaseColor;
  final Color decreaseColor;
  final bool showCandles;
  final bool showLongitudeLines;

  final ValueLabelBoxType valueLabelBoxType;
  final List<ChartPointMapping> pointsMappingX;
  final List<ChartPointMapping> pointsMappingY;
  final List<LineValue> lineValues;
  final bool formatValueLabelWithK;

  final FormatFn? formatValueLabelFn;
  final int xAxisLabelCount;

  final bool fullscreenGridLine;
  final bool showXAxisLabels;

  final double valueLabelWidth = 60.0;
  final double valueLabelFontSize = 10.0;
  final double valueLabelHeight = 20.0; // this must be valueLabelFontSize*2

  final double xAxisLabelWidth = 60;
  final double xAxisLabelHeight;

  final List<ChartEvent> chartEvents;

  final ChartEventStyle chartEventStyle;

  final List<Rect> eventRects;

  final double maxValue;
  double minValue;
  final double maxVolume;

  double sanitizeValue(double? value, [double defaultValue = 0.0]) {
    return (value != null && !value.isNaN) ? value : defaultValue;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double volumeHeight = CandleStickChartHelper.calculateVolumeHeight(
        size: size, volumeProp: volumeProp, xAxisLabelHeight: xAxisLabelHeight);
    double volumeNormalizer = volumeHeight / maxVolume;

    double width = size.width;
    final double mainChartHeight =
        CandleStickChartHelper.calculateMainChartHeight(
            size: size,
            volumeProp: volumeProp,
            xAxisLabelHeight: xAxisLabelHeight);
    double volumeGridLineStartY = mainChartHeight + xAxisLabelHeight;

    Paint gridLinePaint = Paint()
      ..color = gridLineColor
      ..strokeWidth = gridLineWidth;
    if (enableGridLines) {
      if (!fullscreenGridLine) {
        width = size.width - valueLabelWidth;
      }
      double gridLineY = mainChartHeight;
      var gridLinesValues = GridLineHelper.getHorizontalGridLines(
        max: maxValue,
        min: minValue,
        minLineCount: gridLineAmount,
      );
      // Draw grid lines
      gridLinesValues.forEach((e) {
        CandleStickChartHelper.drawValueLabel(
          canvas: canvas,
          size: size,
          value: e,
          lineColor: gridLineColor,
          boxColor: Colors.transparent,
          textColor: gridLineLabelColor,
          lineWidth: gridLineWidth,
          dashed: false,
          gridLineExtraWidth: 5,
          fullscreenGridLine: fullscreenGridLine,
          labelPrefix: labelPrefix,
          maxValue: maxValue,
          minValue: minValue,
          valueLabelBoxType: valueLabelBoxType,
          valueLabelFontSize: valueLabelFontSize,
          valueLabelHeight: valueLabelHeight,
          valueLabelWidth: valueLabelWidth,
          chartHeight: mainChartHeight,
          formatValueLabelFn: formatValueLabelFn,
          formatValueLabelWithK: formatValueLabelWithK,
        );
      });

      double quoteBorderX = size.width - valueLabelWidth;
      if (showLongitudeLines) {
        canvas.drawLine(Offset(0, 0), Offset(quoteBorderX, 0), gridLinePaint);
        canvas.drawLine(Offset(0, gridLineY), Offset(quoteBorderX, gridLineY),
            gridLinePaint);
        canvas.drawLine(Offset(quoteBorderX, 0),
            Offset(quoteBorderX, gridLineY), gridLinePaint);
      }

      // Label volume line
      if (volumeProp > 0) {
        double startX = 0;
        var lineYTop = gridLineY + xAxisLabelHeight;
        var endX = size.width;
        var volumeGridLinesList =
            GridLineHelper.getVolumeGridLines([], max: maxVolume);
        volumeGridLinesList.forEach((volumeGridLineValue) {
          var lineY = size.height -
              (volumeGridLineValue / maxVolume) * (size.height - lineYTop);
          _drawVolumeValueLabel(
            canvas: canvas,
            startX: startX,
            endX: endX,
            lineY: lineY,
            value: volumeGridLineValue,
            lineColor: gridLineColor,
            textColor: gridLineLabelColor,
            lineWidth: gridLineWidth,
            fullscreenGridLine: fullscreenGridLine,
            labelPrefix: labelPrefix,
            maxValue: maxValue,
            minValue: minValue,
            valueLabelBoxType: valueLabelBoxType,
            valueLabelFontSize: valueLabelFontSize,
            valueLabelHeight: valueLabelHeight,
            valueLabelWidth: valueLabelWidth,
            volumeProp: volumeProp,
          );
        });
        canvas.drawLine(
            Offset(startX, lineYTop), Offset(endX, lineYTop), gridLinePaint);
        canvas.drawLine(Offset(startX, size.height), Offset(endX, size.height),
            gridLinePaint);
        canvas.drawLine(
            Offset(endX, lineYTop), Offset(endX, size.height), gridLinePaint);
        var zeroVolumeTextPainter = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: "  " + 0.0.toString(),
            style: TextStyle(
              color: gridLineLabelColor,
              fontSize: valueLabelFontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
        )..layout(
            minWidth: valueLabelWidth,
            maxWidth: valueLabelWidth,
          );
        zeroVolumeTextPainter.paint(canvas,
            Offset(endX, size.height - zeroVolumeTextPainter.height + 1));
      }
    }

    double heightNormalizer = mainChartHeight / (maxValue - minValue);
    final double rectWidth = width / data.length;

    double rectLeft;
    double rectTop;
    double rectRight;
    double rectBottom;

    Paint rectPaint;
    Paint candleVerticalLinePaint = Paint()..strokeWidth = 1;
    pointsMappingX.clear();
    pointsMappingY.clear();

    for (int i = 0; i < data.length; i++) {
      rectLeft = (i * rectWidth) + shadowLineWidth / 2;
      rectRight = ((i + 1) * rectWidth) - shadowLineWidth / 2;
      pointsMappingX.add(
        ChartPointMapping(from: rectLeft, to: rectRight),
      );
    }
    // draw x axis value labels
    if (showXAxisLabels) {
      var nLabels = xAxisLabelCount;
      if (data.length > nLabels) {
        var dates = data
            .map((d) => d.dateTime)
            .where((d) => d != null)
            .cast<DateTime>()
            .toList();
        var lineDates = GridLineHelper.getVerticalLinesDates(
          dates: dates,
        );

        var paragraphWidth = 40.0;
        lineDates.forEach((lineDate) {
          var i = lineDate.index;
          var lineX = pointsMappingX[i!].from +
              ((pointsMappingX[i].to - pointsMappingX[i].from) / 2);
          var gridLineLabelPaint = Paint()..color = gridLineLabelColor;
          canvas.drawLine(Offset(lineX, 0), Offset(lineX, mainChartHeight),
              gridLineLabelPaint);

          final Paragraph paragraph =
              CandleStickChartHelper.getParagraphBuilderFromString(
            value: lineDate.label ?? "",
            textColor: gridLineLabelColor,
            fontSize: valueLabelFontSize,
          ).build()
                ..layout(
                  ParagraphConstraints(
                    width: paragraphWidth,
                  ),
                );
          canvas.drawParagraph(
            paragraph,
            Offset(
              lineX - paragraphWidth / 2,
              mainChartHeight + 6,
            ),
          );

          canvas.drawLine(Offset(lineX, volumeGridLineStartY),
              Offset(lineX, size.height), gridLineLabelPaint);
        });
      }
    }

    double eventsCircleRadius = chartEventStyle.circleRadius;
    double circleMargin = volumeHeight * 0.02;
    if (chartEvents.isNotEmpty) {
      chartEvents.sort((ChartEvent a, ChartEvent b) {
        return a.dateTime.compareTo(b.dateTime);
      });
    }
    var chartEventsWithMappings = <ChartEventWithMappings>[];
    int j = 0;
    for (var i = 0; i < data.length && j < chartEvents.length; i++) {
      if (chartEvents[j].dateTime == data[i].dateTime) {
        chartEventsWithMappings.add(ChartEventWithMappings(
          chartEventGroup: chartEvents[j],
          mapping: pointsMappingX[i],
        ));
        j++;
      }
    }
    eventRects.clear();
    for (var i = 0; i < chartEventsWithMappings.length; i++) {
      var mapping = chartEventsWithMappings[i].mapping;
      double eventX = (mapping.from + mapping.to) / 2;
      double eventY = size.height - circleMargin - eventsCircleRadius;
      eventRects.add(
        Rect.fromCircle(
            center: Offset(eventX, eventY), radius: eventsCircleRadius),
      );
    }
// Loop through all data
    if (showCandles) {
      for (int i = 0; i < data.length; i++) {
        // فحص rectLeft و rectRight
        rectLeft = sanitizeValue(pointsMappingX[i].from);
        rectRight = sanitizeValue(pointsMappingX[i].to);

        if (rectLeft.isNaN || rectRight.isNaN) {
          print(
              "Invalid rectLeft or rectRight: rectLeft=$rectLeft, rectRight=$rectRight");
          continue; // تخطي هذه التكرار
        }

        // فحص heightNormalizer
        if (heightNormalizer.isInfinite || heightNormalizer.isNaN) {
          print("Invalid heightNormalizer: $heightNormalizer");
          heightNormalizer = 1.0; // قيمة افتراضية
        }

        // فحص volumeNormalizer
        if (volumeNormalizer.isInfinite || volumeNormalizer.isNaN) {
          print("Invalid volumeNormalizer: $volumeNormalizer");
          volumeNormalizer = 1.0; // قيمة افتراضية
        }

        // فحص minValue
        if (minValue.isInfinite || minValue.isNaN) {
          print("Invalid minValue: $minValue");
          minValue = 0.0; // قيمة افتراضية
        }

        // فحص data[i].volume
        if (data[i].volume != null && data[i].volume!.isNaN) {
          print("Invalid volume at index $i: ${data[i].volume}");
          data[i].volume = 0.0; // قيمة افتراضية
        }

        // فحص size.height
        if (size.height.isNaN) {
          print("Invalid size.height: ${size.height}");
          size = Size(size.width, 500.0); // قيمة افتراضية
        }

        // حساب volumeBarTop و volumeBarBottom
        double volumeBarTop = size.height -
            sanitizeValue(data[i].volume) * volumeNormalizer -
            shadowLineWidth / 2;
        double volumeBarBottom = size.height + shadowLineWidth / 2;

        // فحص volumeBarTop و volumeBarBottom
        if (volumeBarTop.isNaN || volumeBarBottom.isNaN) {
          print(
              "Invalid volumeBarTop or volumeBarBottom: volumeBarTop=$volumeBarTop, volumeBarBottom=$volumeBarBottom");
          continue; // تخطي هذه التكرار
        }

        if (data[i].open > data[i].close) {
          // حساب rectTop و rectBottom للشموع الهابطة
          rectTop = mainChartHeight -
              sanitizeValue(data[i].open - minValue) * heightNormalizer;
          rectBottom = mainChartHeight -
              sanitizeValue(data[i].close - minValue) * heightNormalizer;

          // فحص rectTop و rectBottom
          if (rectTop.isNaN || rectBottom.isNaN) {
            print(
                "Invalid rectTop or rectBottom: rectTop=$rectTop, rectBottom=$rectBottom");
            continue; // تخطي هذه التكرار
          }

          rectPaint = Paint()
            ..color = decreaseColor
            ..strokeWidth = shadowLineWidth;

          // إنشاء Rect للشمعة الهابطة
          Rect ocRect = Rect.fromLTRB(rectLeft, rectTop, rectRight, rectBottom);
          canvas.drawRect(ocRect, rectPaint);

          // رسم أعمدة الحجم للشموع الهابطة
          Rect volumeRect =
              Rect.fromLTRB(rectLeft, volumeBarTop, rectRight, volumeBarBottom);
          canvas.drawRect(volumeRect, rectPaint);

          candleVerticalLinePaint..color = decreaseColor;
        } else {
          // حساب rectTop و rectBottom للشموع الصاعدة
          rectTop = (mainChartHeight -
                  sanitizeValue(data[i].close - minValue) * heightNormalizer) +
              shadowLineWidth / 2;
          rectBottom = (mainChartHeight -
                  sanitizeValue(data[i].open - minValue) * heightNormalizer) -
              shadowLineWidth / 2;

          // فحص rectTop و rectBottom
          if (rectTop.isNaN || rectBottom.isNaN) {
            print(
                "Invalid rectTop or rectBottom: rectTop=$rectTop, rectBottom=$rectBottom");
            continue; // تخطي هذه التكرار
          }

          rectPaint = Paint()
            ..color = increaseColor
            ..strokeWidth = shadowLineWidth;

          // إنشاء Rect للشمعة الصاعدة
          Rect ocRect = Rect.fromLTRB(rectLeft, rectTop, rectRight, rectBottom);
          canvas.drawRect(ocRect, rectPaint);

          // رسم أعمدة الحجم للشموع الصاعدة
          Rect volumeRect =
              Rect.fromLTRB(rectLeft, volumeBarTop, rectRight, volumeBarBottom);
          canvas.drawRect(volumeRect, rectPaint);

          candleVerticalLinePaint..color = increaseColor;
        }

        // رسم الفتائل (الخطوط العمودية)
        double low = mainChartHeight -
            sanitizeValue(data[i].low - minValue) * heightNormalizer;
        double high = mainChartHeight -
            sanitizeValue(data[i].high - minValue) * heightNormalizer;

        canvas.drawLine(
          Offset(rectLeft + rectWidth / 2 - shadowLineWidth / 2, rectBottom),
          Offset(rectLeft + rectWidth / 2 - shadowLineWidth / 2, low),
          candleVerticalLinePaint,
        );
        canvas.drawLine(
          Offset(rectLeft + rectWidth / 2 - shadowLineWidth / 2, rectTop),
          Offset(rectLeft + rectWidth / 2 - shadowLineWidth / 2, high),
          candleVerticalLinePaint,
        );

        // إضافة إلى pointsMapping
        pointsMappingY.add(
          ChartPointMapping(
            from: low,
            to: mainChartHeight,
          ),
        );
      }
    }

    if (enableGridLines && fullscreenGridLine) {
      for (int i = 0; i < gridLineAmount; i++) {
        double gridLineDist = mainChartHeight / (gridLineAmount - 1);
        var gridLineY = (gridLineDist * i).round().toDouble();
        var gridLineValue =
            maxValue - (((maxValue - minValue) / (gridLineAmount - 1)) * i);
        // draw value paragraphs
        final Paragraph paragraph =
            CandleStickChartHelper.getParagraphBuilderFromDouble(
          value: gridLineValue,
          textColor: gridLineLabelColor,
          fontSize: valueLabelFontSize,
          labelPrefix: labelPrefix,
        ).build()
              ..layout(
                ParagraphConstraints(
                  width: valueLabelWidth,
                ),
              );
        canvas.drawParagraph(
          paragraph,
          Offset(
            size.width - valueLabelWidth,
            gridLineY - valueLabelFontSize - 4,
          ),
        );
      }
    }

    // draw custom lines
    for (var line in this.lineValues) {
      CandleStickChartHelper.drawValueLabel(
        canvas: canvas,
        size: size,
        value: line.value,
        lineColor: line.lineColor,
        boxColor: line.lineColor,
        textColor: line.textColor,
        lineWidth: line.lineWidth,
        dashed: line.dashed,
        fullscreenGridLine: fullscreenGridLine,
        labelPrefix: labelPrefix,
        maxValue: maxValue,
        minValue: minValue,
        valueLabelBoxType: valueLabelBoxType,
        valueLabelFontSize: valueLabelFontSize,
        valueLabelHeight: valueLabelHeight,
        valueLabelWidth: valueLabelWidth,
        chartHeight: mainChartHeight,
        formatValueLabelFn: formatValueLabelFn,
        formatValueLabelWithK: formatValueLabelWithK,
      );
    }
    for (var i = 0; i < chartEventsWithMappings.length; i++) {
      // loop through groups and render
      var eventGroup = chartEventsWithMappings[i].chartEventGroup;
      var mapping = chartEventsWithMappings[i].mapping;
      double eventX = (mapping.from + mapping.to) / 2;
      double eventY = size.height - circleMargin - eventsCircleRadius;
      Offset circleOffset = Offset(eventX, eventY);
      canvas.drawCircle(circleOffset, eventsCircleRadius,
          chartEventStyle.circlePaint ?? Paint());
      canvas.drawCircle(circleOffset, eventsCircleRadius,
          chartEventStyle.circleBorderPaint ?? Paint());
      var textPainter = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: eventGroup.circleText,
            style: chartEventStyle.textStyle,
          ))
        ..layout(
          maxWidth: 10,
        );
      textPainter.paint(
        canvas,
        Offset(
          eventX - textPainter.size.width / 2,
          eventY - textPainter.size.height / 2,
        ),
      );
    }
  }

  static void _drawVolumeValueLabel({
    required Canvas canvas,
    required double startX,
    required double endX,
    required double lineY,
    required double value,
    required double lineWidth,
    required double volumeProp,
    required double minValue,
    required double maxValue,
    required bool fullscreenGridLine,
    required double valueLabelWidth,
    required ValueLabelBoxType valueLabelBoxType,
    required double valueLabelHeight,
    required double valueLabelFontSize,
    required String labelPrefix,
    Color lineColor = Colors.black,
    Color textColor = Colors.white,
  }) {
    var label = CandleStickChartValueFormat.formatPricesWithAllLetters(value);
    var textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: "  " + label,
        style: TextStyle(
          color: textColor,
          fontSize: valueLabelFontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
    )..layout(
        minWidth: valueLabelWidth,
        maxWidth: valueLabelWidth,
      );
    canvas.drawLine(
        Offset(startX, lineY),
        Offset(endX - valueLabelWidth, lineY),
        Paint()
          ..color = lineColor
          ..strokeWidth = lineWidth);
    textPainter.paint(
        canvas, Offset(endX - valueLabelWidth, lineY - valueLabelFontSize / 2));
  }

  @override
  bool shouldRepaint(ChartBackgroundPainter old) {
    return !listEquals(data, old.data) ||
        shadowLineWidth != old.shadowLineWidth ||
        enableGridLines != old.enableGridLines ||
        gridLineColor != old.gridLineColor ||
        gridLineAmount != old.gridLineAmount ||
        gridLineWidth != old.gridLineWidth ||
        gridLineLabelColor != old.gridLineLabelColor ||
        volumeProp != old.volumeProp ||
        labelPrefix != old.labelPrefix ||
        increaseColor != old.increaseColor ||
        decreaseColor != old.decreaseColor ||
        xAxisLabelHeight != old.xAxisLabelHeight ||
        valueLabelBoxType != old.valueLabelBoxType ||
        xAxisLabelCount != old.xAxisLabelCount ||
        formatValueLabelWithK != old.formatValueLabelWithK ||
        formatValueLabelFn != old.formatValueLabelFn ||
        fullscreenGridLine != old.fullscreenGridLine ||
        showXAxisLabels != old.showXAxisLabels ||
        !listEquals(chartEvents, old.chartEvents) ||
        chartEventStyle != old.chartEventStyle ||
        !listEquals(lineValues, old.lineValues);
  }
}
