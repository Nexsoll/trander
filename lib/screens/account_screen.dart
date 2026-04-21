import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/position_data.dart';
import 'package:ctrader_example_app/models/show_close.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/popups/popup.dart';
import 'package:ctrader_example_app/popups/popup_manager.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/screens/home/controller/controller.dart';
import 'package:ctrader_example_app/services/socket_postions.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/account/acount_detalis.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'package:ctrader_example_app/widgets/account/item_postions.dart';
import 'package:ctrader_example_app/widgets/side_menu.dart';
import 'package:ctrader_example_app/widgets/wrapped/wrapped_appbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import '../models/order_data.dart';
import 'buy_sell_screen.dart';
import 'edit_order_position.dart';
import 'home/controller/quotes_controller.dart';

class AccountScreen extends StatefulWidget {
  final bool showDeals;
  const AccountScreen({super.key, this.showDeals = false});

  static const String ROUTE_NAME = '/account';

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final List<TraderData> _traders;
  final Set<int> _expandedPositions = <int>{};
  final Set<int> _expandedOrders = <int>{};

  @override
  void initState() {
    super.initState();
    _traders = GetIt.I<UserState>().traders.toList();
  }

  // Remove this controller as we'll use a single one
  // ScrollController controller = ScrollController();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    final UserState userState = context.watch<UserState>();
    final int selectedTraderIndex = _traders
        .indexWhere((TraderData t) => t.id == userState.selectedTraderId);
    final TraderData trader = _traders[selectedTraderIndex];
    final List<PositionData> positions =
        trader.positionsManager.activities.toList().reversed.toList();
    final Color? pnlColor =
        trader.pnl > 0 ? THEME.blue : (trader.pnl < 0 ? THEME.red : null);
    final List<OrderData> orders = trader.ordersManager.activities.toList();
    orders.sort((OrderData a, OrderData b) => b.id.compareTo(a.id));
    return WillPopScope(
      onWillPop: () => Future<bool>.value(false),
      child: Scaffold(
        appBar: WrappedAppBar(
          isCenter: false,
          subTitle: positions.isNotEmpty
              ? Text(trader.formattedMoney(cents: trader.pnl),
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(color: pnlColor, fontSize: 13))
              : null,
          title: "Trade",
          children: [
            InkWell(
              onTap: () {
                if (positions.isNotEmpty) {
                  Get.find<QuotesController>()
                      .onChangeSymbollMenu(positions.first.symbol!);
                  Get.find<QuotesController>()
                      .selectSymbol(positions.first.symbolId);
                  Navigator.pushNamed(
                    context,
                    BuySellScreen.ROUTE_NAME,
                  );
                }
              },
              child: const Icon(
                Icons.file_present_outlined,
                size: 25,
              ),
            ),
            const SizedBox(
              width: 10,
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value != null) {
                  trader.sortPositions(value);
                }
              },
              itemBuilder: (BuildContext context) {
                return {'Order', 'Time', 'Symbol', 'Profit'}
                    .map((String choice) {
                  return PopupMenuItem<String>(
                    value: choice,
                    child: Text(choice),
                  );
                }).toList();
              },
              icon: Icon(
                Icons.swap_vert_rounded,
                size: 30,
              ),
            ),
            SizedBox(
              width: 10,
            )
          ],
        ),
        drawer: const SideMenu(),
        body: _wrapWithApiSupportLine(
          l10n,
          ListView(
            // Changed from SingleChildScrollView
            physics: const AlwaysScrollableScrollPhysics(),
            children: <Widget>[
              Column(
                children: <Widget>[
                  AcountDetalis(
                    l10n: l10n,
                    trader: trader,
                    showAll: positions.isNotEmpty,
                  ),
                  _divider(),
                ],
              ),
              if (positions.isNotEmpty)
                Container(
                  color: THEME.theme.hoverColor,
                  padding: EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                  child: Row(
                    children: [
                      Text(
                        l10n.positions,
                        style: THEME.texts.bodyBold.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                      Spacer(),
                      InkWell(
                        onTap: () {
                          _showBottomSheet(positions, null, l10n, isMore: true);
                        },
                        child: Icon(
                          Icons.more_horiz,
                          color: Colors.grey,
                        ),
                      )
                    ],
                  ),
                ),
              _divider(),
              // Replace ListView.builder with Column containing all items
              ...positions.map((position) {
                final SymbolData? symbol =
                    trader.tree.symbol(position.symbolId);
                return item_postions(
                  l10n: l10n,
                  position: position,
                  symbol: symbol,
                  onLongPress: () {
                    _showBottomSheet(positions, position, l10n);
                  },
                  expandedPositions: _expandedPositions,
                  togglePositionExpand: _togglePositionExpand,
                );
              }).toList(),
              if (orders.isNotEmpty)
                Container(
                  color: THEME.theme.hoverColor,
                  padding: EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                  child: Row(
                    children: [
                      Text(
                        "Order",
                        style: THEME.texts.bodyBold.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                      Spacer(),
                      InkWell(
                        onTap: () {
                          _showBottomSheetOrders(orders, null, l10n,
                              isMore: true);
                        },
                        child: Icon(
                          Icons.more_horiz,
                          color: Colors.grey,
                        ),
                      )
                    ],
                  ),
                ),
              if (orders.isNotEmpty)
                // Replace ListView.builder with Column containing all items
                ...orders.map((order) {
                  final SymbolData? symbol = trader.tree.symbol(order.symbolId);
                  return ItemOrder(
                    expandedOrders: _expandedOrders,
                    l10n: l10n,
                    order: order,
                    onLongPress: () {
                      _showBottomSheetOrders(orders, order, l10n);
                    },
                    symbol: symbol,
                    onToggleOrderExpend: _onToggleOrderExpend,
                  );
                }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() => Divider(color: THEME.dividerLight(), height: 1);

  Widget _wrapWithApiSupportLine(AppLocalizations l10n, Widget child) {
    return Column(
      children: <Widget>[
        Expanded(child: child),
      ],
    );
  }

  void _togglePositionExpand(int positionId) {
    if (!_expandedPositions.remove(positionId))
      _expandedPositions.add(positionId);
    setState(() {});
  }

  void _onToggleOrderExpend(int orderId) {
    if (!_expandedOrders.remove(orderId)) _expandedOrders.add(orderId);
    setState(() {});
  }

  void _closeAllPositions(AppLocalizations l10n, List<PositionData> positions,
      {String message = "Do you want to close all positions?"}) async {
    final UserState userState = GetIt.I<UserState>();

    if (userState.selectedTrader.accessRights.index >=
        ProtoOAAccessRights.noTrading.index) {
      GetIt.I<PopupManager>().showTraderSelection(
          l10n, userState.selectedTrader, userState.traders.length > 1);
      return;
    }

    final PopupResult result = await GetIt.I<PopupManager>()
        .askToCloseAllPosition(AppLocalizations.of(context)!, message);
    if (!result.agree) return;
    // userState.selectedTrader.positionsManager.removeMultieActivity(positions
    //     .map(
    //       (e) => e.id,
    //     )
    //     .toList());
    ShowClose.instance.setIsShow(false);
    // for (var position in positions) {
    //   if (position.symbol?.details?.data.tradingMode ==
    //           ProtoOATradingMode.disabledWithPendingsExecution ||
    //       position.symbol?.details?.data.tradingMode ==
    //           ProtoOATradingMode.disabledWithoutPendingsExecution) {
    //     continue;
    //   }
    //   // bool state = await position.closePosition(context,
    //   //     showMsg: false); // Added showMsg: false
    //   // if (!state) {
    //   //   userState.selectedTrader.positionsManager.addActivity(position);
    //   // }
    // }
    SocketService().sendCloseMultipleTrades(positions);
    if (ShowClose.instance.itemsError.isNotEmpty) {
      GetIt.I<PopupManager>().showPopup(
        title: ShowClose.instance.itemsError.last.title,
        message: ShowClose.instance.itemsError.last.message,
      );
      ShowClose.instance.clearErrors();
    }
    // await Future.delayed(const Duration(seconds: 5));
    userState.closedTradesLoader.hasMoreData = true;
    userState.closedTradesLoader.timestampOfLastDeal =
        DateTime.now().millisecondsSinceEpoch;
    await userState.loadClosedTrades();
  }

  void _onTapEditPosition(PositionData position) {
    if (GetIt.I<UserState>().selectedTrader.accessRights.index >=
        ProtoOAAccessRights.noTrading.index) {
      final UserState userState = GetIt.I<UserState>();
      GetIt.I<PopupManager>().showTraderSelection(AppLocalizations.of(context)!,
          userState.selectedTrader, userState.traders.length > 1);
    } else if (position.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithPendingsExecution ||
        position.symbol?.details?.data.tradingMode ==
            ProtoOATradingMode.disabledWithoutPendingsExecution) {
      GetIt.I<PopupManager>()
          .showSymbolDisabledByTradingMode(AppLocalizations.of(context)!);
    } else {
      Navigator.pushNamed(context, EditOrderPositionScreen.ROUTE_NAME,
          arguments: <String, dynamic>{
            'positionId': position.id,
            'stopLoss': position.stopLoss,
            'takeProfit': position.takeProfit
          });
    }
  }

  Future<void> _onTapCancelOrder(AppLocalizations l10n, List<OrderData> orders,
      {String message = "Do you want to Delet all Orders?"}) async {
    final UserState userState = GetIt.I<UserState>();

    if (GetIt.I<UserState>().selectedTrader.accessRights.index >=
        ProtoOAAccessRights.noTrading.index) {
      final UserState userState = GetIt.I<UserState>();
      GetIt.I<PopupManager>().showTraderSelection(AppLocalizations.of(context)!,
          userState.selectedTrader, userState.traders.length > 1);
      return;
    }
    final PopupResult result = await GetIt.I<PopupManager>()
        .askToCloseAllPosition(AppLocalizations.of(context)!, message);
    if (!result.agree) return;
    // userState.selectedTrader.ordersManager.removeMultieActivity(orders
    //     .map(
    //       (e) => e.id,
    //     )
    //     .toList());
    ShowClose.instance.setIsShow(false);

    // for (var order in orders) {
    //   if (order.symbol?.details?.data.tradingMode ==
    //           ProtoOATradingMode.disabledWithPendingsExecution ||
    //       order.symbol?.details?.data.tradingMode ==
    //           ProtoOATradingMode.disabledWithoutPendingsExecution) {
    //     continue;
    //   }
    //   var state = await order.cancelOrder(context, show: false);
    // if (!state) {
    //   userState.selectedTrader.ordersManager.addActivity(order);
    // }
    // }
    SocketService().sendCloseMultipleTradesOrders(orders);

    if (ShowClose.instance.itemsError.isNotEmpty) {
      GetIt.I<PopupManager>().showPopup(
        title: ShowClose.instance.itemsError.last.title,
        message: ShowClose.instance.itemsError.last.message,
      );
      ShowClose.instance.clearErrors();
    }
    userState.closedTradesLoader.hasMoreData = true;
    userState.closedTradesLoader.timestampOfLastDeal =
        DateTime.now().millisecondsSinceEpoch;
    userState.loadClosedTrades();
  }

  void _showBottomSheet(List<PositionData> listPositions,
      PositionData? positions, AppLocalizations l10n,
      {bool isMore = false}) {
    var lossPostion = listPositions
        .where(
          (element) => element.netPnl < 0,
        )
        .toList();
    var profitPostion = listPositions
        .where(
          (element) => element.netPnl > 0,
        )
        .toList();
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (positions != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(positions.symbol?.name ?? "",
                        style: TextStyle(fontSize: 16.0)),
                    const SizedBox(
                      width: 5,
                    ),
                    Text(
                        '${positions.isBuy ? l10n.buy : l10n.sell} ${positions.formattedVolume}',
                        style: THEME.texts.bodySmall.copyWith(
                            color: !positions.isBuy ? THEME.red : THEME.blue)),
                  ],
                )
              else
                Text("Bulk Operations",
                    style:
                        TextStyle(fontSize: 16.0, fontWeight: FontWeight.bold)),
              const SizedBox(
                height: 5,
              ),
              if (positions != null)
                ListTile(
                  leading: Icon(Icons.edit),
                  title: Text('Edit Position'),
                  onTap: () {
                    Navigator.pop(context);
                    _onTapEditPosition(positions);
                  },
                ),
              if (positions != null)
                ListTile(
                  leading: Icon(Icons.close),
                  title: Text('Close Position'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(
                        context, EditOrderPositionScreen.ROUTE_NAME,
                        arguments: <String, dynamic>{
                          'positionId': positions.id,
                          'isClose': 1,
                        });
                  },
                ),
              if (!isMore)
                ListTile(
                  leading: const Icon(Icons.candlestick_chart),
                  title: const Text('New Order'),
                  onTap: () {
                    Navigator.pop(context);
                    Get.find<QuotesController>()
                        .onChangeSymbollMenu(positions!.symbol!);
                    Get.find<QuotesController>()
                        .selectSymbol(positions.symbolId);
                    Navigator.pushNamed(
                      context,
                      BuySellScreen.ROUTE_NAME,
                    );
                  },
                ),
              if (!isMore)
                ListTile(
                  leading: const Icon(Icons.show_chart_sharp),
                  title: const Text('chart'),
                  onTap: () {
                    print(positions!.symbol!.id);
                    Navigator.pop(context);
                    Get.find<DerivController>().changeSymbol(positions.symbol!);
                    Get.find<NavController>().changeIndex(1);
                    setState(() {});
                  },
                ),
              if (isMore)
                ListTile(
                  leading: Icon(Icons.info),
                  title: Text('Close All Positions'),
                  onTap: () {
                    Navigator.pop(context);
                    _closeAllPositions(
                      l10n,
                      listPositions,
                    );
                  },
                ),
              if (isMore && profitPostion.isNotEmpty)
                ListTile(
                  leading: Icon(
                    Icons.stacked_line_chart_outlined,
                    color: THEME.blue,
                  ),
                  title: Text(
                    'Closing profitable Positions',
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _closeAllPositions(l10n, profitPostion,
                        message: "Do you want to close profitable positions?");
                  },
                ),
              if (isMore && lossPostion.isNotEmpty)
                ListTile(
                  leading: Icon(
                    Icons.line_axis_outlined,
                    color: THEME.red,
                  ),
                  title: Text('Close losing Positions'),
                  onTap: () {
                    Navigator.pop(context);
                    _closeAllPositions(l10n, lossPostion,
                        message: "Do you want to close losing positions?");
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _showBottomSheetOrders(
      List<OrderData> listOrders, OrderData? order, AppLocalizations l10n,
      {bool isMore = false}) {
    var stopOrders = listOrders
        .where(
          (element) => !element.isLimit,
        )
        .toList();
    var limitOrders = listOrders
        .where(
          (element) => element.isLimit,
        )
        .toList();
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (order != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(order.symbol?.name ?? "",
                        style: TextStyle(fontSize: 16.0)),
                    const SizedBox(
                      width: 5,
                    ),
                    Text(
                        '${order.isBuy ? l10n.buy : l10n.sell} ${order.formattedVolume}',
                        style: THEME.texts.bodySmall.copyWith(
                            color: !order.isBuy ? THEME.red : THEME.blue)),
                  ],
                )
              else
                const Text("Bulk Operations",
                    style:
                        TextStyle(fontSize: 16.0, fontWeight: FontWeight.bold)),
              const SizedBox(
                height: 5,
              ),
              if (order != null)
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: const Text('Edit Order'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(
                        context, EditOrderPositionScreen.ROUTE_NAME,
                        arguments: <String, dynamic>{
                          'orderId': order.id,
                          'stopLoss': order.stopLoss,
                          'takeProfit': order.takeProfit,
                        });
                  },
                ),
              if (order != null)
                ListTile(
                  leading: Icon(Icons.close),
                  title: Text('Delete Order'),
                  onTap: () {
                    Navigator.pop(context);
                    _onTapCancelOrder(l10n, [order],
                        message: "Do you want to delete this order?");
                  },
                ),
              if (!isMore)
                ListTile(
                  leading: const Icon(Icons.candlestick_chart),
                  title: const Text('New Order'),
                  onTap: () {
                    Navigator.pop(context);
                    Get.find<QuotesController>()
                        .onChangeSymbollMenu(order!.symbol!);
                    Get.find<QuotesController>().selectSymbol(order.symbolId);
                    Navigator.pushNamed(
                      context,
                      BuySellScreen.ROUTE_NAME,
                    );
                  },
                ),
              if (!isMore)
                ListTile(
                  leading: const Icon(Icons.show_chart_sharp),
                  title: const Text('chart'),
                  onTap: () {
                    print(order!.symbol!.id);
                    Navigator.pop(context);
                    Get.find<DerivController>().changeSymbol(order.symbol!);
                    Get.find<NavController>().changeIndex(1);
                    setState(() {});
                  },
                ),
              if (isMore)
                ListTile(
                  leading: Icon(Icons.info),
                  title: Text('Delete All Orders'),
                  onTap: () {
                    Navigator.pop(context);
                    _onTapCancelOrder(l10n, listOrders);
                  },
                ),
              if (isMore && limitOrders.isNotEmpty)
                ListTile(
                  leading: Icon(
                    Icons.delete_forever,
                    color: THEME.blue,
                  ),
                  title: Text(
                    'Delete Limit Orders',
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _onTapCancelOrder(l10n, limitOrders,
                        message: "Do you want to Delete Limit Orders?");
                  },
                ),
              if (isMore && stopOrders.isNotEmpty)
                ListTile(
                  leading: Icon(
                    Icons.delete_forever,
                    color: THEME.red,
                  ),
                  title: Text('Delete Stop Orders'),
                  onTap: () {
                    Navigator.pop(context);
                    _onTapCancelOrder(l10n, limitOrders,
                        message: "Do you want to Delete Stop Orders?");
                    ;
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
