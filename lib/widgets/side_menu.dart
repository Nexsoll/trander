import 'dart:convert';
import 'dart:developer';
// import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/popups/popup_manager.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/screens/account_screen.dart';
import 'package:ctrader_example_app/screens/activity_screen.dart';
import 'package:ctrader_example_app/screens/home/controller/controller.dart';
import 'package:ctrader_example_app/screens/settings_screen.dart';
import 'package:ctrader_example_app/screens/terms_screen.dart';
import 'package:ctrader_example_app/screens/trading_room_screen.dart';
import 'package:ctrader_example_app/services/local_storage_service.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:ctrader_example_app/states/simultaneous_trading_state.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/utils.dart';
import 'package:ctrader_example_app/widgets/wrapped/wrapped_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';

class SideMenu extends StatefulWidget {
  const SideMenu({super.key});

  @override
  State<SideMenu> createState() => _SideMenuState();
}

class _SideMenuState extends State<SideMenu> {
  @override
  Widget build(BuildContext context) {
    var _traders = GetIt.I<UserState>().traders.toList();
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserState userState = context.watch<UserState>();
    // final AppState appState = context.watch<AppState>();
    final int selectedTraderIndex = _traders
        .indexWhere((TraderData t) => t.id == userState.selectedTraderId);
    final TraderData selectedTrader = userState.selectedTrader;

    return Drawer(
      // استخدام لون الثيم بدلاً من اللون الثابت
      backgroundColor: THEME.drawerBackground(),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Account header with demo badge
              _accountHeader(selectedTrader, l10n),
              _selectAccountDropdownLine(l10n, selectedTraderIndex),
              _divider(),

              // Menu items
              _newMenuItem(
                'Trade',
                Icons.show_chart,
                () {
                  Get.find<NavController>().changeIndex(2);
                },
              ),
              _newMenuItem(
                'Market',
                Icons.candlestick_chart,
                () {
                  Get.find<NavController>().changeIndex(1);
                },
              ),
              _newMenuItem(
                'Journal',
                Icons.article_outlined,
                () {
                  Get.find<NavController>().changeIndex(3);
                },
              ),
              _newMenuItem(
                'Mailbox',
                Icons.mail_outline,
                () => {},
                badge: 1,
              ),

              _newMenuItem(
                'Settings',
                Icons.settings_outlined,
                () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (BuildContext context) => SettingsScreen(),
                  ));
                },
              ),
              _newMenuItem(
                'Economic calendar',
                Icons.calendar_today_outlined,
                () => {},
                isAds: true,
              ),
              _newMenuItem(
                'Traders Community',
                Icons.people_outline,
                () => {},
              ),
              // _newMenuItem(
              //   'MQL5 Algo Trading',
              //   Icons.code_outlined,
              //   () {},
              // ),
              _newMenuItem(
                'User guide',
                Icons.help_outline,
                () => {},
              ),
              _newMenuItem(
                'About',
                Icons.info_outline,
                () => _specialThanks(context),
              ),
              // Messages button at bottom
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectAccountDropdownLine(
      AppLocalizations l10n, int selectedTraderIndex) {
    var _traders = GetIt.I<UserState>().traders.toList();

    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(l10n.account, style: THEME.texts.headingSmall),
          const SizedBox(width: 12),
          Expanded(
            child: WrappedDropdown(
              selected: selectedTraderIndex,
              items: _traders
                  .map((TraderData t) =>
                      '${t.demo ? l10n.demo : l10n.live}: ${t.login} - ${t.name}')
                  .toList(),
              onChange: _onChangeAccount,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onChangeAccount(int? index) async {
    if (index == null) return;
    var userState = GetIt.I<UserState>();
    var _traders = GetIt.I<UserState>().traders.toList();
    final TraderData trader = _traders[index];
    if (trader.id == userState.selectedTraderId) return;

    if (trader.accountType == ProtoOAAccountType.spreadBetting ||
        trader.accessRights != ProtoOAAccessRights.fullAccess) {
      GetIt.I<PopupManager>()
          .showTraderSelection(AppLocalizations.of(context)!, trader, false);
    }
    if (trader.accountType != ProtoOAAccountType.spreadBetting &&
        trader.accessRights != ProtoOAAccessRights.noLogin) {
      final storageService =
          LocalStorageService.getInstance<String>(boxName: 'trader_data');
      userState.closedTradesLoader.clearDeals();
      userState.selectTrader(trader.id);
      await storageService.save('selected_trader_id', trader.id.toString());
      userState.loadClosedTrades(older: true);
    }
    GetIt.I<SimultaneousTrdaingState>().enabled;
  }

  Widget _accountHeader(TraderData trader, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        children: <Widget>[
          // Account icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
              child: Icon(
                Icons.person,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Account info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        trader.name,
                        softWrap: true,
                        maxLines: 1,
                        style: const TextStyle(
                          overflow: TextOverflow.ellipsis,
                          // color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (trader.demo)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Demo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${trader.login} - MetaQuotes-Demo',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _manageAccountsButton(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: InkWell(
        onTap: () {},
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.blue),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Center(
            child: Text(
              l10n.account,
              style: const TextStyle(
                color: Colors.blue,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _newMenuItem(
    String title,
    IconData icon,
    VoidCallback onTap, {
    int? badge,
    bool isAds = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(
              icon,
              // color: Colors.white,
              size: 24,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  // color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ),
            if (badge != null)
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    badge.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            if (isAds)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Ads',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Divider(
        height: 1,
        thickness: 1,
        color: THEME.onBackgroundSecondary().withOpacity(0.2),
      );

  // Existing methods for navigation
  void _closeMenu(BuildContext context) {
    Scaffold.of(context).closeDrawer();
  }

  void _openMyAccount(BuildContext context) {
    if (CURRENT_ROUTE_NAME == AccountScreen.ROUTE_NAME) {
      _closeMenu(context);
      return;
    }

    Navigator.pushNamedAndRemoveUntil(
        context, AccountScreen.ROUTE_NAME, (Route<dynamic> route) => false);
  }

  void _openMyActivity(BuildContext context) {
    if (CURRENT_ROUTE_NAME == ActivityScreen.ROUTE_NAME) {
      _closeMenu(context);
      return;
    }
    Navigator.pushNamedAndRemoveUntil(
        context, ActivityScreen.ROUTE_NAME, (Route<dynamic> route) => false);
  }

  Future<void> _openTradingRoom(BuildContext context) async {
    if (CURRENT_ROUTE_NAME == TradingRoomScreen.ROUTE_NAME) {
      _closeMenu(context);
      return;
    }

    if (!GetIt.I<AppState>().isTrTermsChecked) {
      final List<dynamic> json =
          jsonDecode(await rootBundle.loadString('assets/json/tr_terms.json'))
              as List<dynamic>;
      final Iterable<List<String>> terms =
          json.cast<List<dynamic>>().map((List<dynamic> e) => e.cast<String>());
      final bool? agree = await Navigator.push<bool?>(
          context,
          MaterialPageRoute<bool?>(
              builder: (BuildContext context) => TermsScreen(terms: terms)));

      if (agree == true) {
        GetIt.I<AppState>().markTrTermsChecked();
      } else {
        return;
      }
    }

    Navigator.pushNamedAndRemoveUntil(
        context, TradingRoomScreen.ROUTE_NAME, (Route<dynamic> route) => false);
  }

  void _logOut(BuildContext context) {
    logout(context);
  }

  void _support(BuildContext context) {
    openOpenApiTelegram();
  }

  void _specialThanks(BuildContext context) {
    showLicensePage(context: context, applicationName: 'MT5');
  }
}
