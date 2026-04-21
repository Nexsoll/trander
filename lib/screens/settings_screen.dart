import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:ctrader_example_app/utils.dart';
import 'package:ctrader_example_app/widgets/wrapped/wrapped_switch.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  static const String ROUTE_NAME = '/settings';

  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AppState appState = context.watch<AppState>();

    return Scaffold(
      // استخدام ألوان الثيم
      backgroundColor: THEME.background(),
      appBar: AppBar(
        backgroundColor: THEME.appBarBackground(),
        title: Text(
          "Setting",
          style: THEME.texts.headingBold,
        ),
        iconTheme: IconThemeData(color: THEME.onBackground()),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 16),

          // العنوان - المظهر
          _sectionHeader("Theme"),

          // إعداد الثيم
          _themeSelectorLine(l10n, appState),
          Divider(
            height: 1,
            thickness: 1,
            color: THEME.onBackgroundSecondary().withOpacity(0.2),
          ),

          const SizedBox(height: 16),

          // العنوان - التداول
          _sectionHeader("Postions"),

          // إعداد عرض المراكز المفتوحة
          _showPositionsSelectorLine(l10n, appState),
          Divider(
            height: 1,
            thickness: 1,
            color: THEME.onBackgroundSecondary().withOpacity(0.2),
          ),

          const SizedBox(height: 32),

          // زر تسجيل الخروج
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ElevatedButton(
              onPressed: () => _logOut(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                l10n.logOut,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.blue,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _themeSelectorLine(AppLocalizations l10n, AppState appState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          Text(
            l10n.darkTheme,
            style: THEME.texts.bodyRegular,
          ),
          const Spacer(),
          WrappedSwitch(
            selected: appState.themeType == ThemeType.dark,
            onChange: (bool v) =>
                appState.selectTheme(v ? ThemeType.dark : ThemeType.light),
          )
        ],
      ),
    );
  }

  Widget _showPositionsSelectorLine(AppLocalizations l10n, AppState appState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: <Widget>[
        Expanded(
          child: Text(
            l10n.showOpenPositionsOrdersInMarketScreen,
            style: THEME.texts.bodyRegular,
            softWrap: true,
          ),
        ),
        Container(
          width: 46,
          alignment: Alignment.centerRight,
          child: WrappedSwitch(
            selected: appState.showOrdersInMarket,
            onChange: (bool v) => appState.setShowOrdersInMarkets(v),
          ),
        ),
      ]),
    );
  }

  void _logOut(BuildContext context) {
    logout(context);
  }
}
