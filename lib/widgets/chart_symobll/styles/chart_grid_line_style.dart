import 'package:flutter/material.dart';

class ChartGridLineStyle {
  const ChartGridLineStyle({
    this.gridLineColor = Colors.grey,
    this.gridLineAmount = 5,
    this.gridLineWidth = 0.5,
    this.gridLineLabelColor = Colors.grey,
    this.xAxisLabelCount = 3,
    this.showXAxisLabels = true,
    this.fullscreenGridLine = false,
    this.enableGridLines = true,
  });

  final Color gridLineColor;
  final int gridLineAmount;
  final double gridLineWidth;
  final Color gridLineLabelColor;
  final int xAxisLabelCount;
  final bool showXAxisLabels;
  final bool fullscreenGridLine;
  final bool enableGridLines;

  @override
  bool operator ==(Object o) {
    return o is ChartGridLineStyle &&
        gridLineColor == o.gridLineColor &&
        gridLineAmount == o.gridLineAmount &&
        gridLineWidth == o.gridLineWidth &&
        gridLineLabelColor == o.gridLineLabelColor &&
        xAxisLabelCount == o.xAxisLabelCount &&
        showXAxisLabels == o.showXAxisLabels &&
        fullscreenGridLine == o.fullscreenGridLine &&
        enableGridLines == o.enableGridLines;
  }

  @override
  int get hashCode => Object.hash(
        gridLineColor,
        gridLineAmount,
        gridLineWidth,
        gridLineLabelColor,
        xAxisLabelCount,
        showXAxisLabels,
        fullscreenGridLine,
        enableGridLines,
      );
}
