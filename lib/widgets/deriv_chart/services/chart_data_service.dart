import 'dart:developer';

import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/models/chart_state.dart';
import 'package:deriv_chart/deriv_chart.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:get_it/get_it.dart';

class ChartDataService {
  Future<List<Candle>> fetchCandleData(
      {required int traderId,
      required int symbolId,
      required ProtoOATrendbarPeriod period,
      required int count,
      required int toEpoch,
      int? from}) async {
    try {
      var trader = GetIt.I<UserState>().selectedTrader;
      if (!trader.remoteApi.isConnected) return [];

      // حساب بداية الفترة بناءً على count
      final int fromEpoch = DateTime.fromMillisecondsSinceEpoch(toEpoch)
          .subtract(Duration(seconds: period.granularity * count))
          .millisecondsSinceEpoch;

      final response = await trader.remoteApi.sendGetTrendbars(
        traderId,
        symbolId,
        count,
        period,
        from ?? fromEpoch,
        toEpoch,
      );

      return response.trendbar
          .map((bar) => Candle(
                epoch: (bar.utcTimestampInMinutes ?? 0) * 60 * 1000,
                open: SymbolData.humanicRateFromSystem(
                    (bar.low ?? 55) + (bar.deltaOpen ?? 0)),
                high: SymbolData.humanicRateFromSystem(
                    (bar.low ?? 55) + (bar.deltaHigh ?? 0)),
                low: SymbolData.humanicRateFromSystem(bar.low ?? 0),
                ask: SymbolData.humanicRateFromSystem(
                    (bar.low ?? 55) + (bar.deltaOpen ?? 0)),
                bid: SymbolData.humanicRateFromSystem(
                    (bar.low ?? 55) + (bar.deltaClose ?? 0)),
                close: SymbolData.humanicRateFromSystem(
                    (bar.low ?? 55) + (bar.deltaClose ?? 0)),
              ))
          .toList();
    } catch (e) {
      log("****************************************************************");
      throw Exception('Failed to fetch candle data: $e');
    }
  }

  Future<void> loadCandlestickData(
      ChartState _chartState, int idTrader, SymbolData symbol) async {
    const int maxAttempts = 5;
    int attempt = 0;
    bool dataLoaded = false;

    _chartState.setLoading(true);
    _chartState.setError(false);

    final int granularityMs = _chartState.period.value.granularity * 1000;
    final int currentEpoch = DateTime.now().millisecondsSinceEpoch;
    int alignedEpoch = (currentEpoch ~/ granularityMs) * granularityMs;

    const int count = 250; // أقصى عدد شمعات تسحبه

    try {
      while (attempt < maxAttempts && !dataLoaded) {
        final data = await fetchCandleData(
          traderId: idTrader,
          symbolId: symbol.id,
          period: _chartState.period.value,
          count: count,
          toEpoch: alignedEpoch,
        );

        log("-------------------${DateTime.fromMillisecondsSinceEpoch(alignedEpoch)}-----------${data.length}");

        if (data.isNotEmpty) {
          // تحقق هل الشمعة الحالية موجودة
          bool hasCurrentCandle = data.any((c) => c.epoch == alignedEpoch);
          if (!hasCurrentCandle) {
            final lastCandle = data.last;
            data.add(Candle(
              epoch: alignedEpoch,
              open: lastCandle.close,
              high: lastCandle.close,
              low: lastCandle.close,
              close: lastCandle.close,
              ask: lastCandle.ask,
              bid: lastCandle.bid,
            ));
          }

          _chartState.addCachCandle(
            symbol.id,
            data,
          );
          dataLoaded = true; // تم تحميل البيانات بنجاح
        } else {
          attempt++;
          // تأخير التاريخ أكثر للخلف
          alignedEpoch -= (_chartState.period.value.granularity *
              1000 *
              (count * 2) *
              attempt);
          log("---- No Data, Trying Older Date: ${DateTime.fromMillisecondsSinceEpoch(alignedEpoch)} --- Attempt: $attempt");
        }
      }

      if (!dataLoaded) {
        print("لم يتم العثور على بيانات بعد $maxAttempts محاولات.");
        _chartState.setError(true);
      }
    } catch (e) {
      print('Error loading trendbars: $e');
      _chartState.setError(true);
    } finally {
      _chartState.setLoading(false);
    }
  }

//   Future<void> loadCandlestickData(
//       ChartState _chartState, int idTrader, SymbolData symbol) async {
//     try {
//       _chartState.setLoading(true);
//       _chartState.setError(false);

//       final currentTime = DateTime.now();
//       final int granularityMs = _chartState.period.value.granularity * 1000;
//       final int currentEpoch = currentTime.millisecondsSinceEpoch;
//       final int alignedEpoch = (currentEpoch ~/ granularityMs) * granularityMs;

//       const int count = 250; // أقصى عدد شمعات تسحبه
//       final data = await fetchCandleData(
//         traderId: idTrader,
//         symbolId: symbol.id,
//         period: _chartState.period.value,
//         count: count,
//         toEpoch: alignedEpoch,
//       );

// log("-------------------${DateTime.fromMillisecondsSinceEpoch(alignedEpoch)}-----------${data.length}");
//       bool hasCurrentCandle = data.any((c) => c.epoch == alignedEpoch);
//       if (!hasCurrentCandle && data.isNotEmpty) {
//         final lastCandle = data.last;
//         data.add(Candle(
//           epoch: alignedEpoch,
//           open: lastCandle.close,
//           high: lastCandle.close,
//           low: lastCandle.close,
//           close: lastCandle.close,
//           ask: lastCandle.ask,
//           bid: lastCandle.bid,
//         ));
//       }

//       if (data.isNotEmpty) {
//         _chartState.addCachCandle(
//           symbol.id,
//           data,
//         );
//       }
//       _chartState.setLoading(false);
//       _chartState.setError(false);
//     } catch (e) {
//       print('Error loading trendbars: $e');
//       _chartState.setError(true);
//       _chartState.setLoading(false);
//     }
//   }

