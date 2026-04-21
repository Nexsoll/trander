import 'dart:ui';
import 'package:ctrader_example_app/widgets/chart_symobll/widgets/candle_stick_chart_helper.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/models/candle_stick_chart_value_format.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/models/chart_event_style.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/models/chart_point_mapping.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart' as intl;
import 'chart_background_painter.dart';
import '../models/candle_stick_chart_data.dart';
import '../models/chart_event.dart';
import '../models/format_fn.dart';
import '../models/line_value.dart';
import '../styles/candle_chart_cursor_style.dart';
import '../styles/candle_sticks_style.dart';
import '../styles/chart_grid_line_style.dart';
import '../styles/chart_info_box_style.dart';

class CandleStickChart extends StatefulWidget {
  CandleStickChart({
    Key? key,
    required this.data,
    this.volumeProp = 0.2,
    this.gridLineStyle = const ChartGridLineStyle(),
    this.candleSticksStyle = const CandleSticksStyle(),
    this.lineValues = const [],
    this.formatValueLabelFn,
    this.formatValueLabelWithK = false,
    this.cursorPosition = const Offset(-1, -1),
    this.infoBoxStyle,
    this.cursorStyle = const CandleChartCursorStyle(),
    this.chartEvents = const [],
    this.showCandles = true,
    this.showLongitudeLines = true,
    this.chartEventStyle = const ChartEventStyle(circleRadius: 10),
    this.loadingWidget,
    required this.maxValue,
    required this.minValue,
  }) : super(key: key) {
    assert(data.isNotEmpty, 'Data cannot be empty');
    if (gridLineStyle.fullscreenGridLine) {
      assert(gridLineStyle.enableGridLines,
          'Grid lines must be enabled for fullscreen');
    }
    if (formatValueLabelFn != null) {
      assert(!formatValueLabelWithK,
          'Cannot format with K when a custom format function is provided');
    }
  }
  final double maxValue;
  final double minValue;
  final List<CandleStickChartData> data;

  final ChartGridLineStyle gridLineStyle;

  final CandleSticksStyle candleSticksStyle;

  /// Proportion of paint to be given to volume bar graph
  final double volumeProp;

  // draw lines on chart
  final List<LineValue> lineValues;

  /// formatFn is applied to all values displayed on chart if provided
  final FormatFn? formatValueLabelFn;

  final bool formatValueLabelWithK;

  final ChartInfoBoxStyle? infoBoxStyle;

  final Offset cursorPosition;
  final bool showCandles;
  final bool showLongitudeLines;
  final CandleChartCursorStyle cursorStyle;

  final List<ChartEvent> chartEvents;
  final ChartEventStyle chartEventStyle;

  final Widget? loadingWidget;

  @override
  _CandleStickChartState createState() => _CandleStickChartState();
}

class _CandleStickChartState extends State<CandleStickChart> {
  final List<ChartPointMapping> pointsMappingX = [];
  final List<ChartPointMapping> pointsMappingY = [];
  final List<Rect> eventRects = [];

  Picture? backgroundPicture;
  ChartBackgroundPainter? backgroundPainter;

  Size? oldParentSize;
  Size? parentSize;

  double _maxValue = double.negativeInfinity;
  double _minValue = double.infinity;
  double _maxVolume = double.negativeInfinity;

  bool isFirstTouch = true;

