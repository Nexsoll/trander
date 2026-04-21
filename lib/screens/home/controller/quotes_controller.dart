import 'dart:async';
import 'dart:convert';
import 'package:ctrader_example_app/services/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:ctrader_example_app/logger.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/symbols_tree.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/remote/proto.dart' as proto;
import 'package:ctrader_example_app/remote/remote_api_manager.dart';
import 'package:ctrader_example_app/remote/spot_sub_manager.dart';
import 'package:ctrader_example_app/states/tutorial_state.dart';
import 'package:ctrader_example_app/states/user_state.dart';

// Define the GetX Controller
class QuotesController extends GetxController {
  final ScrollController scrollController = ScrollController();
  final RxSet<int> visibleSymbols = <int>{}.obs;
  final RxInt selectedClassIndex = 0.obs;
  final RxInt selectedSymbolId = (-1).obs;
  final RxBool isScrolling = false.obs;
  final RxInt visibilityUpdTS = (-1).obs;
  Timer? subscribeDelay;
  late final LocalStorageService<String> _storageService;

  @override
  void onInit() {
    super.onInit();
    _initializeState();
  }

  @override
  void onClose() {
    lockRotation();
    scrollController.dispose();
    subscribeDelay?.cancel();
    super.onClose();
  }

  Future<void> _initializeState() async {
    final UserState userState = GetIt.I<UserState>();
    // Initialize storage first and wait for it
    await _initializeStorage();

    // Then load cached symbol
    if (userState.marketCategoryId < -100) {
      selectedClassIndex.value =
          userState.selectedTrader.tree.favoriteSymbolIds.isNotEmpty ? -1 : 0;
      selectAssetClass(selectedClassIndex.value);
    } else {
      selectAssetClass(userState.marketCategoryId, userState.marketSymbolId);
      Timer.run(() => scrollController.jumpTo(scrollOffsetForSelectedSymbol()));
    }

    unlockRotation();
  }

  Future<void> _initializeStorage() async {
    try {
      _storageService =
          LocalStorageService.getInstance<String>(boxName: 'trader_data');
    } catch (err) {
      Logger.error('Error initializing storage service', err);
    }
  }


  void selectSymbol(int id) {
    // final UserState userState = GetIt.I<UserState>();

    if (selectedSymbolId.value != id) {
      selectedSymbolId.value = id;
      GetIt.I<UserState>()
          .setMarketSelects(selectedClassIndex.value, selectedSymbolId.value);
    }
  }

  double scrollOffsetForSelectedSymbol() {
    const double symbolHeight = 129;
    const double titleHeight = 32;
    const double activityHeight = 41;
    final TraderData trader = GetIt.I<UserState>().selectedTrader;
    double offset = 0;

    if (selectedClassIndex.value == -1) {
      final Iterable<int> symbolIds = trader.tree.favoriteSymbolIds;
      for (final int id in symbolIds) {
        if (id == selectedSymbolId.value) return offset;

        final SymbolData? symbol = trader.tree.symbol(id);
        if (symbol != null && symbol.enabled) {
          offset += symbolHeight;
          offset += activityHeight *
              trader.positionsManager.activitiesBy(symbolId: id).length;
          offset += activityHeight *
              trader.ordersManager.activitiesBy(symbolId: id).length;
        }
      }
    } else {
      final AssetClassData assetClass =
          trader.tree.assetClasses.elementAt(selectedClassIndex.value);
      for (final SymbolCategoryData category in assetClass.categories) {
        if (category.hasEnabledSymbols && assetClass.categories.length > 1)
          offset += titleHeight;

        if (!category.isCollapsed && category.hasEnabledSymbols) {
          for (final SymbolData symbol in category.symbols) {
            if (symbol.id == selectedSymbolId.value) return offset;

            if (symbol.enabled) {
              offset += symbolHeight;
              offset += activityHeight *
                  trader.positionsManager
                      .activitiesBy(symbolId: symbol.id)
                      .length;
              offset += activityHeight *
                  trader.ordersManager.activitiesBy(symbolId: symbol.id).length;
            }
          }
        }
      }
    }

    return 0;
  }

