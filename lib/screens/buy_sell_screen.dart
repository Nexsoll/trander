// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:async';
import 'dart:math';

import 'package:ctrader_example_app/extensions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/asset_data.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/remote/remote_api.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/chart_symobll/controller/chart_controller.dart';
import 'package:ctrader_example_app/widgets/pup_menu.dart';
import 'package:ctrader_example_app/widgets/side_menu.dart';
import 'package:ctrader_example_app/widgets/symobll/amount_field_text.dart';
import 'package:ctrader_example_app/widgets/symobll/value_sell_buy_symol.dart';
import 'package:ctrader_example_app/widgets/wrapped/wrapped_appbar.dart';
import '../models/trading_actions.dart';
import '../widgets/chart_symobll/chart_symobll_data.dart';
import '../widgets/symobll/text_field_with_buttons.dart';
import '../widgets/textfield/buy_sell_increment_field.dart';
import '../widgets/wrapped/wrapped_switch.dart';
import 'home/controller/quotes_controller.dart';

class BuySellScreen extends StatefulWidget {
  final int? stopLoss;
  final int? takeProfit;
  final bool isBuy;
  final int? whenRetaIs;
  final int? stopTrading;
  final int? amuont;
  final OrderType orderType;
  const BuySellScreen(
      {super.key,
      this.stopLoss,
      this.takeProfit,
      this.isBuy = false,
      this.whenRetaIs,
      this.stopTrading,
      this.amuont,
      this.orderType = OrderType.instantExecution});

  static const String ROUTE_NAME = '/activity/open';

  @override
  State<BuySellScreen> createState() => _BuySellScreenState();
}

class _BuySellScreenState extends State<BuySellScreen> {
  late final Timer _expMarginReqTimer;
  final Map<String, dynamic> _cachedData = <String, dynamic>{};
  late int symbolId;
  OrderType? selectedOrderType;
  bool _isBuy = false;
  double _marginBuy = -1;
  double _marginSell = -1;
  int _tradingAmount = 0;
  int _whenRateIs = -1;
  bool _dateTimePicker = false;
  DateTime? _gtdDateTime;
  int _takeProfit = -1;
  int _stopLoss = -1;
  int _trailingStop = -1;
  double _expMarginConvertRate = 1;
  late TradingActions _tradingActions;

  @override
  void initState() {
    symbolId = Get.find<QuotesController>().selectedSymbolId.value;
    super.initState();
    _initTimer();
    init();
  }

  void init() {
    // Use the widget parameter for isBuy instead of hardcoding to true
    _isBuy = widget.isBuy;
    final UserState userState = GetIt.I<UserState>();
    final SymbolData? symbol = userState.selectedTrader.tree.symbol(symbolId);
    if (symbol == null) return;

    symbol.getDetailsData().then((_) {
      // _tradingAmount = symbol.details?.data.minVolume ?? _tradingAmount;
      userState
          .resotreSymbolVolume(
              traderId: userState.selectedTraderId, symbolId: symbol.id)
          .then((int? value) =>
              setState(() => _tradingAmount = value ?? _tradingAmount));

      if (userState.selectedTrader.isLimitedRisk) _onToggleSL(true);
      _updateExpactedMargin();
      _tradingActions = TradingActions(
          context: context,
          symbol: symbol,
          trader: userState.selectedTrader,
          symbolDetails: symbol.details);
    });

    // Initialize stop loss if provided
    if (widget.stopLoss != null && widget.stopLoss! > -1) {
      _onToggleSL(true);
      _onChangeSL(SymbolData.humanicRateFromSystem(widget.stopLoss!));
    } else {
      _onToggleSL(false);
    }

    // Initialize take profit if provided
    if (widget.takeProfit != null && widget.takeProfit! > -1) {
      _onToggleTP(true);
      _onChangeTP(SymbolData.humanicRateFromSystem(widget.takeProfit!));
    } else {
      _onToggleTP(false);
    }

    // Initialize other parameters if provided
    if (widget.whenRetaIs != null && widget.whenRetaIs! > 0) {
      _whenRateIs = widget.whenRetaIs!;
    }
    print("******************************${widget.amuont}");
    if (widget.amuont != null) {
      _tradingAmount = widget.amuont!;
    }
    selectedOrderType = widget.orderType;
  }

