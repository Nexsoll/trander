import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/order_data.dart';
import 'package:ctrader_example_app/models/position_data.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:flutter/material.dart';

class item_postions extends StatelessWidget {
  final AppLocalizations l10n;
  final PositionData position;
  final SymbolData? symbol;
  final Set<int> expandedPositions;
  final Function(int)? togglePositionExpand;
  final Function()? onLongPress;
  final bool expanded;

  const item_postions(
      {super.key,
      required this.l10n,
      required this.position,
      this.symbol,
      this.togglePositionExpand,
      this.onLongPress,
      this.expanded = false,
      required this.expandedPositions});

  @override
  Widget build(BuildContext context) {
    final bool isExpanded = expandedPositions.contains(position.id);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: THEME.dividerLight())),
        color: isExpanded && !expanded ? THEME.tabSelectorBackground() : null,
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        alignment: Alignment.topCenter,
        child: Column(children: <Widget>[
          InkWell(
            onLongPress: onLongPress,
            onTap: () => togglePositionExpand?.call(position.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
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
                          '${position.isBuy ? l10n.buy : l10n.sell} ${position.formattedVolume}',
                          style: THEME.texts.bodySmall.copyWith(
                              color: !position.isBuy ? THEME.red : THEME.blue)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      symbol?.trader.formattedMoney(cents: position.netPnl) ??
                          (position.netPnl / 100).toComaSeparated(decimals: 2),
                      style: THEME.texts.bodyBold.copyWith(
                          color: position.netPnl < 0 ? THEME.red : THEME.blue),
                      textAlign: TextAlign.right,
                    ),
                    const SizedBox(width: 16),
                  ]),
                  Row(
                    children: [
                      const SizedBox(width: 16),
                      Text(
                        position.formattedRate(system: position.rate),
                        style: THEME.texts.bodyBold.copyWith(
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.right,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: const Icon(
                          Icons.arrow_right_alt,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        "${position.symbol?.formattedBuyRate}",
                        style: THEME.texts.bodyBold.copyWith(
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            for (final Widget w in _positionDetails(l10n, position)) w
          else if (expandedPositions.contains(position.id))
            for (final Widget w in _positionDetails(l10n, position)) w,
        ]),
      ),
    );
  }

  List<Widget> _positionDetails(AppLocalizations l10n, PositionData position) {
    return <Widget>[
      const SizedBox(height: 4),
      Container(height: 1, color: THEME.dividerLight()),
      const SizedBox(height: 4),
      Row(children: <Widget>[
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text("S/L",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(position.formattedRate(system: position.stopLoss),
                  style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text("T/P",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(position.formattedRate(system: position.takeProfit),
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
              Text("Open",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(position.formattedRate(system: position.rate),
                  style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text("Swap",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(
                  '${position.isBuy ? position.symbol?.details?.data.swapLong ?? 0.0 : position.symbol?.details?.data.swapShort ?? 0.0}',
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
              Text("Id",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text("${position.id}", style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text(l10n.commission,
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text("${position.symbol?.details?.data.commission ?? 55}",
                  style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
      ]),
      const SizedBox(height: 8),
      const SizedBox(height: 4),
    ];
  }
}

class ItemOrder extends StatelessWidget {
  final AppLocalizations l10n;
  final OrderData order;
  final SymbolData? symbol;
  final Set<int> expandedOrders;
  final Function(int)? onToggleOrderExpend;
  final Function()? onLongPress;
  final bool expanded;

  const ItemOrder(
      {super.key,
      required this.l10n,
      required this.order,
      this.symbol,
      this.onToggleOrderExpend,
      this.onLongPress,
      this.expanded = false,
      required this.expandedOrders});

  @override
  Widget build(BuildContext context) {
    final bool isExpanded = expandedOrders.contains(order.id);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: THEME.dividerLight())),
        color: isExpanded && !expanded ? THEME.tabSelectorBackground() : null,
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        alignment: Alignment.topCenter,
        child: Column(children: <Widget>[
          InkWell(
            onLongPress: onLongPress,
            onTap: () => onToggleOrderExpend?.call(order.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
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
                          '${order.isBuy ? l10n.buy : l10n.sell} ${order.isLimit ? 'Limit' : "Stop"}',
                          style: THEME.texts.bodySmall.copyWith(
                              color: !order.isBuy ? THEME.red : THEME.blue)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Placed",
                      style: THEME.texts.bodyBold.copyWith(color: Colors.grey),
                      textAlign: TextAlign.right,
                    ),
                    const SizedBox(width: 16),
                  ]),
                  Row(
                    children: [
                      const SizedBox(width: 16),
                      Text(
                        order.formattedVolume,
                        style: THEME.texts.bodyBold.copyWith(
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.right,
                      ),
                      Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Text("/")),
                      Text(
                        "${order.executedVolume}",
                        style: THEME.texts.bodyBold.copyWith(
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.right,
                      ),
                      SizedBox(
                        width: 10,
                      ),
                      Text(
                        "at ${order.formattedRate(system: order.rate)}",
                        style: THEME.texts.bodyBold.copyWith(
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            for (final Widget w in _orderDetails(l10n, order)) w
          else if (expandedOrders.contains(order.id))
            for (final Widget w in _orderDetails(l10n, order)) w,
        ]),
      ),
    );
  }

  List<Widget> _orderDetails(AppLocalizations l10n, OrderData order) {
    return <Widget>[
      const SizedBox(height: 4),
      Container(height: 1, color: THEME.dividerLight()),
      const SizedBox(height: 4),
      Row(children: <Widget>[
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text("S/L",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(order.formattedRate(system: order.stopLoss),
                  style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text("T/P",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(order.formattedRate(system: order.takeProfit),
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
              Text("Id",
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text("#${order.id}", style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            children: [
              Text(l10n.price,
                  style: THEME.texts.bodyMediumSecondary
                      .copyWith(fontSize: 12, letterSpacing: 2)),
              const Spacer(),
              Text(order.formattedVolumeWithUnits,
                  style: THEME.texts.bodyMediumSecondary),
            ],
          ),
        ),
        const SizedBox(width: 16),
      ]),
      const SizedBox(height: 8),
      const SizedBox(height: 4),
    ];
  }
}
