import 'dart:developer';

import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/screens/home/controller/quotes_controller.dart';
import 'package:ctrader_example_app/services/local_storage_service.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'dart:convert';
import 'package:ctrader_example_app/logger.dart';
import 'package:ctrader_example_app/remote/remote_api.dart';
import 'package:ctrader_example_app/remote/remote_api_manager.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import 'package:ctrader_example_app/remote/proto.dart' as proto;

class AppInitializer {
  static final AppInitializer instance = AppInitializer._internal();

  AppInitializer._internal();
  Future<LocalStorageService> makeObjStorge(String title) async {
    final storageService =
        LocalStorageService.getInstance<String>(boxName: title);
    await storageService.init();
    return storageService;
  }

  Future<bool> run() async {
    var _storageService = await makeObjStorge("trader_data");
    final tokens = _getStoredTokens(_storageService);
    final tradersListJson = _storageService.get('traders_list');

    if (tokens == null || tradersListJson == null) return false;

    final userState = GetIt.I<UserState>();
    final remoteApiMngr = GetIt.I<RemoteAPIManager>();
    userState.isLogining = true;

    try {
      final demoAPI = remoteApiMngr.getAPI(demo: true);
      final liveAPI = remoteApiMngr.getAPI(demo: false);

      final accountsResp =
          await _getAuthorizedAccounts(demoAPI, tokens.accessToken);
      log("-------------------------------------------------${accountsResp.ctidTraderAccount.first.ctidTraderAccountId}----------------${accountsResp.accessToken}");

      userState.cacheAccountToken(accountsResp.accessToken);

      for (final traderAcc in accountsResp.ctidTraderAccount) {
        if (ONLY_DEMO && traderAcc.isLive == true) continue;

        final api = traderAcc.isLive == true ? liveAPI : demoAPI;
        final isAuthorized = await _authorizeAccount(api, traderAcc, userState);
        // log("-----------------------------------------------------------------${isAuthorized}");
        if (!isAuthorized) continue;

        final traderResp =
            await api.sendTraderReq(traderAcc.ctidTraderAccountId);
        userState.addTrader(traderAcc.isLive == true, traderResp.trader);

        final trader = userState.trader(traderAcc.ctidTraderAccountId)!;
        final success = _restoreTraderData(trader, _storageService);
        if (!success) return false;

        await api.sendReconcileReq(trader.id);
        userState.restoreTraderFavorites(trader.id);
        userState.restoreCollapsedCategories(trader.id);
      }
      final int? selectedTraderId = await userState.restoreSelectedTrader();
      TraderData? trader = userState.trader(selectedTraderId ?? -1);
      if (trader == null) {
        final List<TraderData> traders = userState.traders.toList();
        traders.sort((TraderData a, TraderData b) {
          if (a.accountType == proto.ProtoOAAccountType.spreadBetting) {
            return -1;
          } else if (b.accountType == proto.ProtoOAAccountType.spreadBetting) {
            return 1;
          } else if (a.accessRights != b.accessRights) {
            return b.accessRights.index - a.accessRights.index;
          } else if (a.accountType != b.accountType) {
            return b.accountType.index - a.accountType.index;
          } else {
            return a.login - b.login;
          }
        });
        trader = traders.last;
      }
      if (trader.accessRights != proto.ProtoOAAccessRights.noLogin) {
        userState.selectTrader(trader.id);
        remoteApiMngr.startPnlUpdateTimer();
        userState.updateTrader(trader.demo, trader);
        Get.find<QuotesController>().updateSubscriptions();
        if (Get.isRegistered<DerivController>()) {
          var chartController = Get.find<DerivController>();
          chartController.updateTrader();
          userState.closedTradesLoader.hasMoreData = true;
          // userState.closedTradesLoader.isLoading = false;
          userState.loadClosedTrades();
          await Future.delayed(Duration(seconds: 1));
          await chartController.changeSymbol(chartController.symbol.value);
        }
      }

      return true;
    } catch (e) {
      log('Error during app initialization $e +++++++++++++++++++++++++++++++++++++++++++++');
      return false;
    }
  }

  _Tokens? _getStoredTokens(LocalStorageService _storageService) {
    final accessToken = _storageService.get('access_token');
    final refreshToken = _storageService.get('refresh_token');
    if (accessToken == null || refreshToken == null) return null;
    return _Tokens(accessToken, refreshToken);
  }

