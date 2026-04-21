import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/models/order_data.dart';
import 'package:ctrader_example_app/models/position_data.dart';
import 'package:ctrader_example_app/models/preferences.dart';
import 'package:ctrader_example_app/models/status_request.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/trading_actions.dart';
import 'package:ctrader_example_app/remote/remote_api.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/models/chart_state.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/widget/circylar_model.dart';
import 'package:deriv_chart/deriv_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/screens/home/controller/quotes_controller.dart';
import 'package:get_it/get_it.dart';
import '../../../models/symbols_tree.dart';
import '../services/chart_data_service.dart';

class DerivController extends GetxController {
  DerivController({required this.context});
  BuildContext context;
  final ChartDataService _chartDataService = ChartDataService();
  final ChartState _chartState = ChartState();
  // إضافة getters للوصول إلى حالة الرسم البياني
  RxList<Tick> get candles => _chartState.candles;
  Rx<ChartStyle> get style => _chartState.style;
  RxBool get isLoading => _chartState.isLoading;
  RxBool get hasError => _chartState.hasError;
  RxBool get darkMode => _chartState.darkMode;
  Rx<ProtoOATrendbarPeriod> get period => _chartState.period;
  late Rx<SymbolData> symbol;
  RxList<StatusRequest> messages = <StatusRequest>[].obs;
  TraderData get trader => GetIt.I<UserState>().selectedTrader;
  RxList<AssetClassData> assetClasseslList = <AssetClassData>[].obs;
  RxBool isEnableSLTP = false.obs; // Reactive menu state
  RxBool isLongPress = false.obs; // Reactive long press state
  RxBool isLot = false.obs; // Reactive lot state
  RxInt tradingAmount = 0.obs; // Reactive trading amount
  RxBool isDeal = false.obs;
  RxBool _isBuy = false.obs;
  RxDouble _marginBuy = (-1.0).obs;
  RxDouble _marginSell = (-1.0).obs;
  RxDouble _expMarginConvertRate = 1.0.obs;
  RxInt _whenRateIs = (-1).obs;
  RxBool _dateTimePicker = false.obs;
  Rx<DateTime?> _gtdDateTime = Rx<DateTime?>(null);
  RxInt takeProfit = (-1).obs;
  RxInt stopLoss = (-1).obs;
  RxInt _trailingStop = (-1).obs;
  final Map<String, dynamic> _cachedData = <String, dynamic>{};
  Timer? _expMarginReqTimer;
  final RxList<Barrier> sampleBarriers = <Barrier>[].obs;
  final splayMarkers = SplayTreeSet<Marker>().obs;
  final Rx<ActiveMarker?> activeMarker = Rx<ActiveMarker?>(null);
  final ChartController chartController = ChartController();
  PositionData? position;
  OrderData? order;

  List<ProtoOATrendbarPeriod> get availableProtoTimeframes => itemsCircularMenu;
  int get retryCount => _chartState.retryCount;
  bool get isTPEnabled => takeProfit.value >= 0;
  bool get isSLEnabled => stopLoss.value >= 0 && !_isTSEnabled;
  bool get _isTSEnabled => _trailingStop.value >= 0;
  DateTime get _defaultGTDValue {
    return DateTime.now()
        .add(const Duration(hours: 1))
        .updateTime(seconds: 0, milliseconds: 0, microseconds: 0);
  }

  List<PositionData> get positionsSymbol => trader.positionsManager.activities
      .toList()
      .reversed
      .toList()
      .where(
        (element) => element.symbol?.id == symbol.value.id,
      )
      .toList();

  List<OrderData> get orderSymbol => trader.ordersManager.activities
      .toList()
      .reversed
      .toList()
      .where(
        (element) => element.symbol?.id == symbol.value.id,
      )
      .toList();
  int get whenRateIs => _whenRateIs.value;
  bool get isBuyOrder => _whenRateIs.value < (symbol.value.bid ?? 0);
  RxBool isLimitOreder = true.obs;
  String get nameOrder => isLimitOreder.value
      ? isBuyOrder
          ? "BUY LIMIT"
          : "SELL LIMIT"
      : isBuyOrder
          ? "SELL STOP"
          : "BUY STOP";
  Color get colorOrder => isLimitOreder.value
      ? isBuyOrder
          ? Colors.blue
          : Colors.red.shade800
      : !isBuyOrder
          ? Colors.blue
          : Colors.red.shade800;

  @override
  void onInit() {
    super.onInit();
    init();
  }

