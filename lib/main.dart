// ignore_for_file: non_constant_identifier_names
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/logger.dart';
import 'package:ctrader_example_app/models/preferences.dart';
import 'package:ctrader_example_app/models/show_close.dart';
import 'package:ctrader_example_app/models/symbol_icons.dart';
import 'package:ctrader_example_app/popups/popup.dart';
import 'package:ctrader_example_app/popups/popup_manager.dart';
import 'package:ctrader_example_app/remote/proto.dart' as proto;
import 'package:ctrader_example_app/remote/remote_api_manager.dart';
import 'package:ctrader_example_app/screens/account_screen.dart';
import 'package:ctrader_example_app/screens/activity_screen.dart';
import 'package:ctrader_example_app/screens/buy_sell_screen.dart';
import 'package:ctrader_example_app/screens/edit_order_position.dart';
import 'package:ctrader_example_app/screens/home/home.dart';
import 'package:ctrader_example_app/screens/login_screen.dart';
import 'package:ctrader_example_app/screens/login_webview.dart';
import 'package:ctrader_example_app/screens/trading_room_screen.dart';
import 'package:ctrader_example_app/services/local_storage_service.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:ctrader_example_app/states/simultaneous_trading_state.dart';
import 'package:ctrader_example_app/states/tutorial_state.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/styles/dark_theme_config.dart';
import 'package:ctrader_example_app/styles/itheme_config.dart';
import 'package:ctrader_example_app/styles/light_theme_config.dart';
import 'package:ctrader_example_app/styles/login_theme.dart';
import 'package:ctrader_example_app/widgets/block_widget.dart';
import 'package:deriv_chart/generated/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_timezone/flutter_native_timezone.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:timezone/data/latest_all.dart' as tz_latest;
import 'package:timezone/timezone.dart' as tz;
import 'services/login_manager.dart';
import 'services/app_initializer.dart';
import 'widgets/deriv_chart/generated/l10n.dart';


//عزيزي المبرمج اعلم ان هذا الكود غير مهيكل وغير مرتب
//وقد حاولت ترتيب وتبسيط بعض الأشياء يجاري عمل الكود الحالي 
//انا لم اقم بكتابة هذا الكود اضفت بعض التعديلات على الكود الحالي
//اذا أردت ان تعرف كيف هو الكود الأصلي قبل التعديل قم بزياره هذا الرابط => https://github.com/spotware/Open-API-Example-mobile-trader
//ستفهم لماذا كتبت لك هذه الرساله عندما تحاول تغيير عمليات داخل الكود 
//لا تترد من التواصل معي في حال وجود أي مشكلة => telegram= [@metacodey]
//مع تمنياتي لك بالتوفيق


// Dear developer, I’m aware that this code is not well-structured or organized.  
// I have tried to tidy up and simplify some parts while keeping the current functionality intact.  
// I am not the original author of this code — I only made a few adjustments to the existing codebase.  
// If you’d like to see the original code before my modifications, you can check it out here: https://github.com/spotware/Open-API-Example-mobile-trader  
// You’ll understand why I wrote this message once you try to modify or change any logic inside the code.  
// Feel free to contact me if you face any issues => telegram: [@metacodey]  
// Wishing you the best of luck!



enum ThemeType { light, dark }

