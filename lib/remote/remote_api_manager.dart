import 'dart:async';
import 'dart:developer';

import 'package:ctrader_example_app/logger.dart';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/remote/remote_api.dart';
import 'package:ctrader_example_app/remote/spot_sub_manager.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:flutter/widgets.dart'; // لإضافة WidgetsBindingObserver
import 'package:get_it/get_it.dart';

class RemoteAPIManager with WidgetsBindingObserver {
  RemoteAPIManager() {
    // تسجيل RemoteAPIManager كمشاهد لتغييرات دورة حياة التطبيق
    WidgetsBinding.instance.addObserver(this);

    final AppState appState = GetIt.I<AppState>();
    _demo = RemoteApi(appState.socketDemoURL, true);
    _demoSpotSubMngr = SpotSubscriptionManager(_demo);

    _live = RemoteApi(appState.socketLiveURL, false);
    _liveSpotSubMngr = SpotSubscriptionManager(_live);
  }

  late final RemoteApi _demo;
  late final RemoteApi _live;
  late final SpotSubscriptionManager _demoSpotSubMngr;
  late final SpotSubscriptionManager _liveSpotSubMngr;

  Timer? _pnlRequestTimer;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // التطبيق عاد إلى النشاط، قم بإعادة الاتصال
      // onAppResumed();
    } else if (state == AppLifecycleState.paused) {
      // التطبيق توقف مؤقتًا، قم بإغلاق الاتصال
      // onAppPaused();
    }
  }

  Future<void> connect() async {
    if (!ONLY_DEMO) await _live.connect();
    await _demo.connect();
  }

  void onAppPaused() {
    log("******************** Is Authorized ${_live.isAutorized}");
    log("******************** Is Connect ${_live.isConnected}");
    log("******************** Is logtag${_live.logTag}");
    _demo.disconnect();
    _live.disconnect();

    _pnlRequestTimer?.cancel();
  }

  int _retryAttempts = 0;
  static const int maxRetryAttempts = 8;
  Timer? _retryTimer;

  Future<void> _retryConnection() async {
    if (_retryAttempts >= maxRetryAttempts) {
      Logger.error('Max retry attempts reached');
      _retryAttempts = 0;
      return;
    }

    final int delaySeconds = (1 << _retryAttempts); // Exponential backoff
    Logger.log(() => 'Retrying connection in $delaySeconds seconds');

    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: delaySeconds), () async {
      try {
        if (!_demo.isConnected) await _demo.reconnect();
        if (!ONLY_DEMO && !_live.isConnected) await _live.reconnect();

        if (_demo.isConnected && (!ONLY_DEMO && _live.isConnected)) {
          _retryAttempts = 0;
          await _restoreSubscriptions();
          startPnlUpdateTimer();
        } else {
          _retryAttempts++;
          await _retryConnection();
        }
      } catch (e) {
        _retryAttempts++;
        Logger.error('Retry attempt $_retryAttempts failed', e);
        await _retryConnection();
      }
    });
  }

  Future<void> _restoreSubscriptions() async {
    _liveSpotSubMngr.cacheSubscribedSymbols();
    _demoSpotSubMngr.cacheSubscribedSymbols();

    if (!ONLY_DEMO) await _liveSpotSubMngr.restoreSubscriptions();
    await _demoSpotSubMngr.restoreSubscriptions();
  }

  Future<void> onAppResumed() async {
    try {
      if (!_demo.isConnected) await _demo.reconnect();
      if (!ONLY_DEMO && !_live.isConnected) await _live.reconnect();

      await _restoreSubscriptions();
      startPnlUpdateTimer();
    } catch (e) {
      Logger.error('Error reconnecting to server', e);
      await _retryConnection();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pnlRequestTimer?.cancel();
    _retryTimer?.cancel();
  }

  RemoteApi getAPI({required bool demo}) {
    return demo ? _demo : _live;
  }

  SpotSubscriptionManager getSpotSubscriptionManager({required bool demo}) {
    return demo ? _demoSpotSubMngr : _liveSpotSubMngr;
  }

  void subscribe<T>(void Function(T) handler) {
    if (!ONLY_DEMO) _live.subscribe<T>(handler);
    _demo.subscribe<T>(handler);
  }

  void unsubscribe<T>(void Function(T) handler) {
    _live.unsubscribe<T>(handler);
    _demo.unsubscribe<T>(handler);
  }

  void startPnlUpdateTimer() {
    if (_pnlRequestTimer?.isActive == true) return;

    _pnlRequestTimer =
        Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      final UserState userState = GetIt.I<UserState>();
      if (!userState.isTraderSelected) return;

      try {
        final TraderData trader = userState.selectedTrader;
        final RemoteApi remoteAPI = trader.demo ? _demo : _live;
        if (remoteAPI.isAutorized) remoteAPI.sendGetPositionsPnl(trader.id);
      } catch (err) {
        Logger.error('Error occurred at pnl request by timer', err);
      }
    });
  }
}