  void _initTimer() {
    _expMarginReqTimer = Timer.periodic(
      const Duration(seconds: 2),
      (Timer timer) =>
          _updateExpactedMargin().then((_) => mounted ? setState(() {}) : null),
    );
  }

  @override
  void dispose() {
    _expMarginReqTimer.cancel();

    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _correctTradingAmount();
    _correctLimitRate();
    _correctGTDDate();
    _correctTSValue();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    SymbolData? symbol =
        context.watch<UserState>().selectedTrader.tree.symbol(symbolId);

    final Color dcColor =
        (symbol?.dailyChangePips ?? 0) < 0 ? THEME.red : THEME.blue;
    final AssetClassData = context
        .watch<UserState>()
        .selectedTrader
        .tree
        .assetClasses
        .elementAt(Get.find<QuotesController>().selectedClassIndex.value);
    bool isOrder =
        _whenRateIs > -1 && selectedOrderType != OrderType.instantExecution;
    return Scaffold(
      appBar: WrappedAppBar(
        showBack: true,
        isCenter: false,
        title: symbol != null ? symbol.name.toUpperCase() : "",
        children: [
          popUpMenuWithBottomSheet(
            context,
            AssetClassData.symbols
                .where(
                  (SymbolData element) => element.enabled,
                )
                .map(
                  (e) => e.name,
                )
                .toList(),
            (p0) {
              var sy = AssetClassData.symbols.singleWhere(
                (SymbolData element) => element.name == p0,
              );
              if (sy.id == symbolId) return;
              _whenRateIs = 0;
              _onToggleSL(false);
              _onToggleTP(false);
              _correctLimitRate();
              Get.find<QuotesController>().onChangeSymbollMenu(sy);
              symbolId = sy.id;
              Get.find<ChatDataController>().changeSymbol(sy);
              Get.find<QuotesController>().selectSymbol(sy.id);
              init();
            },
            isAll: false,
          ),
          const SizedBox(
            width: 10,
          ),
        ],
      ),
      drawer: const SideMenu(),
      body: Column(children: <Widget>[
        if (_whenRateIs > -1) _buildOrderTypeDropdown(),
        ..._amountSection(l10n, symbol),
        _divider(),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ValueSellBuySymol(
                fSize: 14, rate: symbol?.formattedSellRate, color: dcColor),
            const SizedBox(width: 15),
            ValueSellBuySymol(
              rate: symbol?.formattedBuyRate,
              color: dcColor,
              fSize: 16,
            ),
          ],
        ),
        if (_whenRateIs > -1 && selectedOrderType != OrderType.instantExecution)
          _whenRateIsSection(l10n, symbol),
        _divider(),
        const SizedBox(
          height: 10,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: _stopLossSection(l10n, symbol)),
              Expanded(child: _takeProfitSection(l10n, symbol)),
            ],
          ),
        ),
        _divider(),
        Expanded(
            child: symbol != null
                ? ChartSymobllData(
                    symbol: symbol,
                  )
                : Container()),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              if (!isOrder)
                Expanded(
                  child: InkWell(
                    onTap: () {
                      if (_canSell(symbol)) {
                        _tradingActions.onTapActionButton(
                            isBuy: false,
                            isSLEnabled: _isSLEnabled,
                            isTPEnabled: _isTPEnabled,
                            isTSEnabled: _isTSEnabled,
                            stopLoss: _stopLoss,
                            takeProfit: _takeProfit,
                            tradingAmount: _tradingAmount,
                            trailingStop: _trailingStop,
                            whenRateIs: _whenRateIs,
                            gtdDateTime: _gtdDateTime,
                            orderType: selectedOrderType ??
                                OrderType.instantExecution);
                      }
                    },
                    child: Center(
                      child: Text(
                        l10n.sell,
                        style: THEME.theme.textTheme.displayLarge?.copyWith(
                            color: _canSell(symbol) ? Colors.red : Colors.grey,
                            fontSize: 20),
                      ),
                    ),
                  ),
                ),
              if (!isOrder)

                // خط فاصل
                Container(
                  width: 1, // عرض الخط
                  height: 35, // ارتفاع الخط
                  color: Colors.grey, // لون الخط
                ),
              if (!isOrder)
                Expanded(
                  child: InkWell(
                    onTap: () {
                      if (_canBuy(symbol)) {
                        _tradingActions.onTapActionButton(
                            isBuy: true,
                            isSLEnabled: _isSLEnabled,
                            isTPEnabled: _isTPEnabled,
                            isTSEnabled: _isTSEnabled,
                            stopLoss: _stopLoss,
                            takeProfit: _takeProfit,
                            tradingAmount: _tradingAmount,
                            trailingStop: _trailingStop,
                            whenRateIs: _whenRateIs,
                            gtdDateTime: _gtdDateTime,
                            orderType: selectedOrderType ??
                                OrderType.instantExecution);
                      }
                    },
                    child: Center(
                      child: Text(
                        l10n.buy,
                        style: THEME.theme.textTheme.displayLarge?.copyWith(
                            color: _canBuy(symbol) ? THEME.blue : Colors.grey,
                            fontSize: 20),
                      ),
                    ),
                  ),
                ),
              if (isOrder)
                Expanded(
                  child: InkWell(
                    onTap: () {
                      print(
                          "******************${isEnable(symbol)}*************${selectedOrderType?.displayName}");
                      if (selectedOrderType != null && isEnable(symbol)) {
                        _tradingActions.onTapActionButton(
                            isBuy: _isBuy,
                            isSLEnabled: _isSLEnabled,
                            isTPEnabled: _isTPEnabled,
                            isTSEnabled: _isTSEnabled,
                            stopLoss: _stopLoss,
                            takeProfit: _takeProfit,
                            tradingAmount: _tradingAmount,
                            trailingStop: _trailingStop,
                            whenRateIs: _whenRateIs,
                            gtdDateTime: _gtdDateTime,
                            orderType: selectedOrderType!);
                      }
                    },
                    child: Center(
                      child: Text(
                        "Place Order",
                        style: THEME.theme.textTheme.displayLarge?.copyWith(
                            color:
                                (isEnable(symbol) && selectedOrderType != null)
                                    ? THEME.blue
                                    : Colors.grey,
                            fontSize: 20),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _divider() => Container(color: THEME.dividerLight(), height: 1);
  Widget _buildOrderTypeDropdown() {
    return DropdownButtonFormField<OrderType>(
      value: selectedOrderType,
      hint: const Text('Select Type'),
      decoration: const InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      icon: const Icon(Icons.arrow_drop_down, size: 24),
      style: const TextStyle(fontSize: 16),
      onChanged: (OrderType? newValue) {
        if (newValue != null) {
          setState(() {
            _whenRateIs = 0;
            selectedOrderType = newValue;
            if (newValue == OrderType.buyLimit) {
              _isBuy = true;
            }
            if (newValue == OrderType.sellLimit) {
              _isBuy = false;
            }
            if (newValue == OrderType.sellStop) {
              _isBuy = false;
            }
            if (newValue == OrderType.buyStop) {
              _isBuy = true;
            }
          });
          _onToggleSL(false);
          _onToggleTP(false);
          _correctLimitRate();
        }
      },
      items: OrderType.values.map((OrderType type) {
        return DropdownMenuItem<OrderType>(
          value: type,
          child: Text(type.displayName, style: const TextStyle(fontSize: 16)),
        );
      }).toList(),
    );
  }

  List<Widget> _amountSection(AppLocalizations l10n, SymbolData? symbol) {
    final SymbolDetailsData? details = symbol?.details;
    final int margin = _margin(_tradingAmount);
    String expectedMargin = 'n/a';
    int decimals = 0;

    if (details != null) {
      decimals = details.data.minVolume < 10 || details.data.stepVolume < 10
          ? 2
          : (details.data.minVolume < 100 || details.data.stepVolume < 100
              ? 1
              : 0);
    }

    if (margin > 0) {
      expectedMargin =
          symbol?.trader.formattedMoneyWithCurrency(cents: margin) ??
              expectedMargin;
    } else if (symbol?.trader.isLimitedRisk == true) {
      expectedMargin = symbol!.trader.formattedMoneyWithCurrency(
          money: _expMarginConvertRate * _expextedLoss(symbol));
    }
    return <Widget>[
      const SizedBox(height: 20),
      AmountFieldText(
        decimals: decimals,
        value: _tradingAmount / 100,
        minVolume: (details?.data.minVolume ?? 0) / 100,
        maxVolume: (details?.data.maxVolume ?? 0) / 100,
        step: (details?.data.stepVolume ?? 0) / 100,
        minusButtonDisabled: (details?.data.minVolume ?? 0) >= _tradingAmount,
        plusButtonDisabled: _isAmountPlusBtnDisabled(details),
        onChange: _onAmountChanged,
      ),
      const SizedBox(height: 10),
    ];
  }

  Widget _takeProfitSection(AppLocalizations l10n, SymbolData? symbol) {
    if (symbol != null) {
      final int? rate =
          _whenRateIs < 0 ? (_isBuy ? symbol.ask : symbol.bid) : _whenRateIs;
      final int tpRateDist = ((rate ?? _takeProfit) - _takeProfit).abs();
      final double expProfit =
          SymbolData.humanicRateFromSystem(tpRateDist) * _tradingAmount / 100;
      final AssetData? asset = symbol.trader.tree.asset(symbol.quoteAssetId);
    }

    return Column(children: [
      const SizedBox(height: 6),
      TextFieldWithButtons(
        width: MediaQuery.of(context).size.width*0.45,
        decimals: symbol?.details?.data.digits ?? 0,
        value: _takeProfit > 0
            ? SymbolData.humanicRateFromSystem(_takeProfit)
            : null,
        color: Colors.green,
        title: "TP",
        minVolume: 0,
        step: 1 / pow(10, symbol?.details?.data.digits ?? 0),
        minusButtonDisabled: _isTPMinusBtnDisabled(symbol),
        plusButtonDisabled: _isTPPlusBtnDisabled(symbol),
        onChange: _onChangeTP,
      ),
      const SizedBox(height: 6),
      const SizedBox(height: 8),
    ]);
  }

  Widget _stopLossSection(AppLocalizations l10n, SymbolData? symbol) {
    return Column(children: <Widget>[
      const SizedBox(height: 6),
      TextFieldWithButtons(
        width: MediaQuery.of(context).size.width*0.45,
        decimals: symbol?.details?.data.digits ?? 0,
        value:
            _stopLoss > 0 ? SymbolData.humanicRateFromSystem(_stopLoss) : null,
        color: Colors.orange,
        title: "SL",
        minVolume: 10,
        step: 1 / pow(10, symbol?.details?.data.digits ?? 0),
        minusButtonDisabled: _isSLMinusBtnDisabled(symbol),
        plusButtonDisabled: _isSLPlusBtnDisabled(symbol),
        onChange: _onChangeSL,
      ),
      const SizedBox(height: 6),
      const SizedBox(height: 8),
    ]);
  }

  Widget _whenRateIsSection(AppLocalizations l10n, SymbolData? symbol) {
    final int rate = (_isBuy ? symbol?.ask : symbol?.bid) ?? -1;
    final double distance =
        rate > 0 ? (_whenRateIs - rate).abs() / rate * 100 : 0;

    return Stack(
      children: [
        Column(children: <Widget>[
          const SizedBox(height: 6),
          TextFieldWithButtons(
              width: MediaQuery.of(context).size.width,
              decimals: symbol?.details?.data.digits ?? 0,
              value: SymbolData.humanicRateFromSystem(_whenRateIs),
              color: Colors.red,
              // Change title based on buy/sell state
              title: _isBuy ? "LIMIT BUY" : "LIMIT SELL",
              minVolume: 0,
              step: 1 / pow(10, symbol?.details?.data.digits ?? 0),
              minusButtonDisabled: false,
              plusButtonDisabled: false,
              onChange: (double value) => _onChangeLimitRate(symbol, value)),
          const SizedBox(height: 8),
        ]),
        Positioned(
          left: 100,
          top: 15,
          child: Text("Price: ",
              style: THEME.texts.bodyMedium
                  .copyWith(fontSize: 14, fontWeight: FontWeight.bold)),
        )
      ],
    );
  }

  bool get _isTPEnabled => _takeProfit >= 0;
  bool get _isSLEnabled => _stopLoss >= 0 && !_isTSEnabled;
  bool get _isTSEnabled => _trailingStop >= 0;
  DateTime get _defaultGTDValue {
    return DateTime.now()
        .add(const Duration(hours: 1))
        .updateTime(seconds: 0, milliseconds: 0, microseconds: 0);
  }

  bool _canSell(SymbolData? symbol) {
    if (symbol?.ask == null || symbol?.bid == null) return false;
    if (_takeProfit <= 0 && _stopLoss <= 0) return true;

    var ask = symbol!.ask!;
    var bid = symbol.bid!;

    // Simplified conditions
    if (_isTPEnabled && !_isSLEnabled) {
      return _takeProfit < ask;
    }

    if (!_isTPEnabled && _isSLEnabled) {
      return _stopLoss > ask;
    }

    return (_stopLoss > ask) && (_takeProfit < ask);
  }

  bool _canBuy(SymbolData? symbol) {
    if (symbol?.ask == null || symbol?.bid == null) return false;
    if (_takeProfit <= 0 && _stopLoss <= 0) return true;

    var ask = symbol!.ask!;
    var bid = symbol.bid!;

    // Simplified conditions
    if (_isTPEnabled && !_isSLEnabled) {
      return _takeProfit > bid;
    }

    if (!_isTPEnabled && _isSLEnabled) {
      return _stopLoss < bid;
    }

    return (_stopLoss < bid) && (_takeProfit > bid);
  }

  bool isEnable(SymbolData? symbol) {
    if (symbol == null || symbol.ask == null || symbol.bid == null) {
      return false;
    }

    final whenRateIs = _whenRateIs;
    final takeProfit = _takeProfit;
    final stopLoss = _stopLoss;
    final isBuyOrder = _isBuy;
    final isTPEnabled = _isTPEnabled;
    final isSLEnabled = _isSLEnabled;
    final isLimitOrder = selectedOrderType == OrderType.buyLimit ||
        selectedOrderType == OrderType.sellLimit;

    var ask = symbol.ask!;
    var bid = symbol.bid!;
    final isLargeAsk = whenRateIs > ask;
    final isSmallBid = whenRateIs < bid;

    // إذا لم يتم تمكين أي من TP أو SL، فالأمر صالح
    if (!isTPEnabled && !isSLEnabled) {
      return true;
    }
    // أوامر الحد (Limit Orders)
    if (isLimitOrder) {
      if (isBuyOrder) {
        // شراء بحد
        if (isTPEnabled && !isSLEnabled) {
          return whenRateIs < takeProfit;
        }
        if (!isTPEnabled && isSLEnabled) {
          return whenRateIs > stopLoss;
        }
        if (isTPEnabled && isSLEnabled) {
          return whenRateIs < takeProfit && whenRateIs > stopLoss;
        }
      } else {
        // بيع بحد
        if (isTPEnabled && !isSLEnabled) {
          return whenRateIs > takeProfit;
        }
        if (!isTPEnabled && isSLEnabled) {
          return whenRateIs < stopLoss;
        }
        if (isTPEnabled && isSLEnabled) {
          return whenRateIs > takeProfit && whenRateIs < stopLoss;
        }
      }
    } else {
      // أوامر الإيقاف (Stop Orders)
      if (!isBuyOrder) {
        // بيع بإيقاف
        if (isTPEnabled && !isSLEnabled && isSmallBid) {
          return takeProfit < whenRateIs;
        }
        if (!isTPEnabled && isSLEnabled && isSmallBid) {
          return stopLoss > whenRateIs;
        }
        if (isTPEnabled && isSLEnabled && isSmallBid) {
          return takeProfit < whenRateIs && stopLoss > whenRateIs;
        }
      } else {
        // شراء بإيقاف
        if (isTPEnabled && !isSLEnabled && isLargeAsk) {
          return takeProfit > whenRateIs;
        }
        if (!isTPEnabled && isSLEnabled && isLargeAsk) {
          return stopLoss < whenRateIs;
        }
        if (isTPEnabled && isSLEnabled && isLargeAsk) {
          return takeProfit > whenRateIs && stopLoss < whenRateIs;
        }
      }
    }

    return false;
  }

  int _margin(int volume) =>
      ((_isBuy ? _marginBuy : _marginSell) * volume).round();

  double _expextedLoss(SymbolData symbol) {
    if (_trailingStop.isNegative) {
      final int? rate =
          _whenRateIs < 0 ? (_isBuy ? symbol.ask : symbol.bid) : _whenRateIs;
      final int slRateDist = ((rate ?? _stopLoss) - _stopLoss).abs();
      return SymbolData.humanicRateFromSystem(slRateDist) *
          _tradingAmount /
          100;
    } else {
      return SymbolData.humanicRateFromSystem(_trailingStop) *
          _tradingAmount /
          100;
    }
  }

  bool _isAmountPlusBtnDisabled(SymbolDetailsData? details) {
    return details == null ||
        details.data.maxVolume <= _tradingAmount ||
        _margin(_tradingAmount + details.data.stepVolume) >
            details.symbol.trader.freeMargin;
  }

  bool _isTPMinusBtnDisabled(SymbolData? symbol) {
    if (symbol == null || symbol.details == null) return true;
    return false;
  }

  bool _isTPPlusBtnDisabled(SymbolData? symbol) {
    if (symbol == null || symbol.details == null) return true;
    return false;
  }

  bool _isSLMinusBtnDisabled(SymbolData? symbol) {
    if (symbol == null || symbol.details == null) return true;
    return false;
  }

  bool _isSLPlusBtnDisabled(SymbolData? symbol) {
    if (symbol == null || symbol.details == null) return true;
    return false;
  }

  Future<void> _updateExpactedMargin() async {
    try {
      final TraderData trader = GetIt.I<UserState>().selectedTrader;
      final SymbolData? symbol = trader.tree.symbol(symbolId);

      if (symbol == null) return;
      if (symbol.details == null) await symbol.getDetailsData();

      if (!trader.isLimitedRisk ||
          trader.limitedRiskMarginCalculationStrategy ==
              ProtoOALimitedRiskMarginCalculationStrategy.accordingToLeverage) {
        final RemoteApi remoteApi = trader.remoteApi;
        final ProtoOAExpectedMarginRes marginResp =
            await remoteApi.sendExpectedMargin(
          symbol.trader.id,
          symbol.id,
          <int>[symbol.details!.data.minVolume],
        );

        final ProtoOAExpectedMargin margin = marginResp.margin.first;
        _marginBuy = margin.buyMargin / margin.volume;
        _marginSell = margin.sellMargin / margin.volume;
      } else {
        _expMarginConvertRate = await symbol.quoteAsset
                ?.getConversionRateToAsset(trader.currencyId) ??
            1;

        if (trader.limitedRiskMarginCalculationStrategy ==
            ProtoOALimitedRiskMarginCalculationStrategy.accordingToGsl) {
          _marginBuy = _marginSell = -1;
        } else {
          final ProtoOAExpectedMarginRes marginResp =
              await trader.remoteApi.sendExpectedMargin(
            symbol.trader.id,
            symbol.id,
            <int>[symbol.details!.data.minVolume],
          );

          final ProtoOAExpectedMargin margin = marginResp.margin.first;
          _marginBuy = margin.buyMargin / margin.volume;
          _marginSell = margin.sellMargin / margin.volume;

          final double expectedLoss = _expextedLoss(symbol);
          final double serverCalcs =
              trader.currencyAsset!.humanicValue(_margin(_tradingAmount));
          final double localCalcs = _expMarginConvertRate * expectedLoss;

          if (serverCalcs < localCalcs) _marginBuy = _marginSell = -1;
        }
      }
    } catch (e) {}
  }

  void _onAmountChanged(double value) {
    int amount = SymbolData.systemVolume(value);

    final SymbolData? symbol =
        GetIt.I<UserState>().selectedTrader.tree.symbol(symbolId);
    if (symbol != null && symbol.details != null) {
      final int stepVolume = symbol.details!.data.stepVolume;
      amount = amount ~/ stepVolume * stepVolume;
    }

    _tradingAmount = amount;
    _correctTradingAmount();

    setState(() {});
  }

  void _onToggleTP(bool enable) {
    if (enable) {
      final int? cached = _cachedData['takeProfit'] as int?;
      if (cached != null) {
        _takeProfit = cached;
        // _correctTPRate();
      } else {
        final SymbolData? symbol =
            GetIt.I<UserState>().selectedTrader.tree.symbol(symbolId);
        final ProtoOASymbol? details = symbol?.details?.data;

        if (symbol == null || details == null) return;

        final int direction = _isBuy ? 1 : -1;
        final int rate = _whenRateIs < 0
            ? (_isBuy ? symbol.ask : symbol.bid) ?? 0
            : _whenRateIs;
        _takeProfit =
            (rate + direction * symbol.takeProfitDisatance * 2).toInt();

        // Apply precision correction for the take profit value
        if (symbol.details != null) {
          _takeProfit =
              symbol.details!.cutOffExtraDigitsFromRate(_takeProfit, true);
        }
      }
    } else {
      _onChangeTP(-1);
      _takeProfit = -1;
    }

    setState(() {});
  }

  Future<void> _onChangeTP(double tp) async {
    if (_isTPEnabled) {
      // Convert the human-readable value to system value
      _takeProfit = SymbolData.systemRateFromHumanic(tp);

      // Apply precision correction for the take profit value
      final SymbolData? symbol =
          GetIt.I<UserState>().selectedTrader.tree.symbol(symbolId);
      if (symbol != null && symbol.details != null) {
        // Ensure the take profit value respects the symbol's precision requirements
        _takeProfit =
            symbol.details!.cutOffExtraDigitsFromRate(_takeProfit, true);
      }

      setState(() {});
    } else {
      _onToggleTP(true);
    }
    try {
      final controller = await _getControllerSafe();
      if (!mounted) return; // Check again before using

      controller.setCorrecntTPRate(_takeProfit == -1 ? null : _takeProfit);
    } catch (e) {
      if (mounted) {
        // Show error message only if the interface is still open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update TP: ${e.toString()}')),
        );
      }
    }
  }

  void _onToggleSL(bool enable) {
    if (enable) {
      _trailingStop = -1;

      final int? cached = _cachedData['stopLoss'] as int?;
      if (cached != null) {
        _stopLoss = cached;
        // _correcntSLRate();
      } else {
        final SymbolData? symbol =
            GetIt.I<UserState>().selectedTrader.tree.symbol(symbolId);
        final ProtoOASymbol? details = symbol?.details?.data;

        if (symbol == null || details == null) return;

        final int direction = _isBuy ? -1 : 1;
        final int rate = _whenRateIs < 0
            ? (_isBuy ? symbol.bid : symbol.ask) ?? 0
            : _whenRateIs;
        _stopLoss = (rate + direction * symbol.stopLossDistance * 2).toInt();
        if (_whenRateIs > 0) _stopLoss += direction * symbol.spread;
      }
    } else {
      _onChangeSL(-1);
      _stopLoss = -1;
    }

    setState(() {});
  }

  Future<void> _onChangeSL(double sl) async {
    if (_isSLEnabled) {
      _stopLoss = SymbolData.systemRateFromHumanic(sl);

      // _correcntSLRate();
      setState(() {});
    } else {
      _onToggleSL(true);
    }
    try {
      final controller = await _getControllerSafe();
      if (!mounted) return; // Check again before using

      controller.setCorrecntSLRate(_stopLoss == -1 ? null : _stopLoss);
    } catch (e) {
      if (mounted) {
        // Show error message only if the interface is still open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update SL: ${e.toString()}')),
        );
      }
    }
  }

  void _correctTradingAmount() {
    final UserState userState = GetIt.I<UserState>();
    final ProtoOASymbol? details =
        userState.selectedTrader.tree.symbol(symbolId)?.details?.data;

    if (details == null) return;

    final int freeMargin = userState.selectedTrader.freeMargin;
    _tradingAmount = max(_tradingAmount, details.minVolume);
    if (_margin(_tradingAmount) > freeMargin) {
      if (details.minVolume < _tradingAmount) {
        int step = 0;
        while (
            _margin(_tradingAmount - step * details.stepVolume) > freeMargin) {
          step++;
        }
        _tradingAmount =
            max(_tradingAmount - step * details.stepVolume, details.minVolume);
      }
    }
  }

  void _onToggleWhenRateIs(bool enable) {
    final SymbolData? symbol =
        GetIt.I<UserState>().selectedTrader.tree.symbol(symbolId);
    if (symbol == null) return;
    if (enable &&
        ((_isBuy && symbol.ask != null) || (!_isBuy && symbol.bid != null))) {
      _whenRateIs =
          (_isBuy ? symbol.ask! * 1.001 : symbol.bid! * 0.999).round();
      if (symbol.details != null) {
        final int multiplier = pow(10, 5 - symbol.details!.data.digits).toInt();
        _whenRateIs = (_whenRateIs / multiplier).round() * multiplier;
      }
    } else {
      _whenRateIs = -1;
    }
    setState(() {});
  }

  void _onChangeLimitRate(SymbolData? symbol, double value) {
    if (value < 1) {
      final int? rate = _isBuy ? symbol!.ask : symbol!.bid;
      _whenRateIs = symbol.details!.cutOffExtraDigitsFromRate(rate ?? 0, true);
      _correctLimitRate();
      setState(() {});
      return;
    }
    _whenRateIs = SymbolData.systemRateFromHumanic(value);

    setState(() {});
  }

  Future<ChatDataController> _getControllerSafe() async {
    final completer = Completer<ChatDataController>();
    Timer? timer;

    // Create a timeout to prevent waiting indefinitely
    final timeoutFuture = Future.delayed(const Duration(seconds: 5), () {
      if (!completer.isCompleted) {
        timer?.cancel();
        return completer.completeError(TimeoutException(
            'Controller not initialized within timeout period'));
      }
    });

    // Check for controller availability
    timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (Get.isRegistered<ChatDataController>()) {
        t.cancel();
        if (!completer.isCompleted) {
          completer.complete(Get.find<ChatDataController>());
        }
      }
    });

    return completer.future;
  }

  void _correctLimitRate() {
    if (_whenRateIs > 0) {
      final SymbolData? symbol =
          GetIt.I<UserState>().selectedTrader.tree.symbol(symbolId);
      if (symbol == null || symbol.details == null) return;

      final int? rate = _isBuy ? symbol.ask : symbol.bid;
      _whenRateIs = symbol.details!
          .cutOffExtraDigitsFromRate(_whenRateIs, _whenRateIs < (rate ?? 0));

      if (rate == null) return;

      if (symbol.trader.isLimitedRisk &&
          _whenRateIs <=
              symbol.stopLossDistance + symbol.spread + symbol.pipSize!) {
        _whenRateIs = symbol.stopLossDistance + symbol.spread + symbol.pipSize!;
      } else if (_whenRateIs == rate) {
        _whenRateIs += (_isBuy ? 1 : -1) *
            pow(10, 5 - symbol.details!.data.digits).toInt();
      }
    }
  }

  void _correctGTDDate() {
    if (_dateTimePicker) {
      _gtdDateTime ??= _defaultGTDValue;
      final Duration diff = _gtdDateTime!.difference(DateTime.now());
      if (diff.inMinutes < 2) {
        _gtdDateTime = DateTime.now()
            .add(const Duration(minutes: 3))
            .updateTime(seconds: 0, milliseconds: 0, microseconds: 0);
      }
    }
  }

  void _correctTSValue() {
    if (_trailingStop < 0) return;

    final SymbolData? symbol =
        GetIt.I<UserState>().selectedTrader.tree.symbol(symbolId);
    final ProtoOASymbol? details = symbol?.details?.data;

    if (symbol == null || details == null) return;

    final int distance = symbol.stopLossDistance + symbol.spread;
    _trailingStop =
        max(max(distance, 5 * (symbol.pipSize ?? 10)), _trailingStop);
    if (symbol.bid != null) _trailingStop = min(_trailingStop, symbol.bid!);

    _cachedData['trailingStop'] = _trailingStop;
  }
}
