import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/logger.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/popups/popup.dart';
import 'package:ctrader_example_app/popups/popup_manager.dart';
import 'package:ctrader_example_app/remote/proto.dart' as proto;
import 'package:ctrader_example_app/remote/remote_api.dart';
import 'package:ctrader_example_app/remote/remote_api_manager.dart';
import 'package:ctrader_example_app/services/local_storage_service.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:ctrader_example_app/utils.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart';

class LoginManager {
  static final LoginManager _instance = LoginManager._internal();
  factory LoginManager() {
    return _instance;
  }
  LoginManager._internal();
  bool _isProcessingLogin = false;
  String _currentLoginStatus = '';
  bool get isProcessingLogin => _isProcessingLogin;
  String get currentLoginStatus => _currentLoginStatus;
  final StreamController<LoginState> _loginStateController =
      StreamController<LoginState>.broadcast();
  Stream<LoginState> get loginStateStream => _loginStateController.stream;
  void dispose() {
    _loginStateController.close();
  }

  Future<bool> performLogin(BuildContext context,
      {String? authCode, AppLocalizations? l10n}) async {
    final AppState appState = GetIt.I<AppState>();
    final UserState userState = GetIt.I<UserState>();
    final RemoteAPIManager remoteApiMngr = GetIt.I<RemoteAPIManager>();
    // Use provided l10n or get from context
    final AppLocalizations localizations =
        l10n ?? AppLocalizations.of(context)!;
    if (_isProcessingLogin) return false;

    _isProcessingLogin = true;
    _updateState(LoginState(
        isBlocked: true,
        blockUiLabel: localizations.waitPlease,
        isCompleted: false,
        hasError: false));

    try {
      String? at = userState.atJSONString;
      log("*******************************************${at}****************");

      if (at == null) {
        if (authCode == null || authCode.isEmpty) {
          _isProcessingLogin = false;
          _updateState(LoginState(
              isBlocked: false, isCompleted: false, hasError: false));
          return false;
        }

        at = await _getAccessToken(context, authCode, appState);
        if (at == null) {
          _isProcessingLogin = false;
          _updateState(
              LoginState(isBlocked: false, isCompleted: false, hasError: true));
          return false;
        }
        userState.cacheATJSONString(at);
      }
      // Parse access token
      Map<String, dynamic> jsonAT = jsonDecode(at) as Map<String, dynamic>;

      // Get API instances
      final RemoteApi demoAPI = remoteApiMngr.getAPI(demo: true);
      final RemoteApi liveAPI = remoteApiMngr.getAPI(demo: false);

      // Wait for demo API to be authorized
      if (!await _waitForAuthorization(demoAPI)) {
        GetIt.I<PopupManager>().showPopup(
            title: localizations.errorOccurred,
            message: localizations.someErrorOccuredTryLater);
        _isProcessingLogin = false;
        _updateState(
            LoginState(isBlocked: false, isCompleted: false, hasError: true));
        return false;
      }

      // Get account list
      proto.ProtoOAGetAccountListByAccessTokenRes? accountsResp;
      try {
        accountsResp =
            await _getAccountList(context, demoAPI, jsonAT, userState);
        if (accountsResp == null) {
          _isProcessingLogin = false;
          _updateState(
              LoginState(isBlocked: false, isCompleted: false, hasError: true));
          return false;
        }
      } catch (e) {
        if (e is proto.ProtoOAErrorRes &&
            e.errorCode == 'CH_ACCESS_TOKEN_INVALID') {
          // Need to get new token by refreshToken
          at = await _refreshToken(context, jsonAT, appState);
          if (at == null) {
            _isProcessingLogin = false;
            _updateState(LoginState(
                isBlocked: false, isCompleted: false, hasError: true));
            return false;
          }

          jsonAT = jsonDecode(at) as Map<String, dynamic>;
          userState.cacheATJSONString(at);
          accountsResp = await demoAPI
              .getAccountListByAccessTokenReq(jsonAT['accessToken'] as String);
          userState.cacheAccountToken(accountsResp.accessToken);
        } else {
          rethrow;
        }
      }

      // Check if any accounts are available
      if (accountsResp.ctidTraderAccount.isEmpty) {
        GetIt.I<PopupManager>().showPopup(
            title: localizations.noAccounts,
            message: localizations.noAccountsFoundVerifyEmail);
        _isProcessingLogin = false;
        _updateState(
            LoginState(isBlocked: false, isCompleted: false, hasError: true));
        return false;
      }

      // Load trader data for each account
      for (final proto.ProtoOACtidTraderAccount traderAcc
          in accountsResp.ctidTraderAccount) {
        if (ONLY_DEMO && traderAcc.isLive == true) continue;

        _updateState(LoginState(
            isBlocked: true,
            blockUiLabel:
                localizations.loadingDataForAcc(traderAcc.traderLogin ?? 0),
            isCompleted: false,
            hasError: false));

        if (!await _loadTraderData(
            context, traderAcc, liveAPI, demoAPI, userState)) {
          continue;
        }
      }

      // Handle special cases and show appropriate messages
      if (!await _handleSpecialCases(context, userState, appState)) {
        _isProcessingLogin = false;
        _updateState(
            LoginState(isBlocked: false, isCompleted: false, hasError: true));
        return false;
      }

      // Login successful
      _isProcessingLogin = false;
      _updateState(
          LoginState(isBlocked: false, isCompleted: true, hasError: false));
      remoteApiMngr.startPnlUpdateTimer();
      return true;
    } catch (err) {
      if (err is proto.ProtoOAErrorRes) {
        Logger.log(() => 'Server error: #${err.errorCode}: ${err.description}');
      } else {
        Logger.error('Unhandled error occurred at login process', err);
      }

      userState.onLogedOut();
      if (err != 'SOCKET_CLOSED' && err != 'NO_ACCESS') {
        GetIt.I<PopupManager>().showSomeErrorOccurred(localizations);
      }

      _isProcessingLogin = false;
      _updateState(
          LoginState(isBlocked: false, isCompleted: false, hasError: true));
      return false;
    }
  }