  Future<void> init() async {
    var idSymbol = Preferences.getInt(Preferences.idSymbol);
    assetClasseslList.addAll(trader.tree.assetClasses);
    symbol = trader.tree
        .symbol(idSymbol > 0
            ? idSymbol
            : trader.tree.assetClasses.first.symbols.first.id)!
        .obs;
    tradingAmount.value = symbol.value.details?.data.minVolume ?? 0;
    await _chartState.initStorage();
    var data = _chartState.getCachCandles(symbol.value.id);
    if (data != null && data.isNotEmpty) {
      _chartState.assignAllCandles(data);
    }
    loadCandlestickData();
    Get.find<QuotesController>().onChangeSymbollMenu(symbol.value);
    trader.subscriptionManagerApi.subscribe(trader.id, [symbol.value.id]);
    trader.remoteApi.subscribe<ProtoOASpotEvent>(_handleSpotEvent);
    _initTimer();
    if (trader.isLimitedRisk) onToggleSL(true);
    _updateExpactedMargin();
    _correctTradingAmount();
    correctLimitRate();
    _correctGTDDate();
    _correctTPRate();
    _correcntSLRate();
    _correctTSValue();
  }

  void updateTrader() {
    assetClasseslList.clear();
    _expMarginReqTimer?.cancel();
    init();
  }

  @override
  void onClose() {
    trader.remoteApi.unsubscribe<ProtoOASpotEvent>(_handleSpotEvent);
    _expMarginReqTimer?.cancel();
    super.onClose();
  }

  // تعديل دالة loadCandlestickData
  Future<void> loadCandlestickData() async => _chartDataService
      .loadCandlestickData(_chartState, trader.id, symbol.value);

  // تعديل دالة loadMoredata
  Future<void> loadMoredata({int fromEpoch = 0, int? rCount}) async {
    _chartDataService.loadMoredata(_chartState, symbol.value.id, trader.id,
        fromEpoch: fromEpoch, rCount: rCount);
  }

  // تعديل دالة toggleChartStyle
  void toggleChartStyle() {
    _chartState.toggleStyle();
  }

  Future<void> changeSymbol(SymbolData newSymbol) async {
    openCloseSLTP(value: false);
    onToggleDeal(value: false);
    _chartState.setLoading(true);
    _chartState.clearCandles();
    symbol.value = newSymbol;
    await Future.delayed(Duration(milliseconds: 200));
    var data = _chartState.getCachCandles(newSymbol.id);
    if (data != null && data.isNotEmpty) {
      // var d = Candle(
      //     epoch: data.last.epoch,
      //     open: data.last.open,
      //     high: data.last.high,
      //     low: data.last.low,
      //     close: SymbolData.humanicRateFromSystem(symbol.value.bid ?? 0),
      //     ask: SymbolData.humanicRateFromSystem(symbol.value.ask ?? 0),
      //     bid: SymbolData.humanicRateFromSystem(symbol.value.bid ?? 0));

      _chartState.assignAllCandles([
        ...data,
        // ...[d]
      ]);
    _chartState.setLoading(false);
    }
    tradingAmount.value = symbol.value.details?.data.minVolume ?? 0;
    await loadCandlestickData();
    _updateExpactedMargin();
    Preferences.setInt(Preferences.idSymbol, symbol.value.id);
    _correctTradingAmount();

    // ⚠️ تحقق من الاشتراك في spots أولًا
    if (!trader.subscriptionManagerApi
        .isSymbolSubscribedForSpots(newSymbol.id)) {
      await trader.subscriptionManagerApi.subscribe(trader.id, [newSymbol.id]);
    }

    // ✅ بعد الاشتراك في spots، اشترك في trend bars
    if (!trader.subscriptionManagerApi
        .isSymbolSubscribedForBars(newSymbol.id)) {
      await trader.subscriptionManagerApi
          .subscribeForTrendBars(trader.id, newSymbol.id, period.value);
    }
  }

  Future<void> _handleSpotEvent(ProtoOASpotEvent event) async =>
      _chartDataService.handleSpotEvent(
          event: event,
          symbol: symbol.value,
          currentCandles: candles,
          period: period.value,
          chartState: _chartState);

  Future<void> onChangePeriod(ProtoOATrendbarPeriod per) async {
    openCloseSLTP(value: false);
    onToggleDeal(value: false);
    _chartDataService.onChangePeriod(per, _chartState, trader, symbol.value);
  }

