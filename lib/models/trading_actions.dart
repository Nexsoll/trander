import 'dart:async';
import 'package:ctrader_example_app/models/status_request.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:ctrader_example_app/l10n/localization_helper.dart';
import 'package:ctrader_example_app/l10n/localizations.dart';
import 'package:ctrader_example_app/logger.dart';
import 'package:ctrader_example_app/models/internal_application_error.dart';
import 'package:ctrader_example_app/models/position_data.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/models/trader_data.dart';
import 'package:ctrader_example_app/popups/popup.dart';
import 'package:ctrader_example_app/popups/popup_manager.dart';
import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/remote/remote_api.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:ctrader_example_app/states/simultaneous_trading_state.dart';
import 'package:ctrader_example_app/states/user_state.dart';

class TradingActions {
  final TraderData trader;
  final SymbolData symbol;
  final SymbolDetailsData? symbolDetails;
  final BuildContext context;
  final bool isCanBack;
  final bool isReturenMsg;
  StatusRequest? message;

  TradingActions({
    required this.trader,
    required this.symbol,
    this.symbolDetails,
    this.isReturenMsg = false,
    this.isCanBack = true,
    this.message, // Change to optional parameter
    required this.context,
  });
  Future<void> onTapActionButton(
      {required int tradingAmount, // حجم التداول
      required bool isBuy, // هل العملية شراء أم بيع
      required int whenRateIs, // السعر المستهدف
      required int takeProfit, // مستوى جني الأرباح
      required int trailingStop, // مستوى التريلنغ ستوب
      required int stopLoss, // مستوى وقف الخسارة
      required bool isTPEnabled, // هل جني الأرباح مفعل؟
      required bool isTSEnabled, // هل التريلنغ ستوب مفعل؟
      required bool isSLEnabled,
      OrderType orderType = OrderType.instantExecution,
      DateTime? gtdDateTime}) async {
    final SimultaneousTrdaingState simultaneousState =
        GetIt.I<SimultaneousTrdaingState>();
    final UserState userState = GetIt.I<UserState>();
    final TraderData trader = userState.selectedTrader;
    if (trader.accessRights.index >= ProtoOAAccessRights.closeOnly.index) {
      GetIt.I<PopupManager>()
          .showTraderSelection(AppLocalizations.of(context)!, trader, false);
      return;
    }

    if (symbol == null) {
      Logger.log(() => "Can't get symbol data to send request");
      GetIt.I<PopupManager>()
          .showSomeErrorOccurred(AppLocalizations.of(context)!);
      return;
    }

    if (simultaneousState.isAccountPaired(userState.selectedTraderId)) {
      await openActivityForSimultaneousTrading(simultaneousState,
          isBuy: isBuy,
          isSLEnabled: isSLEnabled,
          isTPEnabled: isTPEnabled,
          isTSEnabled: isTSEnabled,
          stopLoss: stopLoss,
          takeProfit: takeProfit,
          trailingStop: trailingStop,
          whenRateIs: whenRateIs,
          tradingAmount: tradingAmount,
          symbol: symbol,
          orderType: orderType,
          noErrorPopup: true);
    } else {
      await _openActivityForSingleAccount(
          isBuy: isBuy,
          isSLEnabled: isSLEnabled,
          isTPEnabled: isTPEnabled,
          isTSEnabled: isTSEnabled,
          stopLoss: stopLoss,
          takeProfit: takeProfit,
          trailingStop: trailingStop,
          whenRateIs: whenRateIs,
          tradingAmount: tradingAmount,
          symbol: symbol,
          orderType: orderType,
          noErrorPopup: true);
    }
  }