// CONSTANTS
const bool ONLY_DEMO = false;
late IThemeConfig THEME;
final LoginTheme THEME_LOGIN = LoginTheme();
final List<IThemeConfig> THEMES = <IThemeConfig>[
  LightThemeConfig(),
  DarkThemeConfig()
];
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
String CURRENT_ROUTE_NAME = '';
late final List<List<String>> SYMBOL_PAIRS = <List<String>>[];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Logger.instance.level = kReleaseMode ? LoggerLevel.ERROR : LoggerLevel.DEBUG;
  Logger.instance.title = 'cTrader';
  Logger.instance.printTime = false;
  Logger.log(() => ' LOADING APPLICATION '.centerLabel(80, '-'));
  await LocalStorageService.initializeStorage();

  FlutterError.onError = (FlutterErrorDetails details) {
    Logger.error(
        ' UNHANDELED FLUTTER ERROR '.centerLabel(80, '='), details.exception);
    FlutterError.dumpErrorToConsole(details);
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    Logger.error(' UNHANDELED ERROR '.centerLabel(80, '='), error);
    if (stack.toString().isNotEmpty) Logger.error('Error stack: $stack');
    return true;
  };

  Preferences.initPref();
  tz_latest.initializeTimeZones();
  tz.setLocalLocation(
      tz.getLocation(await FlutterNativeTimezone.getLocalTimezone()));

  final String jsonStr =
      await rootBundle.loadString('assets/json/symbol_pairs.json');
  final List<dynamic> jsonArr = jsonDecode(jsonStr) as List<dynamic>;
  for (final dynamic item in jsonArr) {
    SYMBOL_PAIRS.add(List.castFrom<dynamic, String>(item as List<dynamic>));
  }

  GetIt.I.registerSingleton<SymbolIcons>(SymbolIcons());
  await GetIt.I<SymbolIcons>().init('assets/json/symbol_icons.json');

  GetIt.I.registerSingleton<AppState>(AppState());
  await GetIt.I<AppState>().loadConfigs('assets/json/app_configs.json');

  GetIt.I.registerSingleton<UserState>(UserState());
  await GetIt.I<UserState>().init();

  GetIt.I
      .registerSingleton<SimultaneousTrdaingState>(SimultaneousTrdaingState());
  GetIt.I.registerSingleton<RemoteAPIManager>(RemoteAPIManager());
  GetIt.I.registerSingleton<PopupManager>(PopupManager());
  GetIt.I.registerSingleton<TutorialState>(TutorialState());
  GetIt.I.registerSingleton<LoginManager>(LoginManager());
  GetIt.I<RemoteAPIManager>().subscribe<proto.ProtoOASymbolByIdRes>(
      GetIt.I<UserState>().handleSymbolDetailsResponse);
  GetIt.I<RemoteAPIManager>()
      .subscribe<proto.ProtoOAExecutionEvent>(_handleExecutionEvent);
  GetIt.I<RemoteAPIManager>().subscribe<proto.ProtoOATrailingSLChangedEvent>(
      GetIt.I<UserState>().handlePositionTrailingStopEvent);
  GetIt.I<RemoteAPIManager>()
      .subscribe<proto.ProtoOASpotEvent>(GetIt.I<UserState>().handleSpotEvent);
  GetIt.I<RemoteAPIManager>()
      .subscribe<proto.ProtoOAGetPositionUnrealizedPnLRes>(
          GetIt.I<UserState>().handlePnlEvent);
  GetIt.I<RemoteAPIManager>().subscribe<proto.ProtoOAReconcileRes>(
      GetIt.I<UserState>().handleReconcileResponse);
  GetIt.I<RemoteAPIManager>().subscribe<proto.ProtoOASymbolChangedEvent>(
      GetIt.I<UserState>().handleSymbolChangedEvent);
  GetIt.I<RemoteAPIManager>().subscribe<proto.ProtoOATraderUpdatedEvent>(
      GetIt.I<UserState>().handleTraderUpdatedEvent);
  GetIt.I<RemoteAPIManager>().subscribe<proto.ProtoOAMarginChangedEvent>(
      GetIt.I<UserState>().handleMarginChangedEvent);

  GetIt.I<RemoteAPIManager>().connect();
  final storageService =
      LocalStorageService.getInstance<String>(boxName: 'trader_data');
  await storageService.init();
  var isInit = AppInitializer.instance.checkStoredData(storageService);
  runApp(MyApp(isInit: isInit));
}