  Future<void> loadMoredata(ChartState _chartState, int symbolId, int traderId,
      {int fromEpoch = 0, int? rCount}) async {
    if (rCount != null) {
      _chartState.updateRetryCount(0);
    }
    if (_chartState.retryCount >= 10) return;
    try {
      _chartState.setLoading(true);
      final data = await fetchCandleData(
        traderId: traderId,
        symbolId: symbolId,
        period: _chartState.period.value,
        from: _chartState.retryCount > 2 ? 0 : null,
        count: 250,
        toEpoch: _chartState.candles.first.epoch,
      );

      final updatedCandles = [...data, ..._chartState.candles];
      _chartState.addCachCandle(symbolId, updatedCandles);
      _chartState.setLoading(false);

      if (data.length < 40) {
        _chartState.updateRetryCount(_chartState.retryCount + 1);
        var date = DateTime.fromMillisecondsSinceEpoch(fromEpoch)
            .subtract(_chartState.period.value.delay);
        await loadMoredata(_chartState, symbolId, traderId,
            fromEpoch: date.millisecondsSinceEpoch);
      } else {
        _chartState.updateRetryCount(0);
      }
    } catch (e) {
      print('Error loading trendbars: $e');
      _chartState.setLoading(false);
    }
  }

  Future<void> onChangePeriod(ProtoOATrendbarPeriod per, ChartState _chartState,
      TraderData trader, SymbolData symbol) async {
    if (_chartState.isLoading.value || per == _chartState.period.value) return;
    _chartState.setLoading(true);
    _chartState.clearCandles();
    _chartState.updatePeriod(per);
    await Future.delayed(Duration(milliseconds: 200));
    var data = _chartState.getCachCandles(symbol.id);
    if (data != null && data.isNotEmpty) {
      _chartState.assignAllCandles(data);
      _chartState.setLoading(false);
    }
    loadCandlestickData(_chartState, trader.id, symbol);
  }

  void handleSpotEvent(
      {required ProtoOASpotEvent event,
      required SymbolData symbol,
      required List<Tick> currentCandles,
      required ProtoOATrendbarPeriod period,
      required ChartState chartState}) {
    if (event.symbolId == symbol.id) {
      if (symbol.isMarketClosed()) return;

      final DateTime timestamp = DateTime.now();
      final int currentEpoch = timestamp.millisecondsSinceEpoch;
      final int granularityMs = period.granularity * 1000;
      final int newEpoch = (currentEpoch ~/ granularityMs) * granularityMs;

      final double bidPrice =
          SymbolData.humanicRateFromSystem(event.bid ?? symbol.bid!);
      final double askPrice =
          SymbolData.humanicRateFromSystem(event.ask ?? symbol.ask!);

      if (currentCandles.isNotEmpty &&
          currentEpoch - currentCandles.last.epoch < granularityMs) {
        print(
            "-------------------------------------${askPrice}--------${bidPrice}");

        // Update the current candle
        final updatedCandles = List<Tick>.from(currentCandles);
        final lastCandle = updatedCandles.last as Candle;

        final double newHigh =
            bidPrice > lastCandle.high ? bidPrice : lastCandle.high;
        final double newLow =
            bidPrice < lastCandle.low ? bidPrice : lastCandle.low;
        updatedCandles[updatedCandles.length - 1] = Candle(
            epoch: lastCandle.epoch,
            open: lastCandle.open,
            high: newHigh,
            low: newLow,
            close: bidPrice,
            ask: askPrice,
            bid: bidPrice);

        chartState.updateCandles(updatedCandles);
      } else {
        // Create a new candle
        final double previousClose =
            currentCandles.isNotEmpty ? currentCandles.last.close : askPrice;

        final double newHigh =
            bidPrice > previousClose ? bidPrice : previousClose;
        final double newLow =
            bidPrice < previousClose ? bidPrice : previousClose;

        final updatedCandles = List<Tick>.from(currentCandles);
        updatedCandles.add(Candle(
            epoch: newEpoch,
            open: previousClose,
            high: newHigh,
            low: newLow,
            close: bidPrice,
            ask: askPrice,
            bid: bidPrice));
        chartState.updateCandles(updatedCandles);
        // chartState.addCachCandle(symbol.id, updatedCandles);
      }
    }
  }
}