  Future<void> openActivityForSimultaneousTrading(
      SimultaneousTrdaingState simultaneousState,
      {required int tradingAmount, // حجم التداول
      required bool isBuy, // هل العملية شراء أم بيع
      required int whenRateIs, // السعر المستهدف
      required int takeProfit, // مستوى جني الأرباح
      required int trailingStop, // مستوى التريلنغ ستوب
      required int stopLoss, // مستوى وقف الخسارة
      required bool isTPEnabled, // هل جني الأرباح مفعل؟
      required bool isTSEnabled, // هل التريلنغ ستوب مفعل؟
      required bool isSLEnabled, // هل وقف الخسارة مفعل؟
      required bool noErrorPopup, // هل نعرض رسائل الخطأ؟
      required SymbolData symbol,
      OrderType orderType = OrderType.instantExecution,
      DateTime? gtdDateTime}) async {
    final PopupResult result =
        await GetIt.I<PopupManager>().askToOpenSimultaneousPosition(
      AppLocalizations.of(context)!,
      whenRateIs <= 0,
      isBuy,
      symbol.name,
    );

    if (!result.agree) return;
    if (result.payload['all'] != true)
      return _openActivityForSingleAccount(
          isBuy: isBuy,
          isSLEnabled: isSLEnabled,
          isTPEnabled: isTPEnabled,
          isTSEnabled: isTSEnabled,
          stopLoss: stopLoss,
          takeProfit: takeProfit,
          orderType: orderType,
          trailingStop: trailingStop,
          whenRateIs: whenRateIs,
          tradingAmount: tradingAmount,
          symbol: symbol,
          noErrorPopup: true);

    final Map<int, Iterable<SymbolData>> pairedSymbols =
        <int, Iterable<SymbolData>>{};
    pairedSymbols[trader.id] = <SymbolData>[symbol];
    for (final int traderId in simultaneousState.pariedAccounts) {
      if (traderId == trader.id) continue;

      final TraderData? pairedTrader = trader;
      pairedSymbols[traderId] = pairedTrader?.tree
              .findSymbolForSimultaneousTrading(name: symbol.name) ??
          <SymbolData>[];
    }

    final List<int> notPairedAccounts = <int>[];
    for (final int traderId in pairedSymbols.keys) {
      if (pairedSymbols[traderId] == null || pairedSymbols[traderId]!.isEmpty)
        notPairedAccounts.add(traderId);
    }

    if (notPairedAccounts.isNotEmpty) {
      GetIt.I<PopupManager>().showSimultaneousSymbolPairNotFound(
          AppLocalizations.of(context)!, symbol.name, notPairedAccounts);
      pairedSymbols.removeWhere((int key, Iterable<SymbolData> value) =>
          notPairedAccounts.contains(key));
    }

    GetIt.I<AppState>().setUIBlocked(true);

    final Map<int, int> pairedActivities = <int, int>{};
    for (final int traderId in pairedSymbols.keys) {
      final Iterable<SymbolData> symbols = pairedSymbols[traderId]!;
      bool success = false;

      for (final SymbolData symbol in symbols) {
        try {
          pairedActivities[trader.id] =
              await (orderType == OrderType.instantExecution &&
                      orderType != OrderType.buyLimit &&
                      orderType != OrderType.sellLimit
                  ? openPosition(
                      isBuy: isBuy,
                      isSLEnabled: isSLEnabled,
                      isTPEnabled: isTPEnabled,
                      isTSEnabled: isTSEnabled,
                      stopLoss: stopLoss,
                      takeProfit: takeProfit,
                      trailingStop: trailingStop,
                      whenRateIs: whenRateIs,
                      tradingAmount: tradingAmount,
                      symbol: symbol,
                      noErrorPopup: true)
                  : openOrder(
                      symbol: symbol,
                      gtdDateTime: gtdDateTime,
                      tradingAmount: tradingAmount,
                      isBuy: isBuy,
                      isSLEnabled: isSLEnabled,
                      isTPEnabled: isTPEnabled,
                      isTSEnabled: isTSEnabled,
                      stopLoss: stopLoss,
                      takeProfit: takeProfit,
                      trailingStop: trailingStop,
                      whenRateIs: whenRateIs,
                      isLimit: orderType == OrderType.buyLimit ||
                              orderType == OrderType.sellLimit
                          ? true
                          : false,
                      noErrorPopup: true));
          success = true;
          break;
        } catch (err) {
          Logger.error(
              'Error occurred at opening new activity: ${err.runtimeType}("$err")');
          if (err is InternalApplicationError &&
              err.code ==
                  InternalApplicationErrorCodes.SYMBOL_NOT_INITIALIZED) {
            GetIt.I<PopupManager>()
                .showSomeErrorOccurred(AppLocalizations.of(context)!);
          }
        }
      }

      if (!success)
        GetIt.I<PopupManager>().showSimultaneousExecutionFaildPopup(
            AppLocalizations.of(context)!, trader.name, symbol.name);
    }

    if (pairedActivities.length > 1) {
      if (whenRateIs < 0) {
        simultaneousState.pairPositions(pairedActivities);
      } else {
        simultaneousState.pairOrders(pairedActivities);
      }
    }
  }