void _handleExecutionEvent(proto.ProtoOAExecutionEvent event) {
  GetIt.I<UserState>().handleExecutionEvent(event);
  final int selectedTraderId = GetIt.I<UserState>().selectedTraderId;

  if (!GetIt.I<SimultaneousTrdaingState>()
          .isAccountPaired(event.ctidTraderAccountId) &&
      selectedTraderId != event.ctidTraderAccountId) return;

  if (event.order == null) return;

  final AppLocalizations l10n =
      AppLocalizations.of(navigatorKey.currentContext!)!;
  final proto.ProtoOAOrder oaOrder = event.order!;
  final bool isMarket = oaOrder.orderType == proto.ProtoOAOrderType.market;
  final bool isOrder = oaOrder.orderType == proto.ProtoOAOrderType.limit ||
      oaOrder.orderType == proto.ProtoOAOrderType.stop;
  final bool isSlTp =
      oaOrder.orderType == proto.ProtoOAOrderType.stopLossTakeProfit;
  final bool isFilled =
      event.executionType == proto.ProtoOAExecutionType.orderFilled ||
          event.executionType == proto.ProtoOAExecutionType.orderPartialFill;

  if (isMarket && oaOrder.isStopOut == true) {
    GetIt.I<PopupManager>().showPositionStopOut(l10n, event);
  } else if ((isMarket &&
          oaOrder.closingOrder == true &&
          event.executionType == proto.ProtoOAExecutionType.orderFilled) ||
      (isMarket &&
          event.position?.tradeData.volume == 0 &&
          event.executionType != proto.ProtoOAExecutionType.orderAccepted)) {
    if (ShowClose.instance.isShow)
      GetIt.I<PopupManager>().showPositionClosed(l10n, event);
  } else if (isOrder &&
      event.executionType == proto.ProtoOAExecutionType.orderCancelled) {
    if (ShowClose.instance.isShow)
      GetIt.I<PopupManager>().showPendingOrderWasCancelled(l10n, event);
  } else if (isOrder &&
      event.executionType == proto.ProtoOAExecutionType.orderRejected) {
    GetIt.I<PopupManager>().showPendingOrderRejected(l10n, event);
  } else if (isOrder &&
      event.executionType == proto.ProtoOAExecutionType.orderExpired) {
    GetIt.I<PopupManager>().showPendingOrderExpired(l10n, event);
  } else if (isOrder && isFilled) {
    GetIt.I<PopupManager>().handlePendingOrderExecutedEvent(l10n, event);
  } else if (isSlTp &&
      event.executionType == proto.ProtoOAExecutionType.orderFilled &&
      event.position?.tradeData.volume == 0) {
    GetIt.I<PopupManager>().showPositionClosed(l10n, event);
  } else if (isMarket &&
      event.executionType != proto.ProtoOAExecutionType.orderAccepted &&
      (oaOrder.closingOrder == true || event.position!.tradeData.volume == 0)) {
    Logger.log(() => 'position closed by tp/sl/ts'); // not fire
  }
}

class MyApp extends StatefulWidget {
  final bool isInit;
  const MyApp({super.key, required this.isInit});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    initAppInitializer();
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> initAppInitializer() async {
    if (widget.isInit) {
      await AppInitializer.instance.run();
      // setState(() {
      // });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      _onApplicationPaused();
    } else if (state == AppLifecycleState.resumed) {
      _onApplicationResumed();
    }
  }

  void _onApplicationPaused() {
    Logger.log(() => 'Application enter background mode');
    GetIt.I<AppState>().changeAppStatus(AppStatus.SLEEP);
    GetIt.I<RemoteAPIManager>().onAppPaused();
  }

