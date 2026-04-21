import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/models/barrier_helper.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/models/position_calculator.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/widget/symbol_selection_widget.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/widget/trade_message_widget.dart';
import 'package:deriv_chart/deriv_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'widget/banner_sl_tp_tool.dart';
import 'widget/btn_textfiled_chart.dart';
import 'widget/circylar_model.dart';
import 'widget/loading_view.dart';
import 'widget/error_view.dart';

class FullscreenChart extends GetView<DerivController> {
  final AddOnsRepository<IndicatorConfig> indicatorsRepo;
  final AddOnsRepository<DrawingToolConfig> drawingToolsRepo;
  final DrawingTools drawingTools;
  const FullscreenChart(
      {super.key,
      required this.drawingTools,
      required this.drawingToolsRepo,
      required this.indicatorsRepo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          bool isLoading = controller.isLoading.value;
          bool isEmpty = controller.candles.isEmpty;

          return Column(
            children: <Widget>[
              if (controller.isLot.value) const BtnTextfiledChart(),
              Expanded(
                child: Stack(
                  children: <Widget>[
                    if (isLoading && (isEmpty || controller.candles.length < 4))
                      const LoadingView()
                    else if (controller.hasError.value &&
                        (isEmpty || controller.candles.length < 4))
                      ErrorView(
                        onRetry: () => controller.loadCandlestickData(),
                      )
                    else if (isEmpty || controller.candles.length < 4)
                      ErrorView(
                        isError: false,
                        message: "Not Found Data ",
                        onRetry: () => controller.loadCandlestickData(),
                      )
                    else
                      ClipRect(
                          child: DerivChart(
                        mainSeries:
                            controller.getDataSeries(controller.style.value),
                        markerSeries: MarkerSeries(
                          controller.splayMarkers.value,
                          activeMarker: controller.activeMarker.value,
                          markerIconPainter: MultipliersMarkerIconPainter(),
                        ),
                        drawingTools: drawingTools,
                        drawingToolsRepo: drawingToolsRepo,
                        indicatorsRepo: indicatorsRepo,
                        theme: THEME.chart,
                        chartAxisConfig: const ChartAxisConfig(
                          initialTopBoundQuote: 100, // الحد العلوي للمحور
                          initialBottomBoundQuote: 50, // الحد السفلي للمحور
                          maxCurrentTickOffset: 150, // الحد الأقصى للتمرير
                          defaultIntervalWidth: 25,
                          showQuoteGrid: true, // إظهار خطوط الشبكة للأسعار
                          showEpochGrid: true, // إخفاء خطوط الشبكة الزمنية
                          showFrame: true, // عرض الإطار
                          smoothScrolling: true, // تعطيل التمرير السلس
                        ),
                        circularItems: circularItems(context),
                        period: controller.period.value,
                        maxIntervalWidth: 14,
                        minIntervalWidth: 4,
                        msPerPx:
                            controller.period.value.granularity * 3000 / 25,
                        activeSymbol: controller.symbol.value.name,
                        annotations: _buildAnnotations(),
                        pipSize: controller.candles.isNotEmpty
                            ? (double.parse(controller.candles.last.close
                                        .toString()
                                        .split('.')[0]) >
                                    3
                                ? 2
                                : 4)
                            : 2,
                        granularity: controller.period.value.granularity * 1000,
                        controller: controller.chartController,
                        isLive: true,
                        opacity: 1.0,
                        onVisibleAreaChanged: (int leftEpoch, int rightEpoch) {
                          if (leftEpoch > 0 &&
                              controller.candles.isNotEmpty &&
                              !controller.isLoading.value) {
                            final firstCandleEpoch =
                                controller.candles.first.epoch;
                            if (leftEpoch <= firstCandleEpoch &&
                                controller.candles.length > 4) {
                              if (!controller.isLoading.value) {
                                // استخدام throttle لمنع الطلبات المتكررة
                                _throttledLoadMore(leftEpoch, controller);
                              }
                            }
                          }
                        },
                      )),
                    Positioned(
                        top: 10,
                        left: 10,
                        child: SymbolSelectionWidget(controller: controller)),
                    if ((controller.isEnableSLTP.value ||
                            controller.isDeal.value) &&
                        (!isEmpty && controller.candles.length > 4))
                      Positioned(
                        bottom: 15,
                        child: Container(
                          width: MediaQuery.of(context).size.width,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              BannerSlTpTool(),
                            ],
                          ),
                        ),
                      ),
                    if (controller.messages.isNotEmpty)
                      Positioned(
                        bottom: 30,
                        child: TradeMessageWidget(
                          messages: controller.messages,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // Keep only the necessary methods for annotations
  List<ChartAnnotation<ChartObject>> _buildAnnotations() {
    if (controller.candles.length <= 4) return [];

    final annotations = <ChartAnnotation<ChartObject>>[
      ...controller.sampleBarriers,
    ];

    if (controller.positionsSymbol.isNotEmpty &&
        !controller.isEnableSLTP.value) {
      annotations.addAll(
        controller.positionsSymbol.map(
          (position) => BarrierHelper.createPositionBarrier(
            position: position,
            onDragUpdate: (pos) => controller.onToggleDeal(pos: pos),
          ),
        ),
      );
    }
    if (controller.orderSymbol.isNotEmpty && !controller.isEnableSLTP.value) {
      annotations.addAll(
        controller.orderSymbol.map(
          (order) => BarrierHelper.createOrderDataBarrier(
            order: order,
            onDragUpdate: (order) => controller.onToggleOrder(orderData: order),
          ),
        ),
      );
    }

    if (controller.isEnableSLTP.value) {
      annotations.add(BarrierHelper.createOrderBarrier(
        whenRateIs: controller.whenRateIs,
        nameOrder: controller.nameOrder,
        tradingAmount: controller.tradingAmount.value,
        color: controller.colorOrder,
        onDragUpdate: controller.onChangeLimitRate,
      ));
    }

    if (controller.isSLEnabled &&
        (controller.isEnableSLTP.value || controller.isDeal.value)) {
      annotations.add(BarrierHelper.createStopLossBarrier(
        stopLossValue: controller.stopLoss.value,
        title: controller.isDeal.value && controller.position?.stopLoss != null
            ? "SL  ${PositionCalculator.calculateStopLoss(controller.position!, controller.symbol.value)}  ${PositionCalculator.calculatePips(controller.position!, controller.stopLoss.value)}"
            : 'Stop loss',
        onDragUpdate: controller.onChangeSL,
      ));
    }

    if (controller.isTPEnabled &&
        (controller.isEnableSLTP.value || controller.isDeal.value)) {
      annotations.add(BarrierHelper.createTakeProfitBarrier(
        takeProfitValue: controller.takeProfit.value,
        title: controller.isDeal.value &&
                controller.position?.takeProfit != null
            ? "TP  ${PositionCalculator.calculateTakeProfit(controller.position!, controller.symbol.value)}   ${PositionCalculator.calculatePips(controller.position!, controller.takeProfit.value)}"
            : 'Take profit',
        onDragUpdate: controller.onChangeTP,
      ));
    }

    if (controller.candles.isNotEmpty) {
      if (controller.candles.last.ask != null) {
        annotations.add(BarrierHelper.createPriceBarrier(
          price: controller.candles.last.ask!,
          color: Colors.redAccent,
        ));
      }
      if (controller.candles.last.bid != null) {
        annotations.add(BarrierHelper.createPriceBarrier(
            price: controller.candles.last.bid!,
            color: const Color(0xFF26A69A),
            isMove: true));
      }
    }

    return annotations;
  }
}

// إضافة throttle لمنع الطلبات المتكررة
DateTime? _lastLoadMoreTime;
void _throttledLoadMore(int leftEpoch, DerivController controller) {
  final now = DateTime.now();
  if (_lastLoadMoreTime == null ||
      now.difference(_lastLoadMoreTime!).inMilliseconds > 500) {
    _lastLoadMoreTime = now;
    controller.loadMoredata(fromEpoch: leftEpoch, rCount: 0);
  }
}