  // Helper method to get access token
  Future<String?> _getAccessToken(
      BuildContext context, String authCode, AppState appState) async {
    final Map<String, String> params = <String, String>{
      'code': authCode,
      'grant_type': 'authorization_code',
      'redirect_uri': 'https://login.confirm',
      'client_id': appState.clientID,
      'client_secret': appState.clientSecret,
    };

    final Uri url = Uri.http(appState.remoteURL, '/apps/token', params);
    final Response tokenResp = await get(url);

    if (tokenResp.statusCode != 200) {
      Logger.error(tokenResp.body);
      return null;
    }

    final Map<String, dynamic> jsonResp =
        jsonDecode(tokenResp.body) as Map<String, dynamic>;
    if (jsonResp['errorCode'] != null) {
      GetIt.I<PopupManager>().showError(AppLocalizations.of(context)!,
          '${jsonResp['errorCode']} ${jsonResp['description']}');
      return null;
    }

    return tokenResp.body;
  }

  // Helper method to wait for API authorization
  Future<bool> _waitForAuthorization(RemoteApi api) async {
    int counter = 0;
    while (!api.isAutorized && counter < 60) {
      counter++;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return api.isAutorized;
  }

// Helper method to get account list
  Future<proto.ProtoOAGetAccountListByAccessTokenRes?> _getAccountList(
      BuildContext context,
      RemoteApi demoAPI,
      Map<String, dynamic> jsonAT,
      UserState userState) async {
    final accountsResp = await demoAPI
        .getAccountListByAccessTokenReq(jsonAT['accessToken'] as String);
    userState.cacheAccountToken(accountsResp.accessToken);

    // Filter accounts to keep only IQFX accounts
    final originalAccountCount = accountsResp.ctidTraderAccount.length;
    final filteredAccounts = accountsResp.ctidTraderAccount
        .where((account) => account.brokerTitleShort.toLowerCase() == 'iqfx')
        .toList();

    if (filteredAccounts.isEmpty) {
      // Clear stored data if no IQFX accounts found
      userState.cacheATJSONString(null);
      userState.cacheAccountToken("");
      userState.onLogedOut();

      GetIt.I<PopupManager>().showPopup(
        title: 'Access Restricted',
        message:
            'This application is exclusively for IQFX traders only. Please use an IQFX trading account to access this application.',
      );
      return null;
    } else if (filteredAccounts.length < originalAccountCount) {
      // Show notification about filtered accounts
      GetIt.I<PopupManager>().showPopup(
        title: 'Non-IQFX Accounts Filtered',
        message:
            'Some of your accounts were not loaded as they are not IQFX accounts. Only IQFX accounts are supported in this application.',
      );
    }

    // Replace original accounts list with filtered list
    accountsResp.ctidTraderAccount.clear();
    accountsResp.ctidTraderAccount.addAll(filteredAccounts);
    Logger.log(() => 'Account List Response:');

    return accountsResp;
  }

  // Helper method to refresh token
  Future<String?> _refreshToken(BuildContext context,
      Map<String, dynamic> jsonAT, AppState appState) async {
    final Map<String, String> params = <String, String>{
      'refresh_token': jsonAT['refreshToken'] as String,
      'grant_type': 'refresh_token',
      'redirect_uri': 'https://login.confirm',
      'client_id': appState.clientID,
      'client_secret': appState.clientSecret,
    };

    final Uri url = Uri.http(appState.remoteURL, '/apps/token', params);
    final Response tokenResp = await get(url);

    if (tokenResp.statusCode != 200) return null;

    final String at = tokenResp.body;
    final Map<String, dynamic> newJsonAT =
        jsonDecode(at) as Map<String, dynamic>;

    if (newJsonAT['errorCode'] != null) {
      GetIt.I<UserState>().cacheATJSONString(null);
      return null;
    }

    return at;
  }

  // Helper method to load trader data
  Future<bool> _loadTraderData(
      BuildContext context,
      proto.ProtoOACtidTraderAccount traderAcc,
      RemoteApi liveAPI,
      RemoteApi demoAPI,
      UserState userState) async {
    final RemoteApi traderRemoteAPI =
        traderAcc.isLive == true ? liveAPI : demoAPI;

    try {
      await traderRemoteAPI.autorizeAccount(traderAcc.ctidTraderAccountId);
    } catch (e) {
      userState.addBlockedAccount(traderAcc);
      if (e is proto.ProtoOAErrorRes) {
        Logger.log(() => jsonEncode(e.$payload()).toString());
      } else {
        Logger.error('Error occurred at trader account authenthification', e);
      }
      log("------------------------------------------------------${e.toString()}-");

      return false;
    }
    //)
    // Get trader info
    final proto.ProtoOATraderRes traderResp =
        await traderRemoteAPI.sendTraderReq(traderAcc.ctidTraderAccountId);
    userState.addTrader(traderAcc.isLive == true, traderResp.trader);

    final TraderData trader = userState.trader(traderAcc.ctidTraderAccountId)!;
    trader.name = traderAcc.brokerTitleShort;
    var save1 = await makeObjStorge("trader_data");

    // Load assets
    final proto.ProtoOAAssetListRes assetsResp =
        await traderRemoteAPI.sendAssetListReq(trader.id);
    trader.tree.handleAssetsResponse(assetsResp.asset);
    save1.save(
        "assets",
        jsonEncode(assetsResp.asset
            .map(
              (e) => e.$toJson(),
            )
            .toList()));
    // Load asset classes
    final proto.ProtoOAAssetClassListRes assetClassResp =
        await traderRemoteAPI.sendAssetClassListReq(trader.id);
    trader.tree.handleAssetClassResponse(assetClassResp.assetClass);
    save1.save(
        "assets_classes",
        jsonEncode(assetClassResp.assetClass
            .map(
              (e) => e.$payload(),
            )
            .toList()));
    // Load symbol categories
    final proto.ProtoOASymbolCategoryListRes symbolCategoryResp =
        await traderRemoteAPI.sendSymbolCategoryListReq(trader.id);
    trader.tree.handleSymbolCategoryResponse(symbolCategoryResp.symbolCategory);
    save1.save(
        "categories",
        jsonEncode(symbolCategoryResp.symbolCategory
            .map(
              (e) => e.$payload(),
            )
            .toList()));

    // Load symbols
    final proto.ProtoOASymbolsListRes symbolsResp =
        await traderRemoteAPI.sendSymbolsListReq(trader.id);
    trader.tree.handleSymbolsResponse(symbolsResp.symbol);
    save1.save(
        "symbols",
        jsonEncode(symbolsResp.symbol
            .map(
              (e) => e.$payload(),
            )
            .toList()));

    await traderRemoteAPI.sendReconcileReq(trader.id);

    // Restore user preferences
    userState.restoreTraderFavorites(trader.id);
    userState.restoreCollapsedCategories(trader.id);

    return true;
  }

  // Helper method to handle special cases after loading all traders
  Future<bool> _handleSpecialCases(
      BuildContext context, UserState userState, AppState appState) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    // Save trader data to local storage after successful login
    await saveTraderData(userState);

    if (userState.traders.isEmpty && ONLY_DEMO) {
      await GetIt.I<PopupManager>().showPopup(
          title: l10n.demoAccountRequired, message: l10n.loginWithDemoAccount);
      logout(context);
      return false;
    } else if (userState.traders.isEmpty && userState.hasBlockedAccounts) {
      GetIt.I<PopupManager>().showPopup(
          title: l10n.noAccess, message: l10n.noAccessToTradingContactBroker);
      throw 'NO_ACCESS';
    } else if (userState.traders.isEmpty) {
      GetIt.I<PopupManager>().showSomeErrorOccurred(l10n);
      return false;
    }

    // Select appropriate trader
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

    // Show warning for multiple accounts
    if (!appState.moreAccountsWarnPopupShowed &&
        (userState.traders.length > 1 ||
            trader.accessRights != proto.ProtoOAAccessRights.fullAccess)) {
      userState.selectTrader(userState.traders.first.id);
      // appState.setMoreAccountsWarnPopupShowed();

      // await GetIt.I<PopupManager>()
      //     .showTraderSelection(l10n, trader, userState.traders.length > 1);
    }

    // Handle spread betting account
    if (trader.accountType == proto.ProtoOAAccountType.spreadBetting) {
      final PopupResult result = await GetIt.I<PopupManager>()
          .showTraderSelection(l10n, trader, false);
      if (result.agree) {
        openUrlInBrowser('https://www.spotware.com/featured-ctrader-brokers');
      }
    } else if (trader.accessRights != proto.ProtoOAAccessRights.noLogin) {
      userState.selectTrader(userState.traders.first.id);
      return true;
    }

    return false;
  }

