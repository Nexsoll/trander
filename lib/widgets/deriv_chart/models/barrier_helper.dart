// ignore_for_file: prefer_single_quotes, avoid_classes_with_only_static_members

import 'package:ctrader_example_app/models/order_data.dart';
import 'package:ctrader_example_app/models/position_data.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:deriv_chart/deriv_chart.dart';
import 'package:flutter/material.dart';

class BarrierHelper {
  static ChartAnnotation<ChartObject> createPositionBarrier({
    required PositionData position,
    required Function(PositionData) onDragUpdate,
  }) {
    return HorizontalBarrier(
      SymbolData.humanicRateFromSystem(position.rate),
      title: '${position.isBuy ? 'BUY' : 'SELL'} ${position.formattedVolume}',
      id: "symbol_id_${position.id}",
      onDragUpdate: (_) => onDragUpdate(position),
      style: HorizontalBarrierStyle(
        color: position.isBuy ? Colors.blue : Colors.red.shade800,
        isDashed: false,
        hasArrow: false,
        hasLine: false,
        showDraggableCircle: true,
      ),
      visibility: HorizontalBarrierVisibility.normal,
    ) as ChartAnnotation<ChartObject>;
  }

  static ChartAnnotation<ChartObject> createOrderDataBarrier({
    required OrderData order,
    required Function(OrderData) onDragUpdate,
  }) {
    return HorizontalBarrier(
      SymbolData.humanicRateFromSystem(order.rate),
      title:
          '${order.isLimit ? order.isBuy ? 'BUY Limit' : 'SELL Limit' : order.isBuy ? 'BUY Stop' : 'SELL Stop'} ${order.formattedVolume}',
      id: "symbol_id_${order.id}",
      onDragUpdate: (_) => onDragUpdate(order),
      style: HorizontalBarrierStyle(
        color: Colors.grey.shade700,
        isDashed: false,
        hasArrow: false,
        hasLine: false,
        showDraggableCircle: true,
      ),
      visibility: HorizontalBarrierVisibility.normal,
    ) as ChartAnnotation<ChartObject>;
  }

  static ChartAnnotation<ChartObject> createOrderBarrier({
    required int whenRateIs,
    required String nameOrder,
    required int tradingAmount,
    required Color color,
    required Function(double) onDragUpdate,
  }) {
    return HorizontalBarrier(
      SymbolData.humanicRateFromSystem(whenRateIs),
      title: '$nameOrder ${SymbolData.humanicRateFromSystem(tradingAmount)}',
      id: "symbol_id_25444",
      onDragUpdate: onDragUpdate,
      style: HorizontalBarrierStyle(
        color: color,
        showDraggableCircle: true,
        isDashed: false,
      ),
      visibility: HorizontalBarrierVisibility.forceToStayOnRange,
    ) as ChartAnnotation<ChartObject>;
  }

  static ChartAnnotation<ChartObject> createStopLossBarrier({
    required int stopLossValue,
    required String title,
    required Function(double) onDragUpdate,
  }) {
    return HorizontalBarrier(
      SymbolData.humanicRateFromSystem(stopLossValue),
      title: title,
      id: "stop_loss",
      onDragUpdate: onDragUpdate,
      style: const HorizontalBarrierStyle(
        color: Colors.orangeAccent,
        showDraggableCircle: true,
        isDashed: false,
      ),
      visibility: HorizontalBarrierVisibility.forceToStayOnRange,
    ) as ChartAnnotation<ChartObject>;
  }

  static ChartAnnotation<ChartObject> createTakeProfitBarrier({
    required int takeProfitValue,
    required String title,
    required Function(double) onDragUpdate,
  }) {
    return HorizontalBarrier(
      SymbolData.humanicRateFromSystem(takeProfitValue),
      title: title,
      id: "take_profit",
      onDragUpdate: onDragUpdate,
      style: const HorizontalBarrierStyle(
        color: Colors.green,
        showDraggableCircle: true,
        isDashed: false,
      ),
      visibility: HorizontalBarrierVisibility.forceToStayOnRange,
    ) as ChartAnnotation<ChartObject>;
  }

  static ChartAnnotation<ChartObject> createPriceBarrier({
    required double price,
    required Color color,
    bool isMove = false,
  }) {
    return HorizontalBarrier(
      price,
      style: HorizontalBarrierStyle(
        labelShape: LabelShape.pentagon,
        isDashed: false,
        color: color,
      ),
      visibility: isMove
          ? HorizontalBarrierVisibility.forceToStayOnRange
          : HorizontalBarrierVisibility.normal,
    ) as ChartAnnotation<ChartObject>;
  }
}