  Future<void> _openActivityForSingleAccount(
      {required int tradingAmount, // حجم التداول
      required bool isBuy, // هل العملية شراء أم بيع
      required int whenRateIs, // السعر المستهدف
      required int takeProfit, // مستوى جني الأرباح
      required int trailingStop, // مستوى التريلنغ ستوب
      required int stopLoss, // مستوى وقف الخسارة
      required bool isTPEnabled, // هل جني الأرباح مفعل؟
      required bool isTSEnabled, // هل التريلنغ ستوب مفعل؟
      required bool isSLEnabled, // هل وقف الخسارة مفعل؟
      required bool noErrorPopup, // هل نعرض رسائل الخطأ؟
      required SymbolData symbol,
      OrderType orderType = OrderType.instantExecution,
      DateTime? gtdDateTime}) async {
    if (!isReturenMsg) {
      GetIt.I<AppState>().setUIBlocked(true);
    }

    try {
      // ignore: unused_local_variable
      int activityId;
      if (orderType == OrderType.instantExecution &&
          orderType != OrderType.buyLimit &&
          orderType != OrderType.sellLimit) {
        activityId = await openPosition(
            isBuy: isBuy,
            isSLEnabled: isSLEnabled,
            isTPEnabled: isTPEnabled,
            isTSEnabled: isTSEnabled,
            stopLoss: stopLoss,
            takeProfit: takeProfit,
            trailingStop: trailingStop,
            whenRateIs: whenRateIs,
            tradingAmount: tradingAmount,
            symbol: symbol,
            noErrorPopup: isReturenMsg);

        if (isReturenMsg) {
          message = message?.copyWith(
            state: 'success',
            msg: 'Position opened successfully',
          );
        }
      } else {
        activityId = await openOrder(
            gtdDateTime: gtdDateTime,
            tradingAmount: tradingAmount,
            isBuy: isBuy,
            isSLEnabled: isSLEnabled,
            isTPEnabled: isTPEnabled,
            isTSEnabled: isTSEnabled,
            stopLoss: stopLoss,
            takeProfit: takeProfit,
            trailingStop: trailingStop,
            whenRateIs: whenRateIs,
            symbol: symbol,
            isLimit: orderType == OrderType.buyLimit ||
                    orderType == OrderType.sellLimit
                ? true
                : false,
            noErrorPopup: isReturenMsg);

        if (isReturenMsg) {
          message = message?.copyWith(
            state: 'success',
            msg: 'Order placed successfully',
          );
        }
      }
      if (isCanBack) {
        Navigator.pop(context);
      }
    } catch (err) {
      Logger.error(
          'Error occurred at opening new activity: ${err.runtimeType}("$err")');

      if (isReturenMsg) {
        message = message?.copyWith(
            state: 'error', msg: AppLocalizations.of(context)!.errorOccurred);
      } else if (err is InternalApplicationError &&
          err.code == InternalApplicationErrorCodes.SYMBOL_NOT_INITIALIZED) {
        GetIt.I<PopupManager>()
            .showSomeErrorOccurred(AppLocalizations.of(context)!);
      }
    }

    if (!isReturenMsg) {
      GetIt.I<AppState>().setUIBlocked(false);
    }
  }

