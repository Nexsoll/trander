import 'dart:convert';
import 'dart:developer';

import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/order_data.dart';
import 'package:ctrader_example_app/models/position_data.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../models/show_close.dart';
import '../remote/proto.dart';
import '../widgets/deriv_chart/controller/deriv_controller.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? _socket;
  final String _server = "https://vps.iqfx.org/";

  bool get isConnected => _socket?.connected ?? false;

  IO.Socket? get socket => _socket;

  bool get isInitialized => _socket != null;
  bool _isAuth = false;
  bool get isAuth => _isAuth;

  void initSocket() {
    var userState = GetIt.I<UserState>();
    var trader = userState.selectedTrader;
    var controller = Get.find<DerivController>();
    _socket = IO.io(_server, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': false,
      'auth': {
        'host': trader.demo ? "demo.ctraderapi.com" : "live.ctraderapi.com",
        'tradingAccount': {
          'id': trader.id,
          'accessToken': userState.accountToken
        },
        'trading': {
          'symbol': controller.symbol.value.name,
          'period': controller.period.value.index,
          'historyHours': 1
        },
        'connectionTime': DateTime.now().toString(),
      },
    });

    _socket!.onConnect((_) => print('Socket connected.'));
    _socket!.onDisconnect((_) {
      ShowClose.instance.setIsShow(true);
      print('Socket disconnected.');
      _isAuth = false;
    });
    _socket!.onError((data) {
      ShowClose.instance.setIsShow(true);
      print('Socket error: $data');
      _isAuth = false;
    });

    _socket!.on('auth', (data) {
      _isAuth = true;
    });
    _socket!.on('trendBars', (data) {
      final decoded = ProtoOAGetTrendbarsRes.fromMap(data);
      log("Trendbars: ${decoded.$payload()}");
    });

    _socket!.on('spotUpdate', (data) {
      log("Spot Update: $data");
    });

    _socket!.on('closeTradeResponse', (data) {
      var newData = data as Map<String, dynamic>;
      var listData = newData['closedPositions'] as List<dynamic>?;
      if (listData != null && listData.isNotEmpty) {
        var deals = listData
            .map(
              (dynamic e) => ProtoOADeal.$parse(e['deal']),
            )
            .toList();

        userState.addClosedTrades(deals);
      }
      // ShowClose.instance.setIsShow(true);
    });
    _socket!.on('cancelOrdersResponse', (data) {
      log("Close Trade cancelOrdersResponse: $data");
      // ShowClose.instance.setIsShow(true);
    });

    connect();
  }

  void connect() {
    if (_socket != null && !_socket!.connected) {
      _socket!.connect();
    }
  }

  void disconnect() {
    if (_socket != null && _socket!.connected) {
      _socket!.disconnect();
    }
    _socket?.dispose();
    _socket = null;
  }

  void sendCloseMultipleTradesOrders(List<OrderData> orderData) {
    if (!isConnected) return;
    if (!isAuth) {
      showMessage();
      return;
    }
    ShowClose.instance.setIsShow(false);
    var userState = GetIt.I<UserState>();
    var trades = orderData
        .map((e) => {
              'ctidTraderAccountId': userState.selectedTrader.id,
              'symbolId': e.symbolId,
              'orderId': e.id,
              'volume': e.volume
            })
        .toList();

    _socket!.emit('cancelMultipleOrders', jsonEncode(trades));
  }

  void sendCloseMultipleTrades(List<PositionData> positions) {
    if (!isConnected) return;
    if (!isAuth) {
      showMessage();
      return;
    }
    ShowClose.instance.setIsShow(false);
    var userState = GetIt.I<UserState>();
    var trades = positions
        .map((e) => {
              'ctidTraderAccountId': userState.selectedTrader.id,
              'symbolId': e.symbolId,
              'positionId': e.id,
              'volume': e.volume
            })
        .toList();

    _socket!.emit('closeMultipleTrades', jsonEncode(trades));
  }

  void sendCloseTrades(PositionData position) {
    if (!isConnected) return;
    if (!isAuth) {
      showMessage();
      return;
    }
    ShowClose.instance.setIsShow(false);
    var userState = GetIt.I<UserState>();
    var trade = {
      'ctidTraderAccountId': userState.selectedTrader.id,
      'symbolId': position.symbolId,
      'positionId': position.id,
      'volume': position.volume
    };

    _socket!.emit('closeTrade', trade);
  }

  void showMessage() {
    ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
      SnackBar(
        content: Text(
          "أنت غير مصادق، يرجى إعادة الاتصال بالخادم.",
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