  Future<proto.ProtoOAGetAccountListByAccessTokenRes> _getAuthorizedAccounts(
    RemoteApi api,
    String accessToken,
  ) async {
    int counter = 0;
    while (!api.isAutorized && counter < 60) {
      counter++;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return await api.getAccountListByAccessTokenReq(accessToken);
  }

  Future<bool> _authorizeAccount(
    RemoteApi api,
    proto.ProtoOACtidTraderAccount traderAcc,
    UserState userState,
  ) async {
    try {
      await api.autorizeAccount(traderAcc.ctidTraderAccountId);
      return true;
    } catch (e) {
      userState.addBlockedAccount(traderAcc);
      if (e is proto.ProtoOAErrorRes) {
        Logger.log(() => jsonEncode(e.$payload()).toString());
      } else {
        Logger.error('Error occurred during account authorization', e);
      }
      return false;
    }
  }

  bool _restoreTraderData(
      TraderData trader, LocalStorageService _storageService) {
    final assets = _storageService.get('assets');
    final assetClasses = _storageService.get('assets_classes');
    final categories = _storageService.get('categories');
    final symbols = _storageService.get('symbols');

    if ([assets, assetClasses, categories, symbols].contains(null))
      return false;

    trader.tree.handleAssetsResponse(
      (jsonDecode(assets!) as List)
          .map((e) => proto.ProtoOAAsset.$parse(e))
          .toList(),
    );
    trader.tree.handleAssetClassResponse(
      (jsonDecode(assetClasses!) as List)
          .map((e) => proto.ProtoOAAssetClass.$parse(e))
          .toList(),
    );
    trader.tree.handleSymbolCategoryResponse(
      (jsonDecode(categories!) as List)
          .map((e) => proto.ProtoOASymbolCategory.$parse(e))
          .toList(),
    );
    trader.tree.handleSymbolsResponse(
      (jsonDecode(symbols!) as List)
          .map((e) => proto.ProtoOALightSymbol.$parse(e))
          .toList(),
    );

    return true;
  }

  bool checkStoredData(LocalStorageService storageService) {
    final UserState userState = GetIt.I<UserState>();
    final String? tradersListJson = storageService.get('traders_list');
    final String? accessToken = storageService.get('access_token');
    final String? refreshToken = storageService.get('refresh_token');
    if (tradersListJson != null &&
        accessToken != null &&
        refreshToken != null) {
      try {
        // استعادة التوكن
        final Map<String, dynamic> tokens = {
          'accessToken': accessToken,
          'refreshToken': refreshToken,
        };
        userState.cacheATJSONString(jsonEncode(tokens));
        userState.cacheAccountToken(accessToken);

        final String? assetsListJson = storageService.get('assets');
        final String? assetsClassesistJson =
            storageService.get('assets_classes');
        final String? categoriesistJson = storageService.get('categories');
        final String? symbolsListJson = storageService.get('symbols');
        // استعادة بيانات المتداولين من التخزين المحلي
        final List<dynamic> tradersList = jsonDecode(tradersListJson);
        for (final traderJson in tradersList) {
          final Map<String, dynamic> traderMap = traderJson;
          final int traderId = traderMap['ctidTraderAccountId'];
          if (userState.trader(traderId) == null) {
            final mockTrader = proto.ProtoOATrader.$fromMap(traderMap);
            bool isDemo = traderMap['demo'] as bool? ?? false;
            userState.addTrader(!isDemo, mockTrader);
          }
        }

        // استعادة المتداول المحدد وبياناته من التخزين المحلي
        final String? selectedTraderIdStr =
            storageService.get('selected_trader_id');
        if (selectedTraderIdStr == null) return false;
        final int selectedTraderId = int.parse(selectedTraderIdStr);
        userState.selectTrader(selectedTraderId);

        final TraderData trader = userState.trader(selectedTraderId)!;

        // استعادة بيانات الأصول والرموز من التخزين المحلي
        if (assetsListJson == null) return false;
        final List<dynamic> assetsList = jsonDecode(assetsListJson);
        trader.tree.handleAssetsResponse(
            assetsList.map((e) => proto.ProtoOAAsset.$parse(e)).toList());

        if (assetsClassesistJson == null) return false;
        final List<dynamic> assetClassesList = jsonDecode(assetsClassesistJson);
        trader.tree.handleAssetClassResponse(assetClassesList
            .map((e) => proto.ProtoOAAssetClass.$parse(e))
            .toList());

        if (categoriesistJson == null) return false;
        final List<dynamic> categoriesList = jsonDecode(categoriesistJson);
        trader.tree.handleSymbolCategoryResponse(categoriesList
            .map((e) => proto.ProtoOASymbolCategory.$parse(e))
            .toList());

        if (symbolsListJson == null) return false;
        final List<dynamic> symbolsList = jsonDecode(symbolsListJson);
        trader.tree.handleSymbolsResponse(symbolsList
            .map((e) => proto.ProtoOALightSymbol.$parse(e))
            .toList());

        return true;
      } catch (e) {
        Logger.error('Error connecting to API', e);
        return false;
      }
    }
    return false;
  }
}

class _Tokens {
  final String accessToken;
  final String refreshToken;

  _Tokens(this.accessToken, this.refreshToken);
}
