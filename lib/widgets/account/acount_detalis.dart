import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/widgets/card_title_value.dart';
import 'package:flutter/material.dart';

class AcountDetalis extends StatelessWidget {
  const AcountDetalis(
      {super.key,
      required this.l10n,
      required this.trader,
      this.showAll = false});
  final AppLocalizations l10n;
  final TraderData trader;
  final bool showAll;

  @override
  Widget build(BuildContext context) {
    return Column(children: <Widget>[
      const SizedBox(height: 8),
      CardTitleValue(
          label: l10n.balanceLabel,
          value: trader.formattedMoney(cents: trader.balance)),
      CardTitleValue(
          label: l10n.equityLabel,
          value: trader.formattedMoney(cents: trader.equity)),
      if (showAll)
        CardTitleValue(
            label: l10n.marginLabel,
            value: trader.formattedMoney(cents: trader.margin)),
      CardTitleValue(
          label: l10n.freeMarginLabel,
          value: trader.formattedMoney(cents: trader.freeMargin)),
      if (showAll)
        CardTitleValue(
            label: l10n.marginLevelLabel,
            value: '${trader.formattedMarginLevel}%'),
      // CardTitleValue(label l10n.unrNetPnlLabel,
      //    value: trader.formattedMoneyWithCurrency(cents: trader.pnl), pnlColor),
      const SizedBox(height: 8),
    ]);
  }
}