  // Get data series based on chart style
  DataSeries<Tick> getDataSeries(ChartStyle chartStyle) =>
      _chartState.getDataSeries(chartStyle);

  // void addCandle(int symbolId, List<Candle> candlsData) =>
  //     _chartState.addCachCandle(symbolId, candlsData);

  List<Candle> getCandles(int symbolId) => _chartState.getCachCandles(symbolId);

  void openCloseSLTP({bool? value}) {
    isEnableSLTP.value = value ?? !isEnableSLTP.value;
    onToggleSL(false);
    onToggleTP(false);
    isLimitOreder.value = true;

    if (isEnableSLTP.value) {
      isDeal.value = false;
      position = null;
      _onToggleWhenRateIs(true);
      return;
    }
    _onToggleWhenRateIs(false);
  }

  void onToggleDeal({bool? value, PositionData? pos}) {
    isDeal.value = value ?? !isDeal.value;
    isLimitOreder.value = true;
    order = null;
    position = pos;
    openCloseSLTP(value: false);
    if (position?.stopLoss != null && position!.stopLoss! > -1) {
      onToggleSL(true);
      onChangeSL(SymbolData.humanicRateFromSystem(position!.stopLoss!));
    }
    if (position?.takeProfit != null && position!.takeProfit! > -1) {
      onToggleTP(true);
      onChangeTP(SymbolData.humanicRateFromSystem(position!.takeProfit!));
    }
  }

  void onToggleOrder({bool? value, OrderData? orderData}) {
    if (orderData == null) return;
    isDeal.value = value ?? !isDeal.value;
    isLimitOreder.value = true;
    position = null;
    order = orderData;
    openCloseSLTP(value: false);
    if (order?.stopLoss != null && order!.stopLoss! > -1) {
      onToggleSL(true);
      onChangeSL(SymbolData.humanicRateFromSystem(order!.stopLoss!));
    }
    if (order?.takeProfit != null && order!.takeProfit! > -1) {
      onToggleTP(true);
      onChangeTP(SymbolData.humanicRateFromSystem(order!.takeProfit!));
    }
  }

  void toggleIsLot() {
    isLot.value = !isLot.value;
  }

  void _initTimer() {
    _expMarginReqTimer = Timer.periodic(
      const Duration(seconds: 2),
      (Timer timer) => _updateExpactedMargin().then((timer) {}),
    );
  }

  bool canSell() {
    if (!isLimitOreder.value) return false;
    if (symbol.value.ask == null || symbol.value.bid == null) return false;
    if (takeProfit <= 0 && stopLoss <= 0) return true;

    var ask = symbol.value.ask!;
    var bid = symbol.value.bid!;

    if (isTPEnabled && !isSLEnabled) {
      if ((takeProfit > bid || takeProfit < bid) && takeProfit < ask) {
        return true;
      }
      return false;
    }
    if (!isTPEnabled && isSLEnabled) {
      if (stopLoss > ask) {
        return true;
      }
      return false;
    }
    if ((stopLoss > ask) && (takeProfit < ask || takeProfit < bid)) {
      return true;
    }
    return false;
  }

  bool canBuy() {
    if (!isLimitOreder.value) return false;
    if (symbol.value.ask == null || symbol.value.bid == null) return false;
    if (takeProfit <= 0 && stopLoss <= 0) return true;
    var ask = symbol.value.ask!;
    var bid = symbol.value.bid!;

    if (isTPEnabled && !isSLEnabled) {
      if ((takeProfit > ask || takeProfit < ask) && takeProfit > bid) {
        return true;
      }
      return false;
    }
    if (!isTPEnabled && isSLEnabled) {
      if (stopLoss < bid) {
        return true;
      }
      return false;
    }
    if (isTPEnabled && isSLEnabled) {
      if ((stopLoss < bid) &&
          (takeProfit > ask || takeProfit < ask) &&
          takeProfit > bid) {
        return true;
      }
      if ((stopLoss < bid) &&
          (takeProfit > ask || takeProfit < ask) &&
          takeProfit > bid) {
        return true;
      }
    }

    return false;
  }

  void changeLimitStop() {
    isLimitOreder.value = !isLimitOreder.value;
  }

  void onAmountChanged(double value) {
    int amount = SymbolData.systemVolume(value);
    if (symbol.value != null && symbol.value.details != null) {
      final int stepVolume = symbol.value.details!.data.stepVolume;
      amount = amount ~/ stepVolume * stepVolume;
    }
    tradingAmount.value = amount;
    _correctTradingAmount();
  }