  Future<int> openOrder(
      {required bool isBuy, // هل العملية شراء أم بيع
      required int tradingAmount, // حجم التداول
      required int whenRateIs, // السعر المستهدف
      required int takeProfit, // مستوى جني الأرباح
      required int trailingStop, // مستوى التريلنغ ستوب
      required int stopLoss, // مستوى وقف الخسارة
      required DateTime? gtdDateTime, // تاريخ انتهاء الصلاحية (GTD)
      required bool isTPEnabled, // هل جني الأرباح مفعل؟
      required bool isTSEnabled, // هل التريلنغ ستوب مفعل؟
      required bool isSLEnabled, // هل وقف الخسارة مفعل؟
      required bool noErrorPopup, // هل نعرض رسائل الخطأ؟bool
      required SymbolData symbol,
      required bool isLimit}) async {
    final RemoteApi remoteAPI = trader.remoteApi; // الواجهة للاتصال بالخادم

    try {
      // إرسال طلب فتح أمر جديد
      final ProtoOAExecutionEvent resp = await _handleRequestAndValidate(
        whenRateIs: whenRateIs,
        symbol: symbol,
        remoteAPI.sendNewOrderForOrder(
          trader.id,
          symbol.id,
          isBuy,
          tradingAmount,
          isLimit, // هل الأمر محدود السعر؟
          SymbolData.humanicRateFromSystem(
              whenRateIs), // تحويل السعر إلى تنسيق قابل للقراءة
          takeProfit: isTPEnabled
              ? (takeProfit - whenRateIs).abs()
              : null, // حساب جني الأرباح
          trailingStop: isTSEnabled, // تفعيل التريلنغ ستوب
          stopLoss: isTSEnabled
              ? trailingStop
              : (isSLEnabled
                  ? (stopLoss - whenRateIs).abs()
                  : null), // حساب وقف الخسارة
          expirationTimestamp:
              gtdDateTime?.millisecondsSinceEpoch, // تاريخ انتهاء الصلاحية
          guaranteedStopLoss: trader.isLimitedRisk, // هل وقف الخسارة مضمون؟
        ),
        noError: noErrorPopup,
      );

      // حفظ حجم التداول في حالة المستخدم
      final UserState userState = GetIt.I<UserState>();
      userState.saveSymbolVolume(
          traderId: userState.selectedTraderId,
          symbolId: symbol.id,
          volume: tradingAmount);

      // تحديث قيم التريلنغ ستوب إذا كانت مفعلة
      if (isTSEnabled)
        GetIt.I<UserState>()
            .trailingStopValues
            .updateForOrder(trader.id, resp.order!.orderId, trailingStop);
      if (isReturenMsg) {
        message = message?.copyWith(
          state: 'success',
          msg: 'Order placed successfully: ${resp.order!.orderId}',
        );
      } else {
        GetIt.I<PopupManager>().showPendingOrderWasCreated(
            AppLocalizations.of(context)!, resp,
            symbolDetails: symbolDetails);
      }

      return resp.order!.orderId;
    } on InternalApplicationError {
      rethrow; // إعادة رمي الأخطاء الداخلية
    } catch (err) {
      // تسجيل الخطأ وعرض رسالة خطأ
      Logger.error(
          'Error occurred for new order for trader(${trader.id}) with symbol(${symbol.id}): (${err.runtimeType}) $err');
      GetIt.I<PopupManager>()
          .showSomeErrorOccurred(AppLocalizations.of(context)!);
      throw 'Error occurred for new order execution for trader(${trader.id}) with symbol(${symbol.id})';
    }
  }