  @override
  Widget build(BuildContext context) {
    // Validate maxValue and minValue
    if (_maxValue.isNaN || _maxValue.isInfinite) {
      _maxValue = widget.data.isNotEmpty ? widget.data.first.high : 0.0;
    }
    if (_minValue.isNaN || _minValue.isInfinite) {
      _minValue = widget.data.isNotEmpty ? widget.data.first.low : 0.0;
    }
    
    // Ensure maxValue is greater than minValue
    if (_maxValue <= _minValue) {
      _maxValue = _minValue + 1.0;
    }

    _maxValue = widget.maxValue.isFinite ? widget.maxValue : _maxValue;
    _minValue = widget.minValue.isFinite ? widget.minValue : _minValue;
    // print(
    // "****************${widget.data.last.high}**************maxValue*******$_maxValue");
    // print(
    // "********************${widget.data.last.low}************minValue*****$_minValue");
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (parentSize != context.size) {
        setState(() {
          parentSize = context.size;
        });
      }
    });
    var infoBoxStyle =
        widget.infoBoxStyle ?? ChartInfoBoxThemes.getLightTheme();
    var data = widget.data;
    var lineValues = widget.lineValues;
    // _minValue = 92274.33088235294; //double.infinity;
    // _maxValue = 93454.71911764707; //double.negativeInfinity;
    _maxVolume = double.negativeInfinity;
    // for (var i in data) {
    //   if (i.high > _maxValue) {
    //     _maxValue = i.high.toDouble();
    //   }
    //   if (i.low < _minValue) {
    //     _minValue = i.low.toDouble();
    //   }
    //   if (i.volume != null && i.volume! > _maxVolume) {
    //     _maxVolume = i.volume!.toDouble();
    //   }
    // }
    for (var l in lineValues) {
      if (l.value > _maxValue) {
        _maxValue = l.value;
      }
      if (l.value < _minValue) {
        _minValue = l.value;
      }
    }
    var candleSticksStyle = widget.candleSticksStyle;
    var maxDiff = _maxValue - _minValue;
    // Ensure maxDiff is not zero or NaN
    maxDiff = maxDiff.isFinite && maxDiff > 0 ? maxDiff : 1.0;
    
    var adjustedDiff = maxDiff * (1 / (1 - candleSticksStyle.valueMarginRatio));
    var extraValue = (adjustedDiff - maxDiff) / 2;
    
    // Validate final values
    _maxValue = (_maxValue + extraValue).isFinite ? _maxValue + extraValue : _maxValue;
    _minValue = (_minValue - extraValue).isFinite ? _minValue - extraValue : _minValue;

    var newBackgroundPainter = ChartBackgroundPainter(
      data,
      shadowLineWidth: candleSticksStyle.shadowLineWidth,
      gridLineColor: widget.gridLineStyle.gridLineColor,
      gridLineAmount: widget.gridLineStyle.gridLineAmount,
      gridLineWidth: widget.gridLineStyle.gridLineWidth,
      gridLineLabelColor: widget.gridLineStyle.gridLineLabelColor,
      enableGridLines: widget.gridLineStyle.enableGridLines,
      volumeProp: widget.volumeProp,
      labelPrefix: candleSticksStyle.labelPrefix,
      increaseColor: candleSticksStyle.increaseColor,
      decreaseColor: candleSticksStyle.decreaseColor,
      xAxisLabelHeight: candleSticksStyle.xAxisLabelHeight,
      valueLabelBoxType: candleSticksStyle.valueLabelBoxType,
      xAxisLabelCount: widget.gridLineStyle.xAxisLabelCount,
      lineValues: lineValues,
      formatValueLabelFn: widget.formatValueLabelFn,
      formatValueLabelWithK: widget.formatValueLabelWithK,
      fullscreenGridLine: widget.gridLineStyle.fullscreenGridLine,
      showXAxisLabels: widget.gridLineStyle.showXAxisLabels,
      pointsMappingX: pointsMappingX,
      pointsMappingY: pointsMappingY,
      chartEvents: widget.chartEvents,
      eventRects: eventRects,
      chartEventStyle: widget.chartEventStyle,
      maxValue: _maxValue,
      minValue: _minValue,
      maxVolume: _maxVolume,
      showCandles: widget.showCandles,
      showLongitudeLines: widget.showLongitudeLines,
    );
    if (parentSize != null &&
        (oldParentSize != null && oldParentSize != parentSize ||
            backgroundPainter == null ||
            (backgroundPainter != null &&
                newBackgroundPainter.shouldRepaint(backgroundPainter!)) ||
            backgroundPicture == null)) {
      oldParentSize = parentSize;
      backgroundPainter = newBackgroundPainter;
      var recorder = PictureRecorder();

      var canvas = Canvas(
          recorder, Rect.fromLTWH(0, 0, parentSize!.width, parentSize!.height));
      backgroundPainter!.paint(canvas, parentSize!);

      setState(() {
        backgroundPicture = recorder.endRecording();
      });
    }

    if (backgroundPicture == null) {
      if (widget.loadingWidget == null) {
        return Container(
          width: double.infinity,
          height: double.infinity,
          child: Center(
            child: CircularProgressIndicator(),
          ),
        );
      } else {
        return widget.loadingWidget!;
      }
    }
    var cursorPosition = widget.cursorPosition;
    var oldIsFirstTouch = isFirstTouch;
    isFirstTouch = cursorPosition.dx < 0;
    return CustomPaint(
      size: Size.infinite,
      painter: _CandleStickChartPainter(
        data,
        volumeProp: widget.volumeProp,
        labelPrefix: candleSticksStyle.labelPrefix,
        valueLabelBoxType: candleSticksStyle.valueLabelBoxType,
        formatValueLabelFn: widget.formatValueLabelFn,
        formatValueLabelWithK: widget.formatValueLabelWithK,
        pointsMappingX: pointsMappingX,
        pointsMappingY: pointsMappingY,
        chartEvents: widget.chartEvents,
        eventRects: eventRects,
        maxValue: _maxValue,
        minValue: _minValue,
        maxVolume: _maxVolume,
        infoBoxStyle: infoBoxStyle,
        cursorPosition: cursorPosition,
        cursorStyle: widget.cursorStyle,
        backgroundPicture: backgroundPicture,
        xAxisLabelHeight: candleSticksStyle.xAxisLabelHeight,
        isFirstTouch: oldIsFirstTouch,
      ),
    );
  }
}