  void _correctTradingAmount() {
    final ProtoOASymbol? details = symbol.value.details?.data;
    if (details == null) return;

    final int freeMargin = trader.freeMargin;
    tradingAmount.value = max(tradingAmount.value, details.minVolume);
    if (_margin(tradingAmount.value) > freeMargin) {
      if (details.minVolume < tradingAmount.value) {
        int step = 0;
        while (_margin(tradingAmount.value - step * details.stepVolume) >
            freeMargin) {
          step++;
        }
        tradingAmount.value = max(
            tradingAmount.value - step * details.stepVolume, details.minVolume);
      }
    }
  }

  int _margin(int volume) =>
      ((_isBuy.value ? _marginBuy.value : _marginSell.value) * volume).round();

  Future<void> _updateExpactedMargin() async {
    try {
      if (symbol.value == null) return;
      if (symbol.value.details == null) await symbol.value.getDetailsData();

      if (!trader.isLimitedRisk ||
          trader.limitedRiskMarginCalculationStrategy ==
              ProtoOALimitedRiskMarginCalculationStrategy.accordingToLeverage) {
        final RemoteApi remoteApi = trader.remoteApi;
        final ProtoOAExpectedMarginRes marginResp =
            await remoteApi.sendExpectedMargin(
          symbol.value.trader.id,
          symbol.value.id,
          <int>[symbol.value.details!.data.minVolume],
        );

        final ProtoOAExpectedMargin margin = marginResp.margin.first;
        _marginBuy.value = margin.buyMargin / margin.volume;
        _marginSell.value = margin.sellMargin / margin.volume;
      } else {
        _expMarginConvertRate.value = await symbol.value.quoteAsset
                ?.getConversionRateToAsset(trader.currencyId) ??
            1;

        if (trader.limitedRiskMarginCalculationStrategy ==
            ProtoOALimitedRiskMarginCalculationStrategy.accordingToGsl) {
          _marginBuy.value = _marginSell.value = -1;
        } else {
          final ProtoOAExpectedMarginRes marginResp =
              await trader.remoteApi.sendExpectedMargin(
            symbol.value.trader.id,
            symbol.value.id,
            <int>[symbol.value.details!.data.minVolume],
          );

          final ProtoOAExpectedMargin margin = marginResp.margin.first;
          _marginBuy.value = margin.buyMargin / margin.volume;
          _marginSell.value = margin.sellMargin / margin.volume;

          final double expectedLoss = _expextedLoss(symbol.value);
          final double serverCalcs =
              trader.currencyAsset!.humanicValue(_margin(tradingAmount.value));
          final double localCalcs = _expMarginConvertRate.value * expectedLoss;

          if (serverCalcs < localCalcs)
            _marginBuy.value = _marginSell.value = -1;
        }
      }
    } catch (e) {}
  }

  double _expextedLoss(SymbolData symbol) {
    if (_trailingStop.value.isNegative) {
      final int? rate = _whenRateIs.value < 0
          ? (_isBuy.value ? symbol.ask : symbol.bid)
          : _whenRateIs.value;
      final int slRateDist = ((rate ?? stopLoss.value) - stopLoss.value).abs();
      return SymbolData.humanicRateFromSystem(slRateDist) *
          tradingAmount.value /
          100;
    } else {
      return SymbolData.humanicRateFromSystem(_trailingStop.value) *
          tradingAmount.value /
          100;
    }
  }

  bool isAmountPlusBtnDisabled(SymbolDetailsData? details) {
    return details == null ||
        details.data.maxVolume <= tradingAmount.value ||
        _margin(tradingAmount.value + details.data.stepVolume) >
            details.symbol.trader.freeMargin;
  }

  void onToggleTP(bool enable) {
    if (enable) {
      final int? cached = _cachedData['takeProfit'] as int?;
      if (cached != null) {
        takeProfit.value = cached;
        _correctTPRate();
      } else {
        var symbolValue = symbol.value;
        final ProtoOASymbol? details = symbolValue.details?.data;
        if (symbolValue == null || details == null) return;

        final int direction = _isBuy.value ? 1 : -1;
        final int rate = _whenRateIs.value < 0
            ? (_isBuy.value ? symbolValue.ask : symbolValue.bid) ?? 0
            : _whenRateIs.value;
        takeProfit.value =
            (rate + direction * symbolValue.takeProfitDisatance * 2).toInt();
      }
    } else {
      takeProfit.value = -1;
    }
  }