  // Helper method to update state and notify listeners
  void _updateState(LoginState state) {
    _loginStateController.add(state);
  }

  // Method to save trader data to local storage
  Future<void> saveTraderData(UserState userState) async {
    try {
      final storageService =
          LocalStorageService.getInstance<String>(boxName: 'trader_data');

      // Save access token and refresh token with null safety
      if (userState.atJSONString?.isNotEmpty ?? false) {
        try {
          final Map<String, dynamic> tokens =
              jsonDecode(userState.atJSONString!) as Map<String, dynamic>;
          if (tokens['accessToken'] != null && tokens['refreshToken'] != null) {
            await storageService.save(
                'access_token', tokens['accessToken'] as String);
            await storageService.save(
                'refresh_token', tokens['refreshToken'] as String);
          }
        } catch (e) {
          Logger.error('Error parsing tokens JSON', e);
        }
      }

      // Convert traders to JSON and save with validation
      if (userState.traders.isNotEmpty) {
        final List<Map<String, dynamic>> tradersJson = [];
        for (final trader in userState.traders) {
          if (trader != null) {
            try {
              final traderJson = trader.toJson();
              if (traderJson.isNotEmpty) {
                tradersJson.add(traderJson);
              }
            } catch (e) {
              Logger.error('Error converting trader to JSON', e);
            }
          }
        }

        if (tradersJson.isNotEmpty) {
          await storageService.save('traders_list', jsonEncode(tradersJson));
        }
      }

      // Save selected trader ID with validation
      final selectedId = userState.selectedTraderId;
      if (selectedId != null && selectedId > -1) {
        await storageService.save('selected_trader_id', selectedId.toString());
      }

      Logger.log(() =>
          'Trader data saved successfully: ${userState.traders.length} traders');
    } catch (e) {
      Logger.error('Error saving trader data', e);
    }
  }