  void selectAssetClass(int index, [int? symbolId]) {
    if (selectedClassIndex.value != index) {
      visibleSymbols.clear();
      selectedClassIndex.value = index;

      final UserState userState = GetIt.I<UserState>();
      List<int> symbolIds;
      if (selectedClassIndex.value == -1) {
        symbolIds = userState.selectedTrader.tree.favoriteSymbolIds.toList();
        selectedSymbolId.value =
            symbolId != null && symbolIds.contains(symbolId)
                ? symbolId
                : symbolIds.isNotEmpty
                    ? symbolIds.first
                    : -1;
      } else {
        final AssetClassData assetClass = userState
            .selectedTrader.tree.assetClasses
            .elementAt(selectedClassIndex.value);
        symbolIds = assetClass.symbols.map((SymbolData e) => e.id).toList();
        SymbolData? initialSymbol;
        try {
          initialSymbol = assetClass.categories
              .expand((SymbolCategoryData category) => category.symbols)
              .firstWhere((SymbolData symbol) => symbol.enabled);
        } catch (e) {
          initialSymbol = null;
        }

        selectedSymbolId.value = symbolId != null &&
                symbolIds.contains(symbolId)
            ? symbolId
            : initialSymbol?.id ??
                -1; // Handle case where no symbol is enabled in the category
      }

      userState.setMarketSelects(
          selectedClassIndex.value, selectedSymbolId.value);
    }
  }

  void onTapAssetClassItem(int index) {
    if (scrollController.hasClients) scrollController.jumpTo(0);
    selectAssetClass(index);
  }

