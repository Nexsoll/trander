// ignore_for_file: always_specify_types

import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'package:deriv_chart/deriv_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import '../widgets/dialog_chart.dart';
import '../models/candle_stick_chart_data.dart';
import '../models/chart_event.dart';
import '../models/model_chart.dart';
import '../models/utils.dart';

class ChatDataController extends GetxController {
  ChatDataController({required this.symbolData});
  final SymbolData symbolData;
  late SymbolData symbol;
  RxList<CandleStickChartData> data = <CandleStickChartData>[].obs;
  RxList<AssetEventCollection> assetEventCollections =
      <AssetEventCollection>[].obs;
  RxBool darkMode = true.obs;
  Rx<Offset> cursorPosition = const Offset(-1, -1).obs;
  var assetEventCollectionsMap = HashMap<DateTime, AssetEventCollection>();
  RxList<ChartEvent> chartEvents = <ChartEvent>[].obs;
  int? stopLossRate;
  int? takeProfitRate;
  late TraderData trader;
  double maxValue = double.negativeInfinity;
  double minValue = double.infinity;

  @override
  void onInit() {
    symbol = symbolData;
    super.onInit();
    trader = GetIt.I<UserState>().selectedTrader;
    trader.remoteApi.subscribe<ProtoOASpotEvent>(_onHandleSpotEvent);
    _loadCandlestickData();
    calucteMaxMinValue();
  }

  @override
  void onClose() {
    trader.remoteApi.unsubscribe<ProtoOASpotEvent>(_onHandleSpotEvent);
    super.onClose();
  }

  void getDataFromMinChart() {
    var controller = Get.find<DerivController>();
    var candles = controller.getCandles(symbol.id);
    // if (controller.stopLoss > -1) {
    //   stopLossRate = controller.stopLoss.value;
    // }

    // أخذ آخر 200 شمعة فقط
    var limitedCandles =
        candles.length > 50 ? candles.sublist(candles.length - 50) : candles;

    data.assignAll(limitedCandles
        .map((candle) => CandleStickChartData(
              dateTime: DateTime.fromMillisecondsSinceEpoch(candle.epoch),
              volume: 0,
              open: candle.open,
              high: candle.high,
              low: candle.low,
              close: candle.close,
            ))
        .toList()
        .reversed
        .toList());
    // calucteMaxMinValue();
    // update();
  }

  // void addDataTOMinChart() {
  //   var controller = Get.find<DerivController>();
  //   if (data.isEmpty) {
  //     return;
  //   }
  //   var candls = data
  //       .map((candle) => Candle(
  //             epoch: candle.dateTime!.millisecondsSinceEpoch,
  //             bid: SymbolData.humanicRateFromSystem(symbol.bid ?? 0),
  //             ask: candle.close,
  //             open: candle.open,
  //             high: candle.high,
  //             low: candle.low,
  //             close: candle.close,
  //           ))
  //       .toList();
  //   // controller.addCandle(symbol.id, candls);
  // }

  void calucteMaxMinValue() {
    if (data.isNotEmpty) {
      var _maxValue = data.last.open;
      var _minValue = data.last.close;
      if (_maxValue > maxValue) {
        maxValue = _maxValue;
      }
      if (_minValue < minValue) {
        minValue = _minValue;
      }
      if (maxValue == minValue) {
        minValue = minValue - (minValue * 0.05);
      }
    }
  }

  void setCursorPosition(Offset newPosition) {
    cursorPosition.value = newPosition;
  }

  void clearCursor() {
    cursorPosition.value = const Offset(-1, -1);
  }

  void changeSymbol(SymbolData newSymbol) {
    symbol = newSymbol;
    data.clear();
    assetEventCollections.clear();
    assetEventCollectionsMap.clear();
    chartEvents.clear();
    maxValue = double.negativeInfinity;
    minValue = double.infinity;
    update();
    _loadCandlestickData();
  }

  Future<void> _loadCandlestickData() async {
    final remoteAPI = trader.remoteApi;
    getDataFromMinChart();

    const period = ProtoOATrendbarPeriod.m1;
    try {
      final response = await remoteAPI.sendGetTrendbars(
        trader.id,
        symbol.id,
        50,
        period,
        0,
        DateTime.now().millisecondsSinceEpoch,
      );
      maxValue = double.negativeInfinity;
      minValue = double.infinity;
      data.value = response.trendbar
          .map((bar) => CandleStickChartData(
                dateTime: DateTime.fromMillisecondsSinceEpoch(
                    bar.utcTimestampInMinutes! * 60 * 1000),
                volume: bar.volume.toDouble() / 1000,
                open: SymbolData.humanicRateFromSystem(
                    (bar.low ?? 55) + (bar.deltaOpen ?? 0)),
                high: SymbolData.humanicRateFromSystem(
                    (bar.low ?? 55) + (bar.deltaHigh ?? 0)),
                low: SymbolData.humanicRateFromSystem(bar.low ?? 0),
                close: SymbolData.humanicRateFromSystem(
                    (bar.low ?? 55) + (bar.deltaClose ?? 0)),
              ))
          .toList();
      // printData();
      calucteMaxMinValue();
      // addDataTOMinChart();
      // update();
    } catch (e) {
      print('Error loading trendbars: $e');
    }
  }

  void setCorrecntSLRate(int? rate) {
    stopLossRate = rate;
    update();
  }

  void setCorrecntTPRate(int? rate) {
    takeProfitRate = rate;
    update();
  }

  Future<void> _onHandleSpotEvent(ProtoOASpotEvent event) async {
    if (event.symbolId == symbol.id && event.bid != null) {
      final DateTime timestamp = DateTime.now();
      final double bidPrice =
          SymbolData.humanicRateFromSystem(event.bid ?? symbol.bid!);
      final double askPrice =
          SymbolData.humanicRateFromSystem(event.ask ?? symbol.ask!);

      if (data.isNotEmpty &&
          data.last.dateTime?.minute == timestamp.minute &&
          data.last.dateTime?.hour == timestamp.hour) {
        data[data.length - 1] = CandleStickChartData(
          dateTime: data.last.dateTime,
          open: askPrice,
          high: max(data.last.high, bidPrice),
          low: min(data.last.low, bidPrice),
          close: bidPrice,
          volume: data.last.volume,
        );
        data.refresh(); // Trigger UI update for list item change
      } else {
        data.add(CandleStickChartData(
          dateTime: timestamp,
          open: askPrice,
          high: bidPrice,
          low: bidPrice,
          close: bidPrice,
          volume: 0,
        ));
      }
      calucteMaxMinValue();
    }
  }

  void initializeChartEvents(
      BuildContext context, VoidCallback clearCursorCallback) {
    if (chartEvents.isEmpty) {
      for (final assetEventCollection in assetEventCollections) {
        var dateTime = assetEventCollection.dateTime;
        assetEventCollectionsMap[dateTime] = assetEventCollection;
        final assetEvents = assetEventCollection.assetEvents;
        String circleText;
        var eventType = assetEvents.first.type;
        if (assetEvents.length > 1 &&
            !assetEvents.every((e) => e.type == eventType)) {
          circleText = assetEvents.length.toString();
        } else {
          circleText = getCircleLetter(eventType);
        }
        chartEvents.add(ChartEvent(
          dateTime: dateTime,
          circleText: circleText,
          fn: buildDialog(
            context,
            assetEventCollectionsMap,
            clearCursorCallback,
          ),
        ));
      }
    }
  }
}
