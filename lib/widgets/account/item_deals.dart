import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ItemDeals extends StatelessWidget {
  const ItemDeals(
      {super.key,
      required this.l10n,
      required this.deal,
      this.isPostion = false,
      this.symbol,
      this.onToggleDealExpend,
      this.onLongPress,
      required this.dealOffsets,
      this.expanded = false,
      required this.expandedDeals});
  final AppLocalizations l10n;
  final ProtoOADeal deal;
  final SymbolData? symbol;
  final Set<int> expandedDeals;
  final Function(int)? onToggleDealExpend;
  final Function()? onLongPress;
  final bool expanded;
  final bool isPostion;
  final Map<int, List<ProtoOADealOffset>> dealOffsets;

  @override
  Widget build(BuildContext context) {
    final TraderData trader = context.watch<UserState>().selectedTrader;

    final int pnl = deal.closePositionDetail!.grossProfit +
        deal.closePositionDetail!.swap +
        deal.closePositionDetail!.commission;
    final Color pnlColor = pnl < 0 ? THEME.red : THEME.blue;
    final bool isExpanded = expandedDeals.contains(deal.dealId);

    final List<ProtoOADealOffset>? offsets = dealOffsets[deal.dealId];
    double openPrice = 0.0;

    if (offsets != null && offsets.isNotEmpty) {
      if (offsets.length == 1) {
        openPrice = offsets.first.executionPrice ?? 0.0;
      } else {
        double totalValue = 0.0;
        double totalVolume = 0.0;
        for (var offset in offsets) {
          if (offset.executionPrice != null) {
            totalValue += offset.volume * offset.executionPrice!;
            totalVolume += offset.volume;
          }
        }
        openPrice = totalVolume > 0 ? totalValue / totalVolume : 0.0;
      }
    }
    double closePrice = deal.executionPrice ?? 0.0;
// print("swp================${deal.closePositionDetail?.swap}" );
// print("closePrice================${openPrice}" );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: isExpanded && !expanded ? THEME.tabSelectorBackground() : null,
        border: expanded
            ? null
            : Border(bottom: BorderSide(color: THEME.dividerLight())),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        alignment: Alignment.topCenter,
        child: InkWell(
          onLongPress: onLongPress,
          onTap: () => onToggleDealExpend?.call(deal.dealId),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              children: [
                Row(children: <Widget>[
                  const SizedBox(width: 16),
                  Text("${symbol?.name ?? '----'},",
                      style: THEME.texts.bodyBold,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        '${deal.tradeSide == ProtoOATradeSide.buy ? l10n.sell : l10n.buy} ${symbol?.details?.formattedVolume(system: deal.filledVolume) ?? SymbolData.formattedVolumeDefault(system: deal.filledVolume)} ',
                        style: THEME.texts.bodySmall.copyWith(
                            color: deal.tradeSide == ProtoOATradeSide.buy
                                ? THEME.red
                                : THEME.blue)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    DateTime.fromMillisecondsSinceEpoch(deal.executionTimestamp)
                        .formatted('y MM d, HH:MM:ss'),
                    style:
                        THEME.texts.bodyMediumSecondary.copyWith(fontSize: 11),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(width: 16),
                ]),
                Row(
                  children: [
                    const SizedBox(width: 16),
                    Text(
                      isPostion
                          ? '$openPrice'
                          : SymbolData.formattedVolumeDefault(
                              system: deal.filledVolume),
                      style: THEME.texts.bodyBold,
                      textAlign: TextAlign.right,
                    ),
                    if (isPostion)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: const Icon(
                          Icons.arrow_right_alt,
                          color: Colors.grey,
                        ),
                      ),
                    if (!isPostion)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Text(
                          'At',
                          style: THEME.texts.bodyBold,
                          textAlign: TextAlign.right,
                        ),
                      ),
                    Text(
                      '${closePrice}',
                      style: THEME.texts.bodyBold,
                      textAlign: TextAlign.right,
                    ),
                    Expanded(
                      child: Text(
                        trader.formattedMoney(cents: pnl),
                        style: THEME.texts.bodyMedium.copyWith(color: pnlColor),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                ),
                if (expanded)
                  ..._dealDetails(l10n, deal, symbol, trader)
                else if (isExpanded)
                  ..._dealDetails(l10n, deal, symbol, trader),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _dealDetails(AppLocalizations l10n, ProtoOADeal deal,
      SymbolData? symbol, TraderData trader) {
    return <Widget>[
      const SizedBox(height: 4),
      Container(height: 1, color: THEME.dividerLight()),
      const SizedBox(height: 4),
      Row(children: <Widget>[
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text("Deal:",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(deal.dealId.toString(),
                  style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text("Swap:",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(
                  trader.formattedMoney(
                      cents: deal.closePositionDetail?.swap ?? 0),
                  style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
      ]),
      Row(children: <Widget>[
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text(l10n.orderId + ':',
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(deal.orderId.toString(),
                  style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text("Charge:",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(
                  trader.formattedMoney(
                      cents: deal.closePositionDetail?.pnlConversionFee ?? 0),
                  style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
      ]),
    ];
  }

  String _formatedToMoneyWithCurrency(TraderData? trader, int cents) {
    return trader?.formattedMoneyWithCurrency(cents: cents) ??
        (cents / 100).toComaSeparated(decimals: 2);
  }
}