  // Method to load trader data from local storage
  Future<void> loadSavedTraderData(UserState userState) async {
    try {
      // Get storage service instance
      final storageService =
          LocalStorageService.getInstance<String>(boxName: 'trader_data');
      final String? tradersListJson = storageService.get('traders_list');
      final String? accessToken = storageService.get('access_token');
      final String? refreshToken = storageService.get('refresh_token');

      if (tradersListJson != null &&
          tradersListJson.isNotEmpty &&
          accessToken != null &&
          refreshToken != null) {
        final List<dynamic> tradersList =
            jsonDecode(tradersListJson) as List<dynamic>;
        for (final traderJson in tradersList) {
          try {
            final Map<String, dynamic> traderMap =
                traderJson as Map<String, dynamic>;
            final int traderId = traderMap['ctidTraderAccountId'] as int;
            if (userState.trader(traderId) == null) {
              final proto.ProtoOATrader mockTrader =
                  proto.ProtoOATrader.$fromMap(traderMap);
              userState.addTrader(
                  traderMap['demo'] as bool? ?? false, mockTrader);
              final TraderData? addedTrader = userState.trader(traderId);
              if (addedTrader != null) {
                addedTrader.pnl = traderMap['pnl'] as int? ?? 0;
                addedTrader.margin = traderMap['margin'] as int? ?? 0;
              }
            }
          } catch (e) {
            Logger.error('Error restoring trader from JSON', e);
          }
        }
        final Map<String, dynamic> tokens = {
          'accessToken': accessToken,
          'refreshToken': refreshToken,
        };
        userState.cacheATJSONString(jsonEncode(tokens));
        // Restore selected trader ID
        final String? selectedTraderIdStr =
            storageService.get('selected_trader_id');
        if (selectedTraderIdStr != null) {
          final int? selectedTraderId = int.tryParse(selectedTraderIdStr);
          if (selectedTraderId != null) {
            userState.selectTrader(selectedTraderId);
          }
        }

        // Check if a trader is selected before trying to access it
        final TraderData? selectedTrader = userState.selectedTraderId != null
            ? userState.trader(userState.selectedTraderId)
            : null;

        if (selectedTrader != null) {
          final String? assetsListJson = storageService.get('assets');
          final String? assetsClassesistJson =
              storageService.get('assets_classes');
          final String? categoriesistJson = storageService.get('categories');
          final String? symbolsListJson = storageService.get('symbols');

          if (assetsListJson != null) {
            final List<dynamic> assetsList = jsonDecode(assetsListJson);
            selectedTrader.tree.handleAssetsResponse(
                assetsList.map((e) => proto.ProtoOAAsset.$parse(e)).toList());
          }

          if (assetsClassesistJson != null) {
            final List<dynamic> assetClassesList =
                jsonDecode(assetsClassesistJson);
            selectedTrader.tree.handleAssetClassResponse(assetClassesList
                .map((e) => proto.ProtoOAAssetClass.$parse(e))
                .toList());
          }

          if (categoriesistJson != null) {
            final List<dynamic> categoriesList = jsonDecode(categoriesistJson);
            selectedTrader.tree.handleSymbolCategoryResponse(categoriesList
                .map((e) => proto.ProtoOASymbolCategory.$parse(e))
                .toList());
          }

          if (symbolsListJson != null) {
            final List<dynamic> symbolsList = jsonDecode(symbolsListJson);
            selectedTrader.tree.handleSymbolsResponse(symbolsList
                .map((e) => proto.ProtoOALightSymbol.$parse(e))
                .toList());
          }
        }

        Logger.log(
            () => 'Loaded ${userState.traders.length} traders from storage');
      }
    } catch (e) {
      Logger.error('Error loading saved trader data', e);
    }
  }