  void unlockRotation() {
    SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.landscapeRight,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  void lockRotation() {
    SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitDown,
      DeviceOrientation.portraitUp,
    ]);
  }

  void disableRotationNotification() {
    GetIt.I<TutorialState>()
        .finishStep(TutorialSteps.chartRotation, withPause: true);
  }

  void scrollStarted() {
    isScrolling.value = true;
  }

  void scrollFinished() {
    isScrolling.value = false;
  }

  void updateSubscriptions() {
    subscribeDelay ??=
        Timer.periodic(const Duration(milliseconds: 100), (Timer timer) async {
      if (isScrolling.value) return;

      if (DateTime.now().millisecondsSinceEpoch - visibilityUpdTS.value > 300) {
        timer.cancel();
        subscribeDelay = null;

        await _unsubscribeFromInvisibleSymbols();
        await subscribeForVisibleSymbols();
      }
    });
  }

  Future<void> _unsubscribeFromInvisibleSymbols() async {
    final UserState userState = GetIt.I<UserState>();
    if (userState.selectedTraderId < 0) return;

    try {
      final TraderData trader = userState.selectedTrader;
      final SpotSubscriptionManager manager = GetIt.I<RemoteAPIManager>()
          .getSpotSubscriptionManager(demo: trader.demo);
      final Iterable<int> symbols;
      // Accessing mounted is not needed in GetX Controller, as controller lifecycle is managed separately
      symbols = manager.subscribedSymbols.where((int id) =>
          id != selectedSymbolId.value && !visibleSymbols.contains(id));

      await manager.unsubscribe(trader.id, symbols.toList());
    } on proto.ProtoOAErrorRes catch (err) {
      Logger.log(() =>
          'Server error at symbol unsubsription process: #${err.errorCode}:${err.description}');
    } catch (err) {
      Logger.error('Error occurred at symbol unsubscription process', err);
    }
  }

  Future<void> subscribeForVisibleSymbols() async {
    final TraderData trader = GetIt.I<UserState>().selectedTrader;
    final RemoteAPIManager remoteManager = GetIt.I<RemoteAPIManager>();
    if (!remoteManager.getAPI(demo: trader.demo).isAutorized) return;

    try {
      await trader.subscriptionManagerApi
          .subscribe(trader.id, visibleSymbols.toList());

      final Iterable<int> symbols = visibleSymbols
          .where((int id) => trader.tree.symbol(id)?.details?.data == null);
      if (symbols.isNotEmpty) {
        await remoteManager
            .getAPI(demo: trader.demo)
            .sendSymbolById(trader.id, symbols.toList());

        // حفظ بيانات العملات المرئية في التخزين المحلي
        for (final symbolId in visibleSymbols) {
          final symbol = trader.tree.symbol(symbolId);
          if (symbol != null && symbol.details?.data != null) {
            await saveSymbolData(symbol);
          }
        }
      }
    } on proto.ProtoOAErrorRes catch (e) {
      Logger.log(() =>
          'Server error at symbol subscription process: #${e.errorCode}:${e.description}');
    } catch (err) {
      Logger.error('Error occurred at symbol subscription process', err);
    }
  }

  // تحسين دالة حفظ بيانات العملة
  Future<void> saveSymbolData(SymbolData symbol) async {
    try {
      if (symbol.details?.data != null) {
        final symbolData = {
          'symbolId': symbol.id,
          'symbolName': symbol.name,
          'enabled': symbol.enabled,
          'bid': symbol.bid,
          'ask': symbol.ask,
          'sessionClose': symbol.sessionClose,
          'details': {
            'digits': symbol.details!.data.digits,
            'pipPosition': symbol.details!.data.pipPosition,
            'measurementUnits': symbol.details!.data.measurementUnits,
            'minVolume': symbol.details!.data.minVolume,
            'maxVolume': symbol.details!.data.maxVolume,
            'stepVolume': symbol.details!.data.stepVolume,
          }
        };
        // log("---------------------------------------${ jsonEncode(symbolData)}");
        // تأكد من أن المفاتيح كلها من نوع String
        await _storageService.save(
            symbol.id.toString(), jsonEncode(symbolData));
        // Logger.log(() => 'تم حفظ بيانات العملة: ${symbol.name}');
      }
    } catch (err) {
      Logger.error('خطأ في حفظ بيانات العملة: ${symbol.name}', err);
    }
  }

  void toggleCategory(int categoryId) =>
      GetIt.I<UserState>().toggleCategoryCollapse(categoryId);

  void onVisibilityChanged(VisibilityInfo info, SymbolData symbol) {
    // print(info.visibleFraction);
    // print(info.toString());

    if (info.visibleFraction > 0) {
      visibleSymbols.add(symbol.id);
    } else {
      visibleSymbols.remove(symbol.id);
    }
    visibilityUpdTS.value = DateTime.now().millisecondsSinceEpoch;
    updateSubscriptions();
  }

  void onChangeSymbollMenu(SymbolData symbol) {
    if (!visibleSymbols.contains(symbol.id)) {
      visibleSymbols.add(symbol.id);
    } else {
      visibleSymbols.remove(symbol.id);
    }
    visibilityUpdTS.value = DateTime.now().millisecondsSinceEpoch;
    updateSubscriptions();
  }

  // إضافة دالة لتحديث بيانات العملات عند تغير الأسعار
  void updateSymbolPrices(int symbolId, double? bid, double? ask) {
    try {
      final symbol = GetIt.I<UserState>().selectedTrader.tree.symbol(symbolId);
      if (symbol != null && (bid != null || ask != null)) {
        // تحديث البيانات في الذاكرة
        if (bid != null)
          symbol.bid =
              SymbolData.systemRateFromHumanic(bid); // Remove type casting
        if (ask != null)
          symbol.ask =
              SymbolData.systemRateFromHumanic(ask); // Remove type casting

        // تحديث التغيرات اليومية
        if (symbol.bid != null && symbol.sessionClose != null) {
          symbol.dailyChangePips = symbol.bid! - symbol.sessionClose!;
          symbol.dailyChangePercents =
              symbol.dailyChangePips / symbol.sessionClose!;
        }

        // حفظ البيانات المحدثة محلياً
        saveSymbolData(symbol);
      }
    } catch (err) {
      Logger.error('خطأ في تحديث أسعار العملة', err);
    }
  }
}
