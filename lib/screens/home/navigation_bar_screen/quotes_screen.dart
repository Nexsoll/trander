import 'dart:async';
import 'package:ctrader_example_app/screens/home/controller/controller.dart';
import 'package:ctrader_example_app/screens/home/controller/quotes_controller.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/symbols_tree.dart';
import 'package:ctrader_example_app/popups/popup_manager.dart';
import 'package:ctrader_example_app/remote/proto.dart' as proto;
import 'package:ctrader_example_app/screens/buy_sell_screen.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:ctrader_example_app/states/tutorial_state.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/side_menu.dart';
import 'package:ctrader_example_app/widgets/swipe_tutorial.dart';
import 'package:ctrader_example_app/widgets/symobll/symbol_buy_sell.dart';
import 'package:ctrader_example_app/widgets/wrapped/wrapped_appbar.dart';
import 'package:ctrader_example_app/widgets/wrapped/wrapped_scoll.dart';

final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

class QuotesScreen extends StatelessWidget {
  const QuotesScreen({super.key});

  static const String ROUTE_NAME = '/market';

  @override
  Widget build(BuildContext context) {
    var quotesController = Get.find<QuotesController>();
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserState userState = context.watch<UserState>();
    final AppState appState = context.watch<AppState>();
    final TutorialState tutorial = context.watch<TutorialState>();
    final Iterable<AssetClassData> assetClasses =
        userState.selectedTrader.tree.assetClasses;
    // final SymbolData? selectedSymbol = userState.selectedTrader.tree.symbol(quotesController.selectedSymbolId.value);
    final TutorialSteps tutorialStep = tutorial.currentStep;

    if (appState.chartHeight < 120) {
      final double screenHeight = MediaQuery.of(context).size.height;
      Timer.run(() => appState.setChartHeight(screenHeight > 700 ? 250 : 180));
    }

    return WillPopScope(
      onWillPop: () => Future<bool>.value(false),
      child: OrientationBuilder(
        builder: (BuildContext context, Orientation orientation) {
          final bool isLandscape = orientation == Orientation.landscape;
          if (isLandscape) quotesController.disableRotationNotification();

          return SwipeTutorial(
            scaffolfKey: _scaffoldKey,
            direction:
                !isLandscape && appState.isTermsChecked && tutorial.visible
                    ? (tutorialStep == TutorialSteps.swipeLeft
                        ? AxisDirection.left
                        : (tutorialStep == TutorialSteps.swipeRight
                            ? AxisDirection.right
                            : null))
                    : null,
            child: Scaffold(
              key: _scaffoldKey,
              appBar: isLandscape
                  ? null
                  : WrappedAppBar(
                      title: "Quotes",
                      isCenter: false,
                      children: [
                        InkWell(
                            onTap: () {
                              // ignore: always_specify_types
                              // Navigator.of(context).push(MaterialPageRoute(
                              //   builder: (BuildContext context) =>
                              //       const SymbolDataWidget(),
                              // ));
                            },
                            child: const Icon(Icons.add)),
                        const SizedBox(width: 10),
                        InkWell(
                            onTap: () {
                              print(
                                  "--------------------------------------------");
                            },
                            child: Icon(Icons.edit)),
                        const SizedBox(width: 10),
                      ],
                    ),
              drawer: isLandscape ? null : const SideMenu(),
              body: GestureDetector(
                  child: Obx(() => Column(
                        children: <Widget>[
                          if (!isLandscape)
                            _assetClassSelector(assetClasses, context),
                          Flexible(
                            flex: 1,
                            fit: FlexFit.tight,
                            child: WrappedScroll(
                              controller: quotesController.scrollController,
                              onScrollStarted: quotesController.scrollStarted,
                              onScrollFinished: quotesController.scrollFinished,
                              child: quotesController
                                          .selectedClassIndex.value ==
                                      -1
                                  ? _favoritesList(
                                      l10n,
                                      userState
                                          .selectedTrader.tree.favoriteSymbols,
                                      context)
                                  : _symbolsList(
                                      l10n,
                                      assetClasses.elementAt(quotesController
                                          .selectedClassIndex.value),
                                      context),
                            ),
                          ),
                        ],
                      ))),
            ),
          );
        },
      ),
    );
  }