  void _onApplicationResumed() {
    final AppState appState = GetIt.I<AppState>();
    if (appState.appStatus == AppStatus.ACTIVE) return;

    Logger.log(() => 'Application backs to active mode');
    appState.changeAppStatus(AppStatus.ACTIVE);
    log("${appState.appStatus}");
    GetIt.I<RemoteAPIManager>().onAppResumed();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<PopupManager>(
            create: (BuildContext context) => GetIt.I<PopupManager>()),
        ChangeNotifierProvider<AppState>(
            create: (BuildContext context) => GetIt.I<AppState>()),
        ChangeNotifierProvider<UserState>(
            create: (BuildContext context) => GetIt.I<UserState>()),
        ChangeNotifierProvider<TutorialState>(
            create: (BuildContext context) => GetIt.I<TutorialState>()),
      ],
      builder: (BuildContext context, Widget? child) {
        final AppState appState = context.watch<AppState>();
        THEME = THEMES[appState.themeType.index];
        return MaterialApp(
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'MT6',

          // supportedLocales: ExampleLocalization.delegate.supportedLocales,
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            ChartLocalization.delegate,
            ExampleLocalization.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: appState.locale,
          theme: THEME.theme,
          builder: (BuildContext context, Widget? child) {
            final Popup? popup = context.watch<PopupManager>().currentPopup;
            child ??= Container();

            if (popup != null) {
              return Stack(children: <Widget>[child, popup]);
            } else if (context.watch<AppState>().isUIBlocked) {
              return BlockWidget(child: child);
            }

            return child;
          },
          initialRoute:
              widget.isInit ? Home.ROUTE_NAME : LoginScreen.ROUTE_NAME,

          onGenerateRoute: (RouteSettings settings) {
            switch (settings.name) {
              case LoginScreen.ROUTE_NAME:
                CURRENT_ROUTE_NAME = LoginScreen.ROUTE_NAME;
                return MaterialPageRoute<void>(
                    builder: (BuildContext context) => const LoginScreen());

              case Home.ROUTE_NAME:
                CURRENT_ROUTE_NAME = Home.ROUTE_NAME;
                return MaterialPageRoute<void>(
                    builder: (BuildContext context) => Home());

              case AccountScreen.ROUTE_NAME:
                CURRENT_ROUTE_NAME = AccountScreen.ROUTE_NAME;
                return MaterialPageRoute<void>(
                    builder: (BuildContext context) => const AccountScreen());

              case ActivityScreen.ROUTE_NAME:
                CURRENT_ROUTE_NAME = ActivityScreen.ROUTE_NAME;
                return MaterialPageRoute<void>(
                    builder: (BuildContext context) => const ActivityScreen());

              case TradingRoomScreen.ROUTE_NAME:
                CURRENT_ROUTE_NAME = TradingRoomScreen.ROUTE_NAME;
                return MaterialPageRoute<void>(
                    builder: (BuildContext context) =>
                        const TradingRoomScreen());

              case LoginWebView.ROUTE_NAME:
                return MaterialPageRoute<String?>(
                    builder: (BuildContext context) => const LoginWebView());

              case BuySellScreen.ROUTE_NAME:
                final Map<String, dynamic> arguments =
                    settings.arguments as Map<String, dynamic>? ?? {};
                final int? stopLoss = arguments['stopLoss'] as int?;
                final int? takeProfit = arguments['takeProfit'] as int?;
                final bool? isBuy = arguments['isBuy'] == 1 ? true : false;
                final int? whenRetaIs = arguments['whenRetaIs'] as int?;
                final int? stopTrading = arguments['stopTrading'] as int?;
                final int? amount = arguments['amount'] as int?;
                final proto.OrderType orderType =
                    OrderTypeExtension.byName(arguments['order'] ?? "");

                return MaterialPageRoute<void>(
                    builder: (BuildContext context) => BuySellScreen(
                          stopLoss: stopLoss,
                          takeProfit: takeProfit,
                          isBuy: isBuy!,
                          amuont: amount,
                          orderType: orderType,
                          stopTrading: stopTrading,
                          whenRetaIs: whenRetaIs,
                        ));
              case EditOrderPositionScreen.ROUTE_NAME:
                final Map<String, dynamic> arguments =
                    settings.arguments as Map<String, dynamic>? ?? {};
                final int? orderId = arguments['orderId'] as int?;
                final bool isClose = arguments['isClose'] == 1 ? true : false;
                final int? positionId = arguments['positionId'] as int?;
                final int? stopLoss = arguments['stopLoss'] as int?;
                final int? takeProfit = arguments['takeProfit'] as int?;
                final bool? isBuy = arguments['isBuy'] == 1 ? true : false;
                final int? whenRetaIs = arguments['whenRetaIs'] as int?;
                final int? stopTrading = arguments['stopTrading'] as int?;

                return MaterialPageRoute<void>(
                    builder: (BuildContext context) => EditOrderPositionScreen(
                          orderId: orderId,
                          positionId: positionId,
                          isClose: isClose,
                          stopLoss: stopLoss,
                          takeProfit: takeProfit,
                          isBuy: isBuy!,
                          stopTrading: stopTrading,
                          whenRetaIs: whenRetaIs,
                        ));
            }

            return null;
          },
        );
      },
    );
  }
}