  void onChangeTP(double tp) {
    if (isTPEnabled) {
      takeProfit.value = SymbolData.systemRateFromHumanic(tp);
      if (symbol.value.details != null) {
        takeProfit.value = symbol.value.details!
            .cutOffExtraDigitsFromRate(takeProfit.value, true);
      }
    } else {
      onToggleTP(true);
    }
  }

  void onToggleSL(bool enable) {
    if (enable) {
      _trailingStop.value = -1;

      final int? cached = _cachedData['stopLoss'] as int?;
      if (cached != null) {
        stopLoss.value = cached;
        _correcntSLRate();
      } else {
        var symbolValue = symbol.value;
        final ProtoOASymbol? details = symbolValue.details?.data;
        if (symbolValue == null || details == null) return;
        final int direction = _isBuy.value ? -1 : 1;
        final int rate = _whenRateIs.value < 0
            ? (_isBuy.value ? symbolValue.bid : symbolValue.ask) ?? 0
            : _whenRateIs.value;
        stopLoss.value =
            (rate + direction * symbolValue.stopLossDistance * 2).toInt();
        if (_whenRateIs.value > 0)
          stopLoss.value += direction * symbolValue.spread;
      }
    } else {
      stopLoss.value = -1;
    }
  }

  void onChangeSL(double sl) {
    if (isSLEnabled) {
      stopLoss.value = SymbolData.systemRateFromHumanic(sl);
      if (symbol.value.details != null) {
        stopLoss.value = symbol.value.details!
            .cutOffExtraDigitsFromRate(stopLoss.value, true);
      }
    } else {
      onToggleSL(true);
    }
  }

  void onChangeLimitRate(double value) {
    if (_whenRateIs.value > -1) {
      _whenRateIs.value = SymbolData.systemRateFromHumanic(value);
      if (symbol.value.details != null) {
        _whenRateIs.value = symbol.value.details!
            .cutOffExtraDigitsFromRate(_whenRateIs.value, true);
      }
    } else {
      _onToggleWhenRateIs(true);
    }
  }

  void correctLimitRate() {
    if (_whenRateIs.value > 0) {
      var symbolValue = symbol.value;
      if (symbolValue == null || symbolValue.details == null) return;
      final int? rate = isBuyOrder ? symbolValue.ask : symbolValue.bid;
      _whenRateIs.value = symbolValue.details!.cutOffExtraDigitsFromRate(
          _whenRateIs.value, _whenRateIs.value < (rate ?? 0));
      if (rate == null) return;
      if (symbolValue.trader.isLimitedRisk &&
          _whenRateIs.value <=
              symbolValue.stopLossDistance +
                  symbolValue.spread +
                  symbolValue.pipSize!) {
        _whenRateIs.value = symbolValue.stopLossDistance +
            symbolValue.spread +
            symbolValue.pipSize!;
      } else if (_whenRateIs.value == rate) {
        _whenRateIs.value += (isBuyOrder ? 1 : -1) *
            pow(10, 5 - symbolValue.details!.data.digits).toInt();
      }
    }
  }

  void _correctGTDDate() {
    if (_dateTimePicker.value) {
      _gtdDateTime.value ??= _defaultGTDValue;
      final Duration diff = _gtdDateTime.value!.difference(DateTime.now());
      if (diff.inMinutes < 2) {
        _gtdDateTime.value = DateTime.now()
            .add(const Duration(minutes: 3))
            .updateTime(seconds: 0, milliseconds: 0, microseconds: 0);
      }
    }
  }

  void _correctTPRate() {
    if (!isTPEnabled) return;
    var symbolValue = symbol.value;
    final ProtoOASymbol? details = symbolValue.details?.data;
    if (symbolValue == null || details == null) return;

    takeProfit.value = max(
        symbolValue.details!
            .cutOffExtraDigitsFromRate(takeProfit.value, !_isBuy.value),
        symbolValue.pipSize!);

    final int direction = _isBuy.value ? 1 : -1;
    final int rate = _whenRateIs.value < 0
        ? (_isBuy.value ? symbolValue.ask : symbolValue.bid) ?? 0
        : _whenRateIs.value;
    final int correctionRate =
        (rate + direction * symbolValue.takeProfitDisatance).toInt();

    if (_isBuy.value && takeProfit.value < correctionRate) {
      takeProfit.value = correctionRate;
    } else if (!_isBuy.value && takeProfit.value > correctionRate) {
      takeProfit.value = correctionRate;
    }
    _cachedData['takeProfit'] = takeProfit.value;
  }

