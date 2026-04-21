import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/screens/activity_closed_positions.dart';
import 'package:ctrader_example_app/screens/activity_orders.dart';
import 'package:ctrader_example_app/screens/activity_positions.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/pup_menu.dart';

import 'package:ctrader_example_app/widgets/side_menu.dart';
import 'package:ctrader_example_app/widgets/wrapped/wrapped_appbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum _Tabs { positions, orders, closed }

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  static const String ROUTE_NAME = '/activity';

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  _Tabs _selectedTab = _Tabs.positions;
  List<String> currencyNames = [];
  String? _selectedCurrency;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserState userState = context.watch<UserState>();
    final TraderData trader = userState.selectedTrader;

    currencyNames = (userState.filterDeals.isNotEmpty
            ? userState.filterDeals
            : userState.deals)
        .map((e) => trader.tree.symbol(e.symbolId)?.name ?? "Unknown")
        .toSet()
        .toList();

    return Scaffold(
      appBar: WrappedAppBar(
        isCenter: false,
        title: 'History',
        subTitle: Text(
          _selectedCurrency ?? 'All symbols',
          style: THEME.texts.bodyMediumSecondary.copyWith(fontSize: 12),
        ),
        children: [
          // InkWell(child: Icon(Icons.abc),
          // onTap: (){
          //   print(userState.closedTradesLoader.totalLoadedDeals);
          // },
          // ),
          pupMenu(currencyNames, (value) {
            setState(() {
              _selectedCurrency = value == 'All symbols' ? null : value;
            });
            userState.filterDealsData(value, trader);
          }),
          const SizedBox(width: 16),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value != null) {
                userState.orderDeals(value);
              }
            },
            itemBuilder: (BuildContext context) {
              return {'Symbol', 'Deal', 'Type', "Volume", 'Time', 'Profit'}
                  .map((String choice) {
                return PopupMenuItem<String>(
                  value: choice,
                  child: Text(choice),
                );
              }).toList();
            },
            icon: const Icon(
              Icons.swap_vert_rounded,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          PopupMenuButton<String>(
            icon: const Icon(Icons.calendar_today_rounded, size: 25),
            itemBuilder: (context) {
              return const [
                PopupMenuItem<String>(
                  value: "All",
                  child: Text("All"),
                ),
                PopupMenuItem<String>(
                  value: "Today",
                  child: Text("Today"),
                ),
                PopupMenuItem<String>(
                  value: "Last Week",
                  child: Text("Last Week"),
                ),
                PopupMenuItem<String>(
                  value: "Last Month",
                  child: Text("Last Month"),
                ),
                PopupMenuItem<String>(
                  value: "Last 3 Months",
                  child: Text("Last 3 Months"),
                ),
                PopupMenuItem<String>(
                  value: "Select Date",
                  child: Text("Select Date"),
                ),
              ];
            },
            onSelected: (String? selectedOption) async {
              if (selectedOption == "Select Date") {
                DateTime? pickedDate = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (pickedDate != null) {
                  userState.filterDealsByDate(pickedDate);
                }
              } else {
                DateTime selectedDate;
                switch (selectedOption) {
                  case "All":
                    selectedDate = DateTime.fromMillisecondsSinceEpoch(
                        trader.registretionTs);
                    break;
                  case "Today":
                    selectedDate = DateTime.now();
                    break;
                  case "Last Week":
                    selectedDate = DateTime.now().subtract(Duration(days: 7));
                    break;
                  case "Last Month":
                    selectedDate = DateTime.now().subtract(Duration(days: 30));
                    break;
                  case "Last 3 Months":
                    selectedDate = DateTime.now().subtract(Duration(days: 90));
                    break;
                  default:
                    selectedDate = DateTime.now();
                }
                // قم بتصفية العناصر بناءً على التاريخ المحدد
                userState.filterDealsByDate(selectedDate);
              }
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      drawer: const SideMenu(),
      body: Column(children: <Widget>[
        _tabSection(l10n),
        if (_selectedTab == _Tabs.positions)
          Expanded(child: ActivityPositions()),
        if (_selectedTab == _Tabs.orders) Expanded(child: ActivityOrders()),
        if (_selectedTab == _Tabs.closed)
          Expanded(
            child: ActivityClosedPositions(),
          ),
      ]),
    );
  }

  Widget _tabSection(AppLocalizations l10n) {
    return SizedBox(
      height: 50,
      child: Row(
        children: <Widget>[
          _tabButton(l10n.positions, _Tabs.positions, _onSelectTab),
          _tabButton(l10n.orders, _Tabs.orders, _onSelectTab),
          _tabButton(l10n.closed, _Tabs.closed, _onSelectTab),
        ],
      ),
    );
  }

  Widget _tabButton(String label, _Tabs tab, Function(_Tabs) onTap) {
    final bool isSelected = _selectedTab == tab;

    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(tab),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: !isSelected
                ? null
                : Border(
                    bottom: BorderSide(
                      width: 2,
                      color: THEME.blue,
                    ),
                  ),
          ),
          child: Text(
            label,
            style: (isSelected
                    ? THEME.texts.headingBold
                    : THEME.texts.headingRegular)
                .copyWith(
                    color: isSelected
                        ? THEME.tabSelectorTextSelected()
                        : THEME.tabSelectorText()),
          ),
        ),
      ),
    );
  }

  void _onSelectTab(_Tabs tab) {
    setState(() => _selectedTab = tab);
  }
}