  Widget _assetClassSelector(
      Iterable<AssetClassData> classes, BuildContext context) {
    return SizedBox(
      height: 36,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            _assetClassItem(
                -1, AppLocalizations.of(context)!.favourites, context),
            for (int i = 0; i < classes.length; i++)
              classes.elementAt(i).hasEnabledSymbols
                  ? _assetClassItem(i, classes.elementAt(i).name, context)
                  : Container()
          ],
        ),
      ),
    );
  }

  Widget _assetClassItem(int index, String label, BuildContext context) {
    var quotesController = Get.find<QuotesController>();
    final bool isSelected = index == quotesController.selectedClassIndex.value;
    final TextStyle text = isSelected
        ? THEME.texts.headingBold
            .copyWith(color: THEME.tabSelectorTextSelected())
        : THEME.texts.headingRegular.copyWith(color: THEME.tabSelectorText());
    final Color bg = isSelected
        ? THEME.tabSelectorBackgroundSelected()
        : THEME.tabSelectorBackground();

    return GestureDetector(
      onTap: () => quotesController.onTapAssetClassItem(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          border: isSelected
              ? Border(
                  bottom: BorderSide(color: THEME.tabSelectorBorderSelected()))
              : Border(bottom: BorderSide(color: THEME.tabSelectorBorder())),
        ),
        child: Text(label, style: text),
      ),
    );
  }

  Widget _favoritesList(AppLocalizations l10n, Iterable<SymbolData> symbols,
      BuildContext context) {
    if (symbols.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: Text(
          l10n.placeholderFavoritesListEmpty,
          style: THEME.texts.bodyMediumSecondary,
          textAlign: TextAlign.center,
        ),
      );
    }

    final List<Widget> childs = <Widget>[];
    for (final SymbolData s in symbols) {
      if (s.enabled) childs.add(_symbolItem(l10n, s, context));
    }

    return Column(children: childs);
  }

  Widget _symbolsList(
      AppLocalizations l10n, AssetClassData assetClass, BuildContext context) {
    final List<Widget> childs = <Widget>[];

    for (final SymbolCategoryData cat in assetClass.categories) {
      if (cat.hasEnabledSymbols)
        childs.addAll(_symbolsCategory(l10n, cat, context));
    }

    return Column(children: childs);
  }

  List<Widget> _symbolsCategory(AppLocalizations l10n,
      SymbolCategoryData category, BuildContext context) {
    final List<Widget> elems = <Widget>[];

    if (category.assetClass.categories.length > 1)
      elems.add(_symbolCategoryTitle(category, context));

    if (!category.isCollapsed) {
      for (final SymbolData symbol in category.symbols) {
        if (symbol.enabled) elems.add(_symbolItem(l10n, symbol, context));
      }
    }

    return elems;
  }

  Widget _symbolCategoryTitle(
      SymbolCategoryData category, BuildContext context) {
    var quotesController = Get.find<QuotesController>();
    return Container(
      height: 32,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: THEME.marektsGroupBackground(),
        border: Border(bottom: BorderSide(color: THEME.marketsGroupBorder())),
      ),
      child: Row(
        children: <Widget>[
          Text(category.name,
              style: THEME.texts.bodyBold
                  .copyWith(color: THEME.marketsGroupText())),
          const Spacer(),
          GestureDetector(
            onTap: () => quotesController.toggleCategory(category.id),
            child: Container(
              color: Colors.transparent,
              alignment: Alignment.center,
              child: SizedBox(
                width: 16,
                height: 16,
                child: RotatedBox(
                  quarterTurns: category.isCollapsed ? 0 : 2,
                  child: SvgPicture.asset(
                    'assets/svg/triangle_down.svg',
                    width: 16,
                    height: 16,
                    colorFilter: THEME.marketsGroupIcon().asFilter,
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _symbolItem(
      AppLocalizations l10n, SymbolData symbol, BuildContext context) {
    var quotesController = Get.find<QuotesController>();
    return VisibilityDetector(
      key: Key('symbol_${symbol.id}'),
      onVisibilityChanged: (VisibilityInfo info) =>
          quotesController.onVisibilityChanged(info, symbol),
      child: SymbolBuySell(
        symbol: symbol,
        isSelected: symbol.id == quotesController.selectedSymbolId.value,
        showPositions: GetIt.I<AppState>().showOrdersInMarket,
        onSelect: () {
          quotesController.selectSymbol(symbol.id);
        },
        onAction: (int? symbolId, bool isBuy) async {
          quotesController.selectSymbol(symbol.id);
          if (GetIt.I<UserState>().selectedTrader.accessRights !=
              proto.ProtoOAAccessRights.fullAccess) {
            final UserState userState = GetIt.I<UserState>();
            GetIt.I<PopupManager>().showTraderSelection(
                l10n, userState.selectedTrader, userState.traders.length > 1);
          } else if (symbol.details?.data.tradingMode ==
              proto.ProtoOATradingMode.closeOnlyMode) {
            GetIt.I<PopupManager>().showPopup(
              title: l10n.limitedAccessPopupTitle,
              message: l10n.symbolHasLimitedAccessWithDescription,
            );
          } else if (symbol.details?.data.tradingMode ==
                  proto.ProtoOATradingMode.disabledWithPendingsExecution ||
              symbol.details?.data.tradingMode ==
                  proto.ProtoOATradingMode.disabledWithoutPendingsExecution) {
            GetIt.I<PopupManager>().showSymbolDisabledByTradingMode(l10n);
          } else if (!isBuy &&
              symbol.details?.data.enableShortSelling == false) {
            GetIt.I<PopupManager>().showSymbolDisabledForShortTrading(l10n);
          } else {
            _showSymbolActions(context, l10n, symbol);
          }
        },
      ),
    );
  }

  void _showSymbolActions(
      BuildContext context, AppLocalizations l10n, SymbolData symbol) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // ضروري لو المحتوى طويل
      backgroundColor: THEME.marektsGroupBackground(),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        side: BorderSide(
          color: THEME.marketsGroupText().withOpacity(0.1),
          width: 1,
        ),
      ),
      builder: (BuildContext context) {
        final screenHeight = MediaQuery.of(context).size.height;
        final screenWidth = MediaQuery.of(context).size.width;
        final isTablet = screenWidth > 600;

        return Container(
          padding: const EdgeInsets.symmetric(vertical: 0.0),
          constraints: BoxConstraints(
            maxHeight: screenHeight * 0.8, // لا يتعدى 80% من الشاشة
          ),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20), topRight: Radius.circular(20)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                THEME.appBarBackground(),
                THEME.appBarBackground().withOpacity(0.95),
              ],
            ),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: THEME.marketsGroupText().withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      children: [
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                symbol.name,
                                style: THEME.texts.headingBold.copyWith(
                                  color: THEME.marketsGroupText(),
                                  fontSize: isTablet ? 22 : 18,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'ID: ${symbol.id}',
                                style: THEME.texts.bodyMedium.copyWith(
                                  color:
                                      THEME.marketsGroupText().withOpacity(0.6),
                                  fontSize: isTablet ? 14 : 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 24),
                  _actionTile(
                    icon: Icons.add_circle_outline,
                    title: 'New Order',
                    onTap: () async {
                      Navigator.pop(context);
                      await Navigator.pushNamed(
                          context, BuySellScreen.ROUTE_NAME);
                    },
                    context: context,
                  ),
                  _actionTile(
                    icon: Icons.show_chart,
                    title: 'Chart',
                    onTap: () {
                      Navigator.pop(context);
                      Get.find<DerivController>().changeSymbol(symbol);
                      Get.find<NavController>().changeIndex(1);
                    },
                    context: context,
                  ),
                  _actionTile(
                    icon: Icons.settings_outlined,
                    title: 'Properties',
                    onTap: () {
                      Navigator.pop(context);
                    },
                    context: context,
                  ),
                  _actionTile(
                    icon: Icons.bar_chart,
                    title: 'Market Statistics',
                    onTap: () {
                      Navigator.pop(context);
                    },
                    context: context,
                    isLast: true,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required BuildContext context,
    bool isLast = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: !isLast
            ? BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: THEME.marketsGroupText().withOpacity(0.1),
                    width: 1,
                  ),
                ),
              )
            : null,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: THEME.marketsGroupText().withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: THEME.marketsGroupText(),
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: THEME.texts.bodyMedium.copyWith(
                color: THEME.marketsGroupText(),
                fontSize: 16,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.arrow_forward_ios,
              color: THEME.marketsGroupText().withOpacity(0.5),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
