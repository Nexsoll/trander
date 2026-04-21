import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/screens/buy_sell_screen.dart';
import 'package:ctrader_example_app/screens/edit_order_position.dart';
import 'package:ctrader_example_app/screens/home/controller/quotes_controller.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'package:ctrader_example_app/widgets/icon_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class BannerSlTpTool extends GetView<DerivController> {
  const BannerSlTpTool({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isDeal = controller.isDeal.value;
      final isSLEnabled = controller.isSLEnabled;
      final isTPEnabled = controller.isTPEnabled;

      return Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: THEME.theme.canvasColor,
          borderRadius: BorderRadius.circular(30),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildCloseButton(isDeal),
            if (isDeal) _buildClosePositionButton(context),
            if (!isDeal)
              _buildLimitStopButton(
                  controller.nameOrder, controller.colorOrder),
            _buildSLButton(isSLEnabled),
            _buildTPButton(isTPEnabled),
            if (isDeal)
              if (controller.order != null)
                _buildForwardButton(
                    isEnabled: controller.order!.isBuy
                        ? controller.canBuy()
                        : controller.canSell(),
                    context: context,
                    isOrder: true),
            if (controller.position != null)
              _buildForwardButton(
                  isEnabled: controller.position!.isBuy
                      ? controller.canBuy()
                      : controller.canSell(),
                  context: context),
            if (!isDeal)
              _buildForwardButton(isEnabled: isEnable(), context: context),
          ],
        ),
      );
    });
  }

  Widget _buildCloseButton(bool isDeal) {
    return IconWidget(
      icon: Icons.close,
      h: 0,
      onTap: isDeal
          ? () => controller.onToggleDeal(value: false)
          : controller.openCloseSLTP,
    );
  }

  Widget _buildClosePositionButton(BuildContext context) {
    return _buildButton(
      "Close",
      Colors.orange,
      isCircular: false,
      onTap: () {
        Navigator.pushNamed(
          context,
          EditOrderPositionScreen.ROUTE_NAME,
          arguments: <String, dynamic>{
            'positionId': controller.position!.id,
            'isClose': 1
          },
        );
      },
    );
  }

  Widget _buildLimitStopButton(String name, Color color) {
    return _buildButton(
      name,
      color,
      isCircular: false,
      onTap: controller.changeLimitStop,
    );
  }

  Widget _buildSLButton(bool isEnabled) {
    return _buildButton(
      "SL",
      Colors.orangeAccent,
      isEnable: isEnabled,
      onTap: () => controller.onToggleSL(!isEnabled),
    );
  }

  Widget _buildTPButton(bool isEnabled) {
    return _buildButton(
      "TP",
      Colors.green,
      isEnable: isEnabled,
      onTap: () => controller.onToggleTP(!isEnabled),
    );
  }

  Widget _buildForwardButton(
      {required bool isEnabled,
      required BuildContext context,
      bool isOrder = false}) {
    return IconWidget(
      isEnable: isEnabled,
      icon: Icons.arrow_forward,
      color: Colors.blue,
      h: 0,
      onTap: () => _onForwardTap(context, isOrder),
    );
  }

  bool isEnable() {
    final whenRateIs = controller.whenRateIs;
    final takeProfit = controller.takeProfit.value;
    final stopLoss = controller.stopLoss.value;
    final isBuyOrder = controller.isBuyOrder;
    final isTPEnabled = controller.isTPEnabled;
    final isSLEnabled = controller.isSLEnabled;
    final isLimitedOrder = controller.isLimitOreder.value;
    final isLargeAsk =
        controller.whenRateIs > (controller.symbol.value.ask ?? 0);
    final isSomllBid =
        controller.whenRateIs < (controller.symbol.value.bid ?? 0);
    // print(isBuyOrder);
    if (isLimitedOrder) {
      if (!isTPEnabled && !isSLEnabled) return true;
      if (isBuyOrder) {
        if (isTPEnabled && !isSLEnabled && whenRateIs < takeProfit) return true;
        if (!isTPEnabled && isSLEnabled && whenRateIs > stopLoss) return true;
        if (isTPEnabled &&
            isSLEnabled &&
            whenRateIs < takeProfit &&
            whenRateIs > stopLoss) return true;
      } else {
        if (isTPEnabled && !isSLEnabled && whenRateIs > takeProfit) return true;
        if (!isTPEnabled && isSLEnabled && whenRateIs < stopLoss) return true;
        if (isTPEnabled &&
            isSLEnabled &&
            whenRateIs > takeProfit &&
            whenRateIs < stopLoss) return true;
      }
    }
    if (!isLimitedOrder) {
      if (!isTPEnabled && !isSLEnabled) return true;
      if (isBuyOrder) {
        if (isTPEnabled &&
            !isSLEnabled &&
            isSomllBid &&
            takeProfit < whenRateIs) return true;
        if (!isTPEnabled && isSLEnabled && isSomllBid && stopLoss > whenRateIs)
          return true;
        if (isTPEnabled &&
            isSLEnabled &&
            isSomllBid &&
            takeProfit < whenRateIs &&
            stopLoss > whenRateIs) return true;
      } else {
        if (isTPEnabled &&
            !isSLEnabled &&
            isLargeAsk &&
            takeProfit > whenRateIs) return true;
        if (!isTPEnabled && isSLEnabled && isLargeAsk && stopLoss < whenRateIs)
          return true;
        if (isTPEnabled &&
            isSLEnabled &&
            isLargeAsk &&
            takeProfit > whenRateIs &&
            stopLoss < whenRateIs) return true;
      }
    }

    return false;
  }

  Widget _buildButton(
    String text,
    Color borderColor, {
    bool isCircular = true,
    required VoidCallback onTap,
    bool isEnable = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: InkWell(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: isEnable ? borderColor : null,
            shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isCircular ? null : BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isEnable ? Colors.white : borderColor,
            ),
          ),
        ),
      ),
    );
  }

  void _onForwardTap(BuildContext context, bool isOrder) {
    Get.find<QuotesController>().selectSymbol(controller.symbol.value.id);

    if (controller.isDeal.value) {
      if (isOrder) {
        Navigator.pushNamed(context, EditOrderPositionScreen.ROUTE_NAME,
            arguments: <String, dynamic>{
              'orderId': controller.order!.id,
              'stopLoss': controller.order!.stopLoss,
              'takeProfit': controller.order!.takeProfit,
            });
        return;
      }
      Navigator.pushNamed(
        context,
        EditOrderPositionScreen.ROUTE_NAME,
        arguments: <String, dynamic>{
          'positionId': controller.position!.id,
          'stopLoss': controller.stopLoss.value,
          'takeProfit': controller.takeProfit.value,
          'isBuy': controller.isBuyOrder ? 1 : 0,
          'amount': controller.tradingAmount.value,
          'whenRetaIs': controller.whenRateIs,
          'stopTrading': 0,
        },
      );
    } else {
      Navigator.pushNamed(
        context,
        BuySellScreen.ROUTE_NAME,
        arguments: {
          'stopLoss': controller.stopLoss.value,
          'takeProfit': controller.takeProfit.value,
          'isBuy': controller.isLimitOreder.value
              ? controller.isBuyOrder
                  ? 1
                  : 0
              : controller.isBuyOrder
                  ? 0
                  : 1,
          'whenRetaIs': controller.whenRateIs,
          'stopTrading': 0,
          'amount': controller.tradingAmount.value,
          'order': controller.getOrder().displayName,
        },
      );
    }
    controller.onToggleDeal(value: false);
  }
}