  void _correcntSLRate() {
    if (!isSLEnabled) return;
    var symbolValue = symbol.value;
    final ProtoOASymbol? details = symbolValue.details?.data;
    if (symbolValue == null || details == null) return;
    stopLoss.value = max(
        symbolValue.details!
            .cutOffExtraDigitsFromRate(stopLoss.value, _isBuy.value),
        symbolValue.pipSize!);

    final int direction = _isBuy.value ? -1 : 1;
    final int rate = _whenRateIs.value < 0
        ? (_isBuy.value ? symbolValue.bid : symbolValue.ask) ?? 0
        : _whenRateIs.value;
    final int distance = symbolValue.stopLossDistance +
        (_whenRateIs.value >= 0 ? symbolValue.spread : 0);
    final int correctionRate = (rate + direction * distance).toInt();

    if (_isBuy.value && stopLoss.value > correctionRate) {
      stopLoss.value = correctionRate;
    } else if (!_isBuy.value && stopLoss.value < correctionRate) {
      stopLoss.value = correctionRate;
    }
    _cachedData['stopLoss'] = stopLoss.value;
  }

  void _correctTSValue() {
    if (_trailingStop.value < 0) return;
    var symbolValue = symbol.value;
    final ProtoOASymbol? details = symbolValue.details?.data;

    if (symbolValue == null || details == null) return;

    final int distance = symbolValue.stopLossDistance + symbolValue.spread;
    _trailingStop.value = max(
        max(distance, 5 * (symbolValue.pipSize ?? 10)), _trailingStop.value);
    if (symbolValue.bid != null)
      _trailingStop.value = min(_trailingStop.value, symbolValue.bid!);

    _cachedData['trailingStop'] = _trailingStop.value;
  }

  void _onToggleWhenRateIs(bool enable) {
    if (symbol == null) return;
    var ask = (symbol.value.ask ?? 0);
    var bid = (symbol.value.bid ?? 0);
    if (enable &&
        ((isBuyOrder && ask != null) || (!isBuyOrder && bid != null))) {
      _whenRateIs.value = (isBuyOrder ? ask * 1.001 : bid * 0.999).round();
      if (symbol.value.details != null) {
        final int multiplier =
            pow(10, 5 - symbol.value.details!.data.digits).toInt();
        _whenRateIs.value = (_whenRateIs / multiplier).round() * multiplier;
      }
    } else {
      _whenRateIs.value = -1;
    }
    correctLimitRate();
  }

  Future<void> onTopSellBuyBtn(bool isBuy) async {
    var id = messages.length + 1;
    final StatusRequest processingMsg = StatusRequest(
      amount: tradingAmount.value / 100,
      id: id,
      isBuy: isBuy,
      nameSymbol: symbol.value.name,
      state: 'processing',
      msg: 'Processing trade request...',
    );
    messages.add(processingMsg);
    var _tradingActions = TradingActions(
        context: context,
        symbol: symbol.value,
        isCanBack: false,
        message: processingMsg,
        trader: trader,
        isReturenMsg: true,
        symbolDetails: symbol.value.details);

    await _tradingActions.onTapActionButton(
        isBuy: isBuy,
        isSLEnabled: isSLEnabled,
        isTPEnabled: isTPEnabled,
        isTSEnabled: _isTSEnabled,
        stopLoss: stopLoss.value,
        takeProfit: takeProfit.value,
        tradingAmount: tradingAmount.value,
        trailingStop: _trailingStop.value,
        orderType: getOrder(),
        whenRateIs: _whenRateIs.value,
        gtdDateTime: _gtdDateTime.value);
    openCloseSLTP(value: false);
    onToggleDeal(value: false);

    var index = messages.indexWhere(
      (StatusRequest element) => element.id == id,
    );
    if (index > -1) {
      messages[index] = _tradingActions.message!;

      await Future.delayed(const Duration(seconds: 3));
      var index2 = messages.indexWhere(
        (StatusRequest element) => element.id == id,
      );
      messages.removeAt(index2);
    }
  }

  OrderType getOrder() {
    if (whenRateIs < 0) {
      return OrderType.instantExecution;
    }
    if (isLimitOreder.value)
      return isBuyOrder ? OrderType.buyLimit : OrderType.sellLimit;
    if (!isLimitOreder.value) {
      return isBuyOrder ? OrderType.sellStop : OrderType.buyStop;
    }
    return OrderType.instantExecution;
  }
}
