// ignore_for_file: always_specify_types

import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/widgets/library_chart.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/styles/candle_chart_cursor_style.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/styles/chart_grid_line_style.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/styles/chart_info_box_style.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/styles/candle_sticks_style.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'controller/chart_controller.dart';
import 'models/chart_event_style.dart';
import 'models/format_fn.dart';
import 'models/line_value.dart';

class ChartSymobllData extends StatelessWidget {
  const ChartSymobllData({
    super.key,
    required this.symbol,
    this.showToolbar,
    this.showRotNotif,
    this.onTapCloseTip,
  });

  final SymbolData symbol;
  final bool? showToolbar;
  final bool? showRotNotif;
  final VoidCallback? onTapCloseTip;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ChatDataController>(
      init: ChatDataController(symbolData: symbol),
      builder: (controller) {
        if (controller.data.isEmpty || controller.data.length < 5) {
          return const Center(child: CircularProgressIndicator());
        }

        final lastData =
            controller.data.isNotEmpty ? controller.data.last : null;
        if (lastData == null) {
          return const Center(child: Text('لا يوجد بيانات متاحة'));
        }

        ChartInfoBoxStyle infoBoxStyle;
        Color cursorColor;
        if (controller.darkMode.isTrue) {
          infoBoxStyle = ChartInfoBoxThemes.getDarkTheme();
          cursorColor = Colors.white;
        } else {
          infoBoxStyle = ChartInfoBoxThemes.getLightTheme();
          cursorColor = Colors.black;
        }

        infoBoxStyle.dateFormatStr = 'dd/MM/yyyy';
        infoBoxStyle.chartI18N = const CandleChartI18N(
          open: 'Abertura',
          close: 'Fecha',
          high: 'Máxima',
          low: 'Mínima',
        );

        controller.initializeChartEvents(context, controller.clearCursor);

        return OrientationBuilder(
          builder: (context, orientation) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: GestureDetector(
                onLongPressStart: (detail) {
                  controller.setCursorPosition(detail.localPosition);
                },
                onLongPressMoveUpdate: (detail) {
                  controller.setCursorPosition(detail.localPosition);
                },
                onTapDown: (detail) {
                  controller.setCursorPosition(detail.localPosition);
                },
                onHorizontalDragStart: (detail) {
                  controller.setCursorPosition(detail.localPosition);
                },
                onHorizontalDragUpdate: (detail) {
                  controller.setCursorPosition(detail.localPosition);
                },
                onVerticalDragStart: (detail) {
                  controller.setCursorPosition(detail.localPosition);
                },
                onVerticalDragUpdate: (detail) {
                  controller.setCursorPosition(detail.localPosition);
                },
                onTapUp: (detail) {
                  controller.clearCursor();
                },
                onVerticalDragEnd: (detail) {
                  controller.clearCursor();
                },
                onHorizontalDragEnd: (detail) {
                  controller.clearCursor();
                },
                onLongPressEnd: (detail) {
                  controller.clearCursor();
                },
                child: Obx(
                  () => // Wrap only the chart with Obx for optimization
                      CandleStickChart(
                    maxValue: controller.maxValue,
                    minValue: controller.minValue,
                    data: controller.data,
                    showCandles: false,
                    showLongitudeLines: false,
                    gridLineStyle: const ChartGridLineStyle(
                      gridLineAmount: 14,
                      showXAxisLabels: false,
                      enableGridLines: true,
                    ),
                    candleSticksStyle: CandleSticksStyle(
                      increaseColor: THEME.blue,
                      labelPrefix: '',
                      shadowLineWidth: 5,
                      xAxisLabelHeight: 5,
                      valueLabelBoxType: ValueLabelBoxType.arrowTag,
                    ),
                    volumeProp: 0.0,
                    formatValueLabelWithK: false,
                    infoBoxStyle: infoBoxStyle,
                    cursorStyle: CandleChartCursorStyle(
                      cursorColor: cursorColor,
                      showCursorCircle: false,
                      cursorOffset: const Offset(0, 50),
                      cursorLabelBoxColor: Colors.green,
                    ),
                    cursorPosition: controller.cursorPosition.value,
                    lineValues: [
                      LineValue(
                        value: lastData.close,
                        lineColor: THEME.blue,
                        dashed: true,
                      ),
                      LineValue(
                        value: lastData.open,
                        lineColor: THEME.red,
                        dashed: true,
                      ),
                      if (controller.stopLossRate != null)
                        LineValue(
                          value: SymbolData.humanicRateFromSystem(
                              controller.stopLossRate!),
                          lineColor: Colors.orange,
                          dashed: true,
                        ),
                      if (controller.takeProfitRate != null)
                        LineValue(
                          value: SymbolData.humanicRateFromSystem(
                              controller.takeProfitRate!),
                          lineColor: Colors.green,
                          dashed: true,
                        ),
                    ],
                    chartEvents: controller.chartEvents,
                    chartEventStyle: ChartEventStyle(
                      textStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                      circleRadius: 13,
                      circlePaint: Paint()
                        ..color = Colors.orange
                        ..style = PaintingStyle.fill,
                      circleBorderPaint: Paint()
                        ..color = Colors.orange
                        ..style = PaintingStyle.stroke,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