  // دالة لفتح مركز جديد (Position)
  Future<int> openPosition({
    required int tradingAmount, // حجم التداول
    required bool isBuy, // هل العملية شراء أم بيع
    required int whenRateIs, // السعر المستهدف
    required int takeProfit, // مستوى جني الأرباح
    required int trailingStop, // مستوى التريلنغ ستوب
    required int stopLoss, // مستوى وقف الخسارة
    required bool isTPEnabled, // هل جني الأرباح مفعل؟
    required bool isTSEnabled, // هل التريلنغ ستوب مفعل؟
    required bool isSLEnabled, // هل وقف الخسارة مفعل؟
    required bool noErrorPopup, // هل نعرض رسائل الخطأ؟
    required SymbolData symbol,
  }) async {
    final int? rate = isBuy ? symbol.ask : symbol.bid;
    final RemoteApi remoteAPI = trader.remoteApi; // الواجهة للاتصال بالخادم

    // التحقق من أن السعر غير فارغ
    throwIf(
        rate == null,
        InternalApplicationError(
            InternalApplicationErrorCodes.SYMBOL_NOT_INITIALIZED,
            'Symbol rate is not initialized'));

    try {
      // إرسال طلب فتح مركز جديد
      ProtoOAExecutionEvent resp = await _handleRequestAndValidate(
        whenRateIs: whenRateIs,
        symbol: symbol,
        remoteAPI.sendNewOrderForPosition(
          trader.id,
          symbol.id,
          isBuy,
          tradingAmount,
          takeProfit: isTPEnabled
              ? (takeProfit - rate!).abs()
              : null, // حساب جني الأرباح
          trailingStop: isTSEnabled, // تفعيل التريلنغ ستوب
          stopLoss: isTSEnabled
              ? trailingStop
              : (isSLEnabled
                  ? (stopLoss - rate!).abs()
                  : null), // حساب وقف الخسارة
          guaranteedStopLoss: trader.isLimitedRisk, // هل وقف الخسارة مضمون؟
        ),
        noError: noErrorPopup,
      );

      // الحصول على بيانات المركز المفتوح
      final PositionData? position =
          trader.positionsManager.activityBy(id: resp.position?.positionId);
      final bool posHadSLTP =
          position?.takeProfit != null || position?.stopLoss != null;

      // حفظ حجم التداول في حالة المستخدم
      final UserState userState = GetIt.I<UserState>();
      userState.saveSymbolVolume(
          traderId: userState.selectedTraderId,
          symbolId: symbol.id,
          volume: tradingAmount);

      // انتظار تنفيذ الأمر
      resp = await _handleRequestAndValidate(
        remoteAPI.waitForResponse(resp.cmdId!),
        symbol: symbol,
        whenRateIs: whenRateIs,
        noError: noErrorPopup,
      );

      // إذا كان المركز مغلقًا
      if (resp.position!.tradeData.volume == 0) {
        // مسح بيانات التريلنغ ستوب للمركز المغلق
        userState.trailingStopValues
            .clearFromPosition(trader.id, resp.position!.positionId);
      } else {
        // تحديث قيم التريلنغ ستوب إذا كانت مفعلة
        if (isTSEnabled) {
          userState.trailingStopValues.updateForPosition(
              trader.id, resp.position!.positionId, trailingStop);
        } else {
          userState.trailingStopValues
              .clearFromPosition(trader.id, resp.position!.positionId);
        }

        // التحقق من نوع المركز (زيادة، عكس، إلخ)
        final bool isPostionDecrease = resp.position!.tradeData.tradeSide !=
            resp.order!.tradeData.tradeSide;
        final bool isPositionReversed = !isPostionDecrease &&
            resp.position!.tradeData.volume < resp.order!.executedVolume!;
        final bool isSLTPEndabled = isTPEnabled || isSLEnabled || isTSEnabled;
        bool sltpError = false;

        // إذا تم عكس المركز
        if (posHadSLTP && isPositionReversed) {
          try {
            // انتظار إلغاء أمر وقف الخسارة وجني الأرباح
            final ProtoMessage cancelSLTP =
                await remoteAPI.waitForResponse(resp.cmdId!);
            if (cancelSLTP is! ProtoOAExecutionEvent ||
                cancelSLTP.order!.orderType !=
                    ProtoOAOrderType.stopLossTakeProfit ||
                cancelSLTP.executionType !=
                    ProtoOAExecutionType.orderCancelled) {
              _validateOpenActivityResponseForSuccess(
                symbol: symbol,
                resp,
                whenRateIs: whenRateIs,
                noError: noErrorPopup,
              );
              sltpError = true;
            } else {
              resp.position = cancelSLTP.position;
            }
          } catch (err) {
            Logger.error(
                'Some error occurred when reversing an position and waited for sltp cancel event of previous order',
                err);
            sltpError = true;
          }
        }

        // إذا كان المركز يتطلب تحديث وقف الخسارة وجني الأرباح
        if ((isPositionReversed && isSLTPEndabled) ||
            (!isPositionReversed && (posHadSLTP || isSLTPEndabled))) {
          try {
            // انتظار تحديث أمر وقف الخسارة وجني الأرباح
            final ProtoMessage sltpResp =
                await remoteAPI.waitForResponse(resp.cmdId!);
            if (sltpResp is! ProtoOAExecutionEvent ||
                sltpResp.order!.orderType !=
                    ProtoOAOrderType.stopLossTakeProfit ||
                (sltpResp.executionType != ProtoOAExecutionType.orderAccepted &&
                    sltpResp.executionType !=
                        ProtoOAExecutionType.orderReplaced)) {
              _validateOpenActivityResponseForSuccess(resp,
                  symbol: symbol,
                  whenRateIs: whenRateIs,
                  noError: noErrorPopup);
              sltpError = true;
            } else {
              resp.position = sltpResp.position;
            }
          } catch (err) {
            Logger.error(
                'Error occurred for sltpOrder of position ${err.runtimeType}($err)');
            sltpError = true;
          }
        }

        if (isReturenMsg) {
          message = message?.copyWith(
            state: sltpError ? 'warning' : 'success',
            msg: sltpError
                ? 'Position opened with SLTP error: ${resp.position!.positionId}'
                : 'Position opened successfully: ${resp.position!.positionId}',
          );
        } else {
          GetIt.I<PopupManager>().handleNewPositionOpenedEvent(
              AppLocalizations.of(context)!, resp,
              symbolDetails: symbolDetails, sltpError: sltpError);
        }
      }

      // إرجاع معرف المركز
      return resp.position!.positionId;
    } on InternalApplicationError {
      rethrow; // إعادة رمي الأخطاء الداخلية
    } catch (err) {
      // تسجيل الخطأ وعرض رسالة خطأ
      Logger.error(
          'Error occurred for new position for trader(${trader.id}) with symbol(${symbol.id}): (${err.runtimeType}) $err');
      if (isReturenMsg) {
        message = message?.copyWith(
          state: 'error',
          msg: AppLocalizations.of(context)!.errorOccurred,
        );
      } else {
        GetIt.I<PopupManager>()
            .showSomeErrorOccurred(AppLocalizations.of(context)!);
      }

      throw 'Error occurred for new position execution for trader(${trader.id}) with symbol(${symbol.id})';
    }
  }