  // Method to perform auto-login with cached token and saved data
  Future<bool> autoLogin(BuildContext context) async {
    final UserState userState = GetIt.I<UserState>();

    // First try to load saved trader data
    await loadSavedTraderData(userState);

    // If we have saved traders, use them immediately
    if (userState.traders.isNotEmpty) {
      // Still perform API login in background to refresh data
      performLogin(context).then((_) {
        // After API login completes, save the updated data
        saveTraderData(userState);
      });

      // Return true to indicate we have data to show
      return true;
    }
    print(
        "---------------------------------------------------------${userState.selectedTrader.id}");
    // If no saved data, perform normal login
    if (!userState.isLogining && userState.atJSONString != null) {
      return await performLogin(context);
    }
    return false;
  }

  // Method to logout and clear saved data
  Future<void> clearSavedTraderData() async {
    try {
      final storageService =
          LocalStorageService.getInstance<String>(boxName: 'trader_data');
      await storageService.delete('traders_list');
      Logger.log(() => 'Cleared all saved trader data');
    } catch (e) {
      Logger.error('Error clearing saved trader data', e);
    }
  }

  // Method to logout user
  Future<void> logout(BuildContext context) async {
    final UserState userState = GetIt.I<UserState>();

    // Clear saved data
    await clearSavedTraderData();

    // Clear user state
    userState.onLogedOut();

    // Navigate to login screen
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  Future<LocalStorageService> makeObjStorge(String title) async {
    final storageService =
        LocalStorageService.getInstance<String>(boxName: title);
    return storageService;
  }
}

// Class to represent login state for UI
class LoginState {
  final bool isBlocked;
  final String blockUiLabel;
  final bool isCompleted;
  final bool hasError;

  LoginState({
    this.isBlocked = false,
    this.blockUiLabel = '',
    this.isCompleted = false,
    this.hasError = false,
  });
}
