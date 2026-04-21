import 'dart:convert';
import 'dart:developer';

import 'package:ctrader_example_app/services/base_local_storage.dart';
import 'package:get/get.dart';
import 'package:deriv_chart/deriv_chart.dart';
import 'dart:collection';

class ChartState {
  final RxList<Tick> candles = <Tick>[].obs;
  final Rx<ChartStyle> style = ChartStyle.candles.obs;
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;
  final RxBool darkMode = true.obs;
  final Map<CacheKey, List<Tick>> cacheCandleMap = {};
  final RxList<Barrier> sampleBarriers = <Barrier>[].obs;
  final splayMarkers = SplayTreeSet<Marker>().obs;
  final Rx<ActiveMarker?> activeMarker = Rx<ActiveMarker?>(null);
  final ChartController chartController = ChartController();
  final Rx<ProtoOATrendbarPeriod> period = ProtoOATrendbarPeriod.m1.obs;
  late final BaseLocalStorage<String> storage;
  int retryCount = 0;

  bool _isInitialized = false;
  Future<void> initStorage() async {
    if (!_isInitialized) {
      storage = BaseLocalStorage<String>(boxName: 'cach_candles');
      await storage.init();
      _isInitialized = true;
    }
  }

  void addCachCandle(int symbolId, List<Tick> newCandles) {
    final key = CacheKey(symbolId, period.value);
    List<Tick> existingCandles = getCachCandles(symbolId);
    List<Tick> mergedCandles = [];

    if (existingCandles.isNotEmpty) {
      // Create a map of existing candles for easy lookup and update
      Map<int, Candle> existingCandleMap = {
        for (var c in existingCandles) (c as Candle).epoch: c as Candle
      };

      // Update existing candles and add new ones
      for (var newCandle in newCandles) {
        final candleEpoch = (newCandle as Candle).epoch;
        if (existingCandleMap.containsKey(candleEpoch)) {
          // Update existing candle with new data
          existingCandleMap[candleEpoch] = newCandle;
        } else {
          // Add new candle
          existingCandleMap[candleEpoch] = newCandle;
        }
      }

      // Convert map back to list and sort
      mergedCandles = existingCandleMap.values.toList()
        ..sort((a, b) => (a as Candle).epoch.compareTo((b as Candle).epoch));
    } else {
      mergedCandles = newCandles;
    }

    // Update storage and UI
    cacheCandleMap[key] = mergedCandles;
    updateCandles(mergedCandles);

    var data = mergedCandles.map((e) {
      final candle = e as Candle;
      return candle.toMap();
    }).toList();

    try {
      storage.save(key.localKey, jsonEncode(data));
    } catch (e) {
      log('Error saving cache: $e');
    }
  }

  List<Candle> getCachCandles(int symbolId) {
    final key = CacheKey(symbolId, period.value);

    if (cacheCandleMap.containsKey(key)) {
      return cacheCandleMap[key]!.map((e) => e as Candle).toList();
    }

    try {
      final String? storedData = storage.get(key.localKey);
      if (storedData != null) {
        final List<dynamic> jsonData = jsonDecode(storedData);
        final List<Candle> candles = jsonData
            .map((item) => Candle.fromMap(item as Map<String, dynamic>))
            .toList();

        cacheCandleMap[key] = candles;
        return candles;
      }
    } catch (e) {
      log('Error loading cache: $e');
    }

    return [];
  }

  void updateCandles(List<Tick> newCandles) {
    List<Candle> candleData = newCandles.map((tick) => tick as Candle).toList();
    candles.value = candleData;
  }

  void clearCandles() {
    candles.clear();
  }

  void assignAllCandles(List<Tick> newCandles) {
    // Convert List<Tick> to List<Candle> before assigning
    List<Candle> candleData = newCandles.map((tick) => tick as Candle).toList();
    candles.assignAll(candleData);
  }

  void toggleStyle() {
    switch (style.value) {
      case ChartStyle.ohlc:
        style.value = ChartStyle.line;
        break;
      case ChartStyle.line:
        style.value = ChartStyle.candles;
        break;
      case ChartStyle.candles:
        style.value = ChartStyle.hollow;
        break;
      default:
        style.value = ChartStyle.ohlc;
    }
  }

  DataSeries<Tick> getDataSeries(ChartStyle chartStyle) {
    if (candles.isNotEmpty && chartStyle != ChartStyle.line) {
      List<Candle> candleData = candles.cast<Candle>();
      switch (chartStyle) {
        case ChartStyle.hollow:
          return HollowCandleSeries(candleData);
        case ChartStyle.ohlc:
          return OhlcCandleSeries(candleData);
        default:
          return CandleSeries(candleData);
      }
    }
    return LineSeries(candles, style: const LineStyle(hasArea: true))
        as DataSeries<Tick>;
  }

  void setLoading(bool value) {
    isLoading.value = value;
  }

  void setError(bool value) {
    hasError.value = value;
  }

  void updatePeriod(ProtoOATrendbarPeriod newPeriod) {
    period.value = newPeriod;
  }

  void updateRetryCount(int retry) {
    retryCount = retry;
  }
}

class CacheKey {
  const CacheKey(this.symbolId, this.period);
  final int symbolId;
  final ProtoOATrendbarPeriod period;

  String get localKey => '${symbolId}_${period.index}';

  static CacheKey fromLocalKey(String key) {
    final parts = key.split('_');
    final symbolId = int.parse(parts[0]);
    final periodIndex = int.parse(parts[1]);
    return CacheKey(
      symbolId,
      ProtoOATrendbarPeriod.values[periodIndex],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CacheKey &&
          runtimeType == other.runtimeType &&
          symbolId == other.symbolId &&
          period == other.period;

  // قيمة الهاش
  @override
  int get hashCode => symbolId.hashCode ^ period.hashCode;

  // تمثيل نصي
  @override
  String toString() => 'CacheKey(symbolId: $symbolId, period: $period)';

  // ✅ تحويل إلى JSON
  Map<String, dynamic> toJson() => {
        'symbolId': symbolId,
        'period': period.toString(), // تأكد أن period عنده toString مناسب
      };

  // ✅ إنشاء نسخة مع تغيير الخصائص
  CacheKey copyWith({
    int? symbolId,
    ProtoOATrendbarPeriod? period,
  }) {
    return CacheKey(
      symbolId ?? this.symbolId,
      period ?? this.period,
    );
  }

  bool _areTickListsEqual(List<Tick> a, List<Tick> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
