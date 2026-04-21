import 'dart:async';

import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/screens/buy_sell_screen.dart';
import 'package:ctrader_example_app/screens/home/controller/controller.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'package:ctrader_example_app/widgets/account/history_info_user.dart';
import 'package:ctrader_example_app/widgets/account/item_deals.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'home/controller/quotes_controller.dart';

class ActivityPositions extends StatefulWidget {
  const ActivityPositions({super.key});

  @override
  State<ActivityPositions> createState() => _ActivityPositionsState();
}

class _ActivityPositionsState extends State<ActivityPositions> {
  List<ProtoOADeal> _deals = [];
  Map<int, List<ProtoOADealOffset>> _dealOffsets =
      <int, List<ProtoOADealOffset>>{};
  final Set<int> _expandedDeals = <int>{};
  bool _hasMoreDeals = true;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TraderData trader = context.watch<UserState>().selectedTrader;
    final UserState userState = context.watch<UserState>();
    _deals = userState.deals;
    _dealOffsets = userState.dealOffsets;
    _hasMoreDeals = userState.closedTradesLoader.hasMoreData;
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollNotification) {
        if (scrollNotification is ScrollUpdateNotification &&
            scrollNotification.metrics.pixels ==
                scrollNotification.metrics.maxScrollExtent) {
          if (_hasMoreDeals) {
            context.read<UserState>().loadClosedTrades(older: true);
          }
        }
        return true;
      },
      child: Column(
        children: [
          const HistoryInfoUser(),
          if (userState.closedTradesLoader.isLoading && _deals.isEmpty)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          else if (_deals.isEmpty)
            const Expanded(
              child: Center(
                child: Text("not found data"),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: _deals.length + (_hasMoreDeals ? 1 : 0),
                itemBuilder: (BuildContext context, int index) {
                  if (index == _deals.length) {
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  final ProtoOADeal deal = _deals.elementAt(index);
                  final SymbolData? symbol = trader.tree.symbol(deal.symbolId);

                  return ItemDeals(
                    onLongPress: () {
                      _showBottomSheet(deal, l10n, trader);
                    },
                    deal: deal,
                    dealOffsets: _dealOffsets,
                    expandedDeals: _expandedDeals,
                    l10n: l10n,
                    isPostion: true,
                    symbol: symbol,
                    onToggleDealExpend: _onToggleDealExpend,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _onToggleDealExpend(int dealId) async {
    if (!_expandedDeals.contains(dealId)) {
      _expandedDeals.add(dealId);
      setState(() {});
    } else {
      _expandedDeals.remove(dealId);
      setState(() {});
    }
  }

  void _showBottomSheet(
      ProtoOADeal deal, AppLocalizations l10n, TraderData trader) {
    final SymbolData? symbol = trader.tree.symbol(deal.symbolId);
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ItemDeals(
                deal: deal,
                dealOffsets: _dealOffsets,
                expandedDeals: _expandedDeals,
                l10n: l10n,
                isPostion: true,
                symbol: symbol,
                expanded: true,
              ),
              // SizedBox(
              //   height: 15,
              // ),
              ListTile(
                title: Text('Chart'),
                onTap: () {
                  Navigator.pop(context);
                  Get.find<DerivController>().changeSymbol(symbol!);
                  Get.find<NavController>().changeIndex(1);
                },
              ),
              ListTile(
                title: Text('Trade'),
                onTap: () {
                  Navigator.pop(context);

                  Get.find<QuotesController>().onChangeSymbollMenu(symbol!);
                  Get.find<QuotesController>().selectSymbol(symbol.id);
                  Navigator.pushNamed(
                    context,
                    BuySellScreen.ROUTE_NAME,
                  );
                  // Add your logic to view details
                },
              ),
              // _divider()
            ],
          ),
        );
      },
    );
  }
}
