import 'package:flutter/material.dart';
import '../models/candle_stick_chart_value_format.dart';

class ChartInfoBoxStyle {
  ChartInfoBoxStyle({
    this.backgroundColor,
    required this.backgroundOpacity,
    this.textColor,
    this.borderColor,
    required this.textFontSize,
    required this.borderWidth,
    this.formatValuesFn,
    required this.dateFormatStr,
    required this.fontWeight,
    required this.infoBoxFingerOffset,
    required this.padding,
    required this.margin,
    required this.chartI18N,
  });

  Color? backgroundColor;
  double backgroundOpacity;
  Color? textColor;
  Color? borderColor;
  double textFontSize;
  double borderWidth;
  Function? formatValuesFn;
  String dateFormatStr;
  FontWeight fontWeight;
  double infoBoxFingerOffset;
  double padding;
  double margin;
  CandleChartI18N chartI18N;

  @override
  bool operator ==(Object o) {
    return o is ChartInfoBoxStyle &&
        backgroundOpacity == o.backgroundOpacity &&
        textColor == o.textColor &&
        borderColor == o.borderColor &&
        textFontSize == o.textFontSize &&
        borderWidth == o.borderWidth &&
        formatValuesFn == o.formatValuesFn &&
        dateFormatStr == o.dateFormatStr &&
        fontWeight == o.fontWeight &&
        infoBoxFingerOffset == o.infoBoxFingerOffset &&
        padding == o.padding &&
        margin == o.margin &&
        chartI18N == o.chartI18N;
  }

  @override
  int get hashCode => Object.hash(
        backgroundColor.hashCode,
        backgroundOpacity.hashCode,
        textColor.hashCode,
        borderColor.hashCode,
        textFontSize.hashCode,
        borderWidth.hashCode,
        formatValuesFn.hashCode,
        dateFormatStr.hashCode,
        fontWeight.hashCode,
        infoBoxFingerOffset.hashCode,
        padding.hashCode,
        margin.hashCode,
        chartI18N.hashCode,
      );
}

class ChartInfoBoxThemes {
  static ChartInfoBoxStyle getDarkTheme() {
    return ChartInfoBoxStyle(
      backgroundColor: Colors.black87,
      backgroundOpacity: 0.8,
      textColor: Colors.white,
      borderColor: Colors.white,
      textFontSize: 14,
      borderWidth: 2.5,
      fontWeight: FontWeight.normal,
      formatValuesFn: (double val) {
        return CandleStickChartValueFormat.formatPricesWithK(val);
      },
      dateFormatStr: 'MM/dd/yyyy',
      infoBoxFingerOffset: 40,
      margin: 1.25,
      padding: 3,
      chartI18N: const CandleChartI18N(),
    );
  }

  static ChartInfoBoxStyle getLightTheme() {
    var layout = getDarkTheme();
    layout
      ..backgroundColor = Colors.white70
      ..backgroundOpacity = 0.92
      ..borderColor = Colors.black
      ..textFontSize = 12
      ..textColor = Colors.black;
    return layout;
  }
}

class CandleChartI18N {
  const CandleChartI18N({
    this.open = 'Open',
    this.close = 'Close',
    this.high = 'High',
    this.low = 'Low',
    this.volume = 'Volume',
  });

  final String open;
  final String close;
  final String high;
  final String low;
  final String volume;

  @override
  bool operator ==(Object o) {
    return o is CandleChartI18N &&
        open == o.open &&
        close == o.close &&
        high == o.high &&
        low == o.low &&
        volume == o.volume;
  }

  @override
  int get hashCode => Object.hash(
        open,
        close,
        high,
        low,
        volume,
      );
}