  // دالة للتحقق من صحة الاستجابة
  Future<ProtoOAExecutionEvent> _handleRequestAndValidate(
      Future<ProtoMessage> future,
      {required bool noError,
      required SymbolData symbol,
      required int whenRateIs}) async {
    try {
      final ProtoMessage resp = await future; // انتظار الاستجابة
      _validateOpenActivityResponseForSuccess(resp,
          symbol: symbol,
          noError: noError,
          whenRateIs: whenRateIs); // التحقق من صحة الاستجابة

      return resp as ProtoOAExecutionEvent; // إرجاع الاستجابة
    } on InternalApplicationError {
      rethrow; // إعادة رمي الأخطاء الداخلية
    } catch (err) {
      // تسجيل الخطأ وعرض رسالة خطأ
      Logger.error(
          'Error occurred for new order for trader(${trader.id}) with symbol(${symbol.id}): (${err.runtimeType}) $err');
      if (!noError)
        GetIt.I<PopupManager>()
            .showSomeErrorOccurred(AppLocalizations.of(context)!);
      throw 'Error occurred for new order execution for trader(${trader.id}) with symbol(${symbol.id})';
    }
  }

  // دالة للتحقق من نجاح الاستجابة
  bool _validateOpenActivityResponseForSuccess(
    ProtoMessage resp, {
    required int whenRateIs,
    required bool noError,
    required SymbolData symbol,
  }) {
    final String type =
        whenRateIs < 0 ? 'position' : 'order'; // تحديد نوع العملية

    if (resp is ProtoOAOrderErrorEvent) {
      if (isReturenMsg) {
        message = message?.copyWith(
          state: 'error',
          msg: 'Server error: ${resp.errorCode}#${resp.description}',
        );
      } else if (!noError) {
        GetIt.I<PopupManager>()
            .showNewOrderError(AppLocalizations.of(context)!, resp);
      }
      // إذا كانت الاستجابة تحتوي على خطأ
      Logger.log(() =>
          'Server error for new $type for trader(${trader.id}) with symbol(${symbol.id}): ${resp.errorCode}#${resp.description}');

      throw InternalApplicationError(
        InternalApplicationErrorCodes.SERVER_ERROR,
        'Server error for ${trader.login}(${trader.id})=>${symbol.name}(${symbol.id}): #${resp.errorCode}:${resp.description}',
      );
    } else if (resp is ProtoOAExecutionEvent) {
      // إذا كانت الاستجابة تحتوي على حدث تنفيذ
      if (resp.errorCode != null) {
        Logger.log(() =>
            'Server error ${resp.errorCode} for new $type for trader(${trader.id}) with symbol (${symbol.id})');
        if (!noError) {
          final AppLocalizations l10n = AppLocalizations.of(context)!;
          GetIt.I<PopupManager>().showError(
              l10n,
              l10n.getServerErrorDescription(resp.errorCode!) ??
                  resp.errorCode!);
        }
        throw InternalApplicationError(
          InternalApplicationErrorCodes.SERVER_ERROR,
          'Server error for ${trader.login}(${trader.id})=>${symbol.name}(${symbol.id}): ${resp.errorCode}',
        );
      } else if (resp.executionType == ProtoOAExecutionType.orderRejected ||
          resp.executionType == ProtoOAExecutionType.orderCancelled) {
        // إذا تم رفض أو إلغاء الأمر
        Logger.log(() =>
            'Server rejected or canceled new $type for trader(${trader.id}) with symbol(${symbol.id})');
        if (!noError)
          GetIt.I<PopupManager>().showOrderExecutionFaild(
              AppLocalizations.of(context)!, resp.order!.orderId);
        throw InternalApplicationError(
          InternalApplicationErrorCodes.SERVER_REJECTED,
          'Server ${resp.executionType.name} ${resp.order!.orderType.name}: ${trader.login}(${trader.id})=>${symbol.name}(${symbol.id})',
        );
      } else if (resp.executionType != ProtoOAExecutionType.orderAccepted &&
          resp.executionType != ProtoOAExecutionType.orderFilled &&
          resp.executionType != ProtoOAExecutionType.orderPartialFill) {
        // إذا كانت الاستجابة غير معالجة
        Logger.error(
            'Unhandeled state of response for new $type for trader(${trader.id}) with symbol(${symbol.id})');
        if (!noError)
          GetIt.I<PopupManager>()
              .showSomeErrorOccurred(AppLocalizations.of(context)!);
        throw InternalApplicationError(
          InternalApplicationErrorCodes.UNHANDELED_STATE,
          'Unhandeled executionType(${resp.executionType.name}) for ${trader.login}(${trader.id})=>${symbol.name}(${symbol.id})',
        );
      } else {
        return true; // الاستجابة صحيحة
      }
    } else {
      // إذا كانت الاستجابة غير معروفة
      Logger.error(
          'Unhandled response type(${resp.runtimeType}) for new $type for trader(${trader.id}) with symbol(${symbol.id})');
      if (!noError)
        GetIt.I<PopupManager>()
            .showSomeErrorOccurred(AppLocalizations.of(context)!);
      throw InternalApplicationError(
        InternalApplicationErrorCodes.UNHANDELED_STATE,
        'Unhandeled response type(${resp.runtimeType}) for ${trader.login}(${trader.id})=>${symbol.name}(${symbol.id})',
      );
    }
  }
}