class _CandleStickChartPainter extends CustomPainter {
  _CandleStickChartPainter(
    this.data, {
    required this.labelPrefix,
    required this.valueLabelBoxType,
    required this.volumeProp,
    required this.xAxisLabelHeight,
    required this.pointsMappingX,
    required this.pointsMappingY,
    required this.infoBoxStyle,
    required this.formatValueLabelWithK,
    required this.formatValueLabelFn,
    required this.cursorPosition,
    required this.cursorStyle,
    required this.chartEvents,
    required this.eventRects,
    required this.maxValue,
    required this.minValue,
    required this.maxVolume,
    required this.backgroundPicture,
    required this.isFirstTouch,
  });

  final List<CandleStickChartData> data;

  final double volumeProp;
  final String labelPrefix;

  final ValueLabelBoxType valueLabelBoxType;
  final List<ChartPointMapping> pointsMappingX;
  final List<ChartPointMapping> pointsMappingY;
  final bool formatValueLabelWithK;

  final FormatFn? formatValueLabelFn;

  final ChartInfoBoxStyle infoBoxStyle;

  final Offset cursorPosition;

  final CandleChartCursorStyle cursorStyle;

  final double minValue;
  final double maxValue;
  final double maxVolume;

  double _cursorX = -1;
  double _cursorY = -1;
  double _cursorYPrice = 0;
  int _cursorXTime = 0;

  CandleStickChartData? _selectedData;

  final double valueLabelWidth = 60.0;
  final double valueLabelFontSize = 10.0;
  final double valueLabelHeight = 20.0; // this must be valueLabelFontSize*2

  final double xAxisLabelWidth = 60;
  final double xAxisLabelHeight;

  final List<ChartEvent> chartEvents;
  final List<Rect> eventRects;

  final Picture? backgroundPicture;

  final bool isFirstTouch;

  void clearCursor() {
    _cursorX = -1;
    _cursorY = -1;
  }

