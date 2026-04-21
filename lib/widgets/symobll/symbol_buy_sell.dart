import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/position_data.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/popups/popup_manager.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/screens/edit_order_position.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import 'value_sell_buy_symol.dart';

const double _lastColumnWidth = 50.0;

class SymbolBuySell extends StatefulWidget {
  const SymbolBuySell({
    super.key,
    this.symbol,
    required this.onAction,
    this.highlightBuy,
    this.highlightSell,
    this.isSelected,
    this.showPositions,
    this.onSelect,
  });

  final SymbolData? symbol;
  final bool? highlightBuy;
  final bool? highlightSell;
  final bool? isSelected;
  final bool? showPositions;
  final void Function(int? symbolId, bool isBuy) onAction;
  final VoidCallback? onSelect;

  @override
  State<SymbolBuySell> createState() => _SymbolBuySellState();
}

class _SymbolBuySellState extends State<SymbolBuySell> {
  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final Color dcColor =
        (widget.symbol?.dailyChangePips ?? 0) < 0 ? THEME.red : THEME.blue;

    final ProtoOASymbol? details = widget.symbol?.details?.data;

    return GestureDetector(
      onTap: widget.onSelect,
      child: Stack(
        children: <Widget>[
          Container(
            child: InkWell(
              onTap: () => widget.onAction(widget.symbol?.id, true),
              child: Column(children: <Widget>[
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(children: <Widget>[
                    Expanded(
                      child: Column(children: <Widget>[
                        IntrinsicHeight(
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Row(
                                        children: [
                                          Text(
                                            '${(widget.symbol?.dailyChangePips ?? 0) / 1000}',
                                            style: THEME.texts.bodyRegular
                                                .copyWith(fontSize: 12),
                                          ),
                                          const SizedBox(
                                            width: 10,
                                            child: Text(','),
                                          ),
                                          Text(
                                              widget.symbol
                                                      ?.formattedDailyChangePercents ??
                                                  ' n/a',
                                              style: THEME.texts.headingBold
                                                  .copyWith(
                                                color: dcColor,
                                                fontSize: 12,
                                              )),
                                        ],
                                      ),
                                      Text(widget.symbol?.name ?? 'n/a',
                                          style: THEME.texts.headingBold,
                                          overflow: TextOverflow.ellipsis),
                                      Text(
                                          ((widget.symbol?.spread ?? 0) / 1000)
                                              .toString(),
                                          style:
                                              THEME.texts.bodyRegularSecondary),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: <Widget>[
                                      Row(
                                        children: [
                                          ValueSellBuySymol(
                                              rate: widget
                                                  .symbol?.formattedSellRate,
                                              color: dcColor),
                                          const SizedBox(width: 7),
                                          ValueSellBuySymol(
                                              rate: widget
                                                  .symbol?.formattedBuyRate,
                                              color: dcColor),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            "L: ${details?.swapLong ?? ''}",
                                            style: THEME.texts.bodyRegular
                                                .copyWith(fontSize: 11),
                                          ),
                                          const SizedBox(
                                            width: 12,
                                          ),
                                          Text(
                                            "H: ${details?.swapShort ?? ''}",
                                            style: THEME.texts.bodyRegular
                                                .copyWith(fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ]),
                              ]),
                        ),
                      ]),
                    ),
                    const SizedBox(width: 16),
                  ]),
                ),
              ]),
            ),
          ),
          if (widget.symbol?.isMarketClosed() == true)
            _blockWithTraidingHoursOverlay(l10n),
        ],
      ),
    );
  }

  Widget _blockWithTraidingHoursOverlay(AppLocalizations l10n) {
    return Positioned.fill(
      child: Container(
        color: THEME.chartBlockBackground(),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // SvgPicture.asset(
              //   'assets/svg/sleep_watch.svg',
              //   width: 40,
              //   height: 40,
              //   colorFilter: THEME.onBackground().asFilter,
              // ),
              // const SizedBox(height: 4),
              // Text(l10n.tradingForSymbolClosed,
              //     style: THEME.texts.headingLargeBold),
            ]),
      ),
    );
  }

  void _onTapEditPosition(int positionId) {
    if (GetIt.I<UserState>().selectedTrader.accessRights.index >
        ProtoOAAccessRights.closeOnly.index) {
      final UserState userState = GetIt.I<UserState>();
      GetIt.I<PopupManager>().showTraderSelection(AppLocalizations.of(context)!,
          userState.selectedTrader, userState.traders.length > 1);
    } else if (widget.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithPendingsExecution ||
        widget.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithoutPendingsExecution) {
      GetIt.I<PopupManager>()
          .showSymbolDisabledByTradingMode(AppLocalizations.of(context)!);
    } else {
      if (widget.onSelect != null) widget.onSelect!();
      Navigator.pushNamed(context, EditOrderPositionScreen.ROUTE_NAME,
          arguments: <String, dynamic>{'positionId': positionId});
    }
  }

  Future<void> _closePosition(
      AppLocalizations l10n, PositionData position) async {
    if (GetIt.I<UserState>().selectedTrader.accessRights.index >
        ProtoOAAccessRights.closeOnly.index) {
      final UserState userState = GetIt.I<UserState>();
      GetIt.I<PopupManager>().showTraderSelection(AppLocalizations.of(context)!,
          userState.selectedTrader, userState.traders.length > 1);
    } else if (widget.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithPendingsExecution ||
        widget.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithoutPendingsExecution) {
      GetIt.I<PopupManager>()
          .showSymbolDisabledByTradingMode(AppLocalizations.of(context)!);
    } else {
      if (widget.onSelect != null) widget.onSelect!();

      GetIt.I<AppState>().setUIBlocked(true);
      await position.closePosition(context);
      GetIt.I<AppState>().setUIBlocked(false);
    }
  }

  void _onTapEditOrder(int orderId) {
    if (GetIt.I<UserState>().selectedTrader.accessRights.index >
        ProtoOAAccessRights.closeOnly.index) {
      final UserState userState = GetIt.I<UserState>();
      GetIt.I<PopupManager>().showTraderSelection(AppLocalizations.of(context)!,
          userState.selectedTrader, userState.traders.length > 1);
    } else if (widget.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithPendingsExecution ||
        widget.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithoutPendingsExecution) {
      GetIt.I<PopupManager>()
          .showSymbolDisabledByTradingMode(AppLocalizations.of(context)!);
    } else {
      if (widget.onSelect != null) widget.onSelect!();
      Navigator.pushNamed(context, EditOrderPositionScreen.ROUTE_NAME,
          arguments: <String, dynamic>{'orderId': orderId});
    }
  }

  Future<void> _cancelOrder(AppLocalizations l10n, int orderId) async {
    if (GetIt.I<UserState>().selectedTrader.accessRights.index >
        ProtoOAAccessRights.closeOnly.index) {
      final UserState userState = GetIt.I<UserState>();
      GetIt.I<PopupManager>().showTraderSelection(AppLocalizations.of(context)!,
          userState.selectedTrader, userState.traders.length > 1);
    } else if (widget.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithPendingsExecution ||
        widget.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithoutPendingsExecution) {
      GetIt.I<PopupManager>()
          .showSymbolDisabledByTradingMode(AppLocalizations.of(context)!);
    } else {
      if (widget.onSelect != null) widget.onSelect!();

      GetIt.I<AppState>().setUIBlocked(true);
      await GetIt.I<UserState>()
          .selectedTrader
          .ordersManager
          .activityBy(id: orderId)
          ?.cancelOrder(context);
      GetIt.I<AppState>().setUIBlocked(false);
    }
  }
}
