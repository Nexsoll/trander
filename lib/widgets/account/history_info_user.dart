import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/card_title_value.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class HistoryInfoUser extends StatelessWidget {
  const HistoryInfoUser({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    var userState = context.watch<UserState>();
    var trader = userState.selectedTrader;
    var closed = userState.closedTradesLoader;
    final Color? pnlColor = closed.totalProfit > 0
        ? THEME.blue
        : (closed.totalProfit < 0 ? THEME.red : null);
    return Column(
      children: [
        const SizedBox(
          height: 10,
        ),

        CardTitleValue(
          label: "Profit",
          value: trader.formattedMoney(cents: closed.totalProfit),
          color: pnlColor,
        ),

        CardTitleValue(
            label: "Deposit",
            value: trader.formattedMoney(cents: userState.depositedAmount)),
        CardTitleValue(
            label: "Swap",
            value: trader.formattedMoney(cents: closed.totalSwap)),
        CardTitleValue(
            label: l10n.commission,
            value: trader.formattedMoney(cents: closed.totalCommission)),
        CardTitleValue(
            label: l10n.balanceLabel,
            value: trader.formattedMoney(cents: trader.balance)),
        // CardTitleValue(label:
        //     l10n.marginLevelLabel,value: '${trader.formattedMarginLevel}%'),
        // CardTitleValue(label:
        //     l10n.unrNetPnlLabel,
        //    value: trader.formattedMoneyWithCurrency(cents: trader.pnl),
        //     pnlColor),
        const SizedBox(height: 8),
        Divider(color: THEME.dividerLight(), height: 1)
      ],
    );
  }
}