  void _onPositionUpdate(Offset position, Size size) {
    final double mainChartHeight =
        CandleStickChartHelper.calculateMainChartHeight(
      size: size,
      volumeProp: volumeProp,
      xAxisLabelHeight: xAxisLabelHeight,
    );
    final double volumeHeight = CandleStickChartHelper.calculateVolumeHeight(
      size: size,
      volumeProp: volumeProp,
      xAxisLabelHeight: xAxisLabelHeight,
    );
    final double totalWidgetHeight = size.height;
    // find candle index by coords
    var i = pointsMappingX
        .indexWhere((el) => position.dx >= el.from && position.dx <= el.to);
    if (i == -1) {
      // candle is out of range or we are in candle padding
      i = pointsMappingX.indexWhere((el) => position.dx <= el.to);
      var i2 = pointsMappingX.indexWhere((el) => el.from >= position.dx);
      if (i == -1) {
        // out of range max, select the last candle
        i = pointsMappingX.length - 1;
      } else if (i2 <= 0) {
        // out of range min, select the first candle
        i = 0;
      } else {
        // find the nearest candle
        i2 -= 1;
        var delta1 = (position.dx - pointsMappingX[i].from).abs();
        var delta2 = (position.dx - pointsMappingX[i2].to).abs();
        if (delta2 < delta1) {
          i = i2;
        }
      }
    }
    // update x cursor
    var el = pointsMappingX.elementAt(i);
    var cursorMaxX = size.width - valueLabelWidth;
    var cursorOffset = cursorStyle.cursorOffset;
    var myYPosition =
        (position.dy - totalWidgetHeight + volumeHeight + xAxisLabelHeight) *
            -1;
    myYPosition += cursorOffset.dy;

    var positionPrice =
        (((maxValue - minValue) * myYPosition) / mainChartHeight) + minValue;

    if (isFirstTouch) {
      for (var j = 0; j < eventRects.length; j++) {
        if (eventRects[j].contains(position)) {
          var eventGroup = chartEvents[j];
          if (eventGroup.fn != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              eventGroup.fn(eventGroup);
            });
          }
          return;
        }
      }
    }
    if (position.dy - cursorOffset.dy > mainChartHeight ||
        position.dy - cursorOffset.dy < 0 ||
        position.dx - cursorOffset.dx > cursorMaxX) {
      clearCursor();
      return;
    }

    if (cursorStyle.cursorJumpToCandleCenter) {
      // set cursorx at the middle of the candle
      _cursorX = (el.from + el.to) / 2;
    } else {
      _cursorX = position.dx;
    }

    _cursorY = position.dy;

    _cursorY -= cursorOffset.dy;
    _cursorYPrice = positionPrice;
    _cursorXTime = data[i].dateTime?.millisecondsSinceEpoch ?? 0;
    _selectedData = data[i];
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPicture(backgroundPicture!);

    if (cursorPosition == null ||
        cursorPosition.dx == -1 ||
        cursorPosition.dy == -1) {
      clearCursor();
    } else {
      _onPositionUpdate(cursorPosition, size);
    }

    final double mainChartHeight =
        CandleStickChartHelper.calculateMainChartHeight(
      size: size,
      volumeProp: volumeProp,
      xAxisLabelHeight: xAxisLabelHeight,
    );

    var cursorPaint = Paint()
      ..color = cursorStyle.cursorColor
      ..strokeWidth = cursorStyle.cursorLineWidth;

    // draw cursor circle
    if (cursorStyle.showCursorCircle && _cursorX != -1 && _cursorY != -1) {
      canvas.drawCircle(
        Offset(_cursorX, _cursorY),
        3,
        cursorPaint,
      );
    }

    // draw cursor vertical line
    if (_cursorX != -1) {
      final max = mainChartHeight; // size gets to width
      double dashWidth = 5;
      var dashSpace = 5;
      double startY = 0;
      final space = dashSpace + dashWidth;
      if (cursorStyle.cursorLineDashed) {
        while (startY < max) {
          canvas.drawLine(Offset(_cursorX, startY),
              Offset(_cursorX, startY + dashWidth), cursorPaint);
          startY += space;
        }
      } else {
        canvas.drawLine(
          Offset(_cursorX, 0),
          Offset(_cursorX, max),
          cursorPaint,
        );
      }
      // draw x axis cursor label
      var labelPath = Path();
      var halfLabelWidth = xAxisLabelWidth / 2;
      var labelLeft = math.max(_cursorX - halfLabelWidth, 0.0);
      labelPath.moveTo(labelLeft, max);
      labelPath.relativeLineTo(xAxisLabelWidth, 0);
      labelPath.relativeLineTo(0, xAxisLabelHeight);
      labelPath.relativeLineTo(-xAxisLabelWidth, 0);
      labelPath.relativeLineTo(0, -xAxisLabelHeight);
      canvas.drawPath(
          labelPath, Paint()..color = cursorStyle.cursorLabelBoxColor);
      var cursorDateTime = DateTime.fromMillisecondsSinceEpoch(_cursorXTime);
      final Paragraph paragraph =
          CandleStickChartHelper.getParagraphBuilderFromString(
        value: intl.DateFormat(cursorStyle.cursorXAxisFormatString)
            .format(cursorDateTime),
        textColor: cursorStyle.cursorTextColor,
        fontSize: valueLabelFontSize,
      ).build()
            ..layout(
              ParagraphConstraints(
                width: valueLabelWidth,
              ),
            );
      canvas.drawParagraph(
          paragraph, Offset(labelLeft, max + valueLabelFontSize / 2));
    }

    if (_cursorY != -1) {
      // draw cursor horizontal line
      CandleStickChartHelper.drawValueLabel(
        canvas: canvas,
        size: size,
        value: _cursorYPrice,
        lineColor: cursorStyle.cursorColor,
        boxColor: cursorStyle.cursorLabelBoxColor,
        textColor: cursorStyle.cursorTextColor,
        lineWidth: cursorStyle.cursorLineWidth,
        dashed: cursorStyle.cursorLineDashed,
        fullscreenGridLine: false,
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

      var infoBoxBackgroundColor = infoBoxStyle.backgroundColor!
          .withOpacity(infoBoxStyle.backgroundOpacity);
      var open = infoBoxStyle.formatValuesFn!(_selectedData!.open);
      var close = infoBoxStyle.formatValuesFn!(_selectedData!.close);
      var high = infoBoxStyle.formatValuesFn!(_selectedData!.high);
      var low = infoBoxStyle.formatValuesFn!(_selectedData!.low);
      var volume = CandleStickChartValueFormat.formatPricesWithAllLetters(
          _selectedData!.volume ?? 0);
      var date = DateTime.fromMillisecondsSinceEpoch(_cursorXTime);
      var dateStr = intl.DateFormat(infoBoxStyle.dateFormatStr).format(date);
      String infoBoxText = [
        dateStr,
        "${infoBoxStyle.chartI18N.open}: $open",
        "${infoBoxStyle.chartI18N.close}: $close",
        "${infoBoxStyle.chartI18N.high}: $high",
        "${infoBoxStyle.chartI18N.low}: $low",
        "${infoBoxStyle.chartI18N.volume}: $volume",
      ].join('\n');
      var infoBoxTextPainter = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: infoBoxText,
          style: TextStyle(
            color: infoBoxStyle.textColor,
            fontWeight: infoBoxStyle.fontWeight,
            fontSize: infoBoxStyle.textFontSize,
          ),
        ),
      )..layout(
          minWidth: valueLabelWidth * 1.5,
          maxWidth: valueLabelWidth * 2,
        );
      double infoBoxBorderWidth = infoBoxStyle.borderWidth;
      double infoBoxMargin = infoBoxStyle.margin;
      double infoBoxPadding = infoBoxStyle.padding;
      var infoBoxWidth =
          infoBoxTextPainter.width + (infoBoxBorderWidth + infoBoxPadding) * 2;
      var infoBoxHeight =
          infoBoxTextPainter.height + (infoBoxBorderWidth + infoBoxPadding) * 2;
      var infoBoxWidthAndMargin = infoBoxWidth + infoBoxMargin;
      var infoBoxHeightAndMargin = infoBoxHeight + infoBoxMargin;
      var infoBoxPath = Path();
      double infoBoxLeft, infoBoxTop;
      double infoBoxFingerOffset = infoBoxStyle.infoBoxFingerOffset;
      double fingerOffsetRatio =
          10 * (1 - _cursorY / (infoBoxHeightAndMargin + infoBoxMargin));
      fingerOffsetRatio = math.max(0, fingerOffsetRatio); // not smaller than 0
      fingerOffsetRatio = math.min(1, fingerOffsetRatio); // not bigger than 1
      infoBoxFingerOffset *= fingerOffsetRatio; // get the proportional offset
      if (_cursorX >
          infoBoxWidthAndMargin + infoBoxMargin + infoBoxFingerOffset) {
        infoBoxLeft = _cursorX - infoBoxWidthAndMargin - infoBoxMargin;
        infoBoxFingerOffset *= -1;
      } else {
        infoBoxLeft = _cursorX + infoBoxMargin * 2;
      }
      if (_cursorY > infoBoxHeightAndMargin + infoBoxMargin) {
        infoBoxTop = _cursorY - infoBoxHeightAndMargin - infoBoxMargin;
      } else {
        infoBoxTop = infoBoxMargin;
        infoBoxLeft += infoBoxFingerOffset;
      }
      infoBoxPath.addRect(
          Rect.fromLTWH(infoBoxLeft, infoBoxTop, infoBoxWidth, infoBoxHeight));
      canvas.drawPath(infoBoxPath, Paint()..color = infoBoxBackgroundColor);
      canvas.drawPath(
          infoBoxPath,
          Paint()
            ..color = infoBoxStyle.borderColor ?? Colors.red
            ..style = PaintingStyle.stroke
            ..strokeWidth = infoBoxBorderWidth);
      infoBoxTextPainter.paint(
          canvas,
          Offset(
            infoBoxLeft + infoBoxMargin + infoBoxBorderWidth + infoBoxPadding,
            infoBoxTop + infoBoxMargin + infoBoxBorderWidth + infoBoxPadding,
          ));
    }
  }

  @override
  bool shouldRepaint(_CandleStickChartPainter old) {
    return backgroundPicture != old.backgroundPicture ||
        cursorStyle != old.cursorStyle ||
        cursorPosition.dx != old.cursorPosition.dx ||
        cursorPosition.dy != old.cursorPosition.dy ||
        infoBoxStyle != old.infoBoxStyle;
  }
}
