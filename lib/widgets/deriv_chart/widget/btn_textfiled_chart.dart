import 'dart:math';
import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'package:ctrader_example_app/widgets/textfield/numeric_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class BtnTextfiledChart extends GetView<DerivController> {
  const BtnTextfiledChart({super.key});

  @override
  @override
  Widget build(BuildContext context) {
    final decimals = _getDecimals();
    return LayoutBuilder(
      builder: (context, constraints) {
        double screenWidth = constraints.maxWidth;
        // حجم الأزرار يتغير حسب عرض الشاشة
        double buttonWidth = screenWidth > 600 ? 160 : 110;
        double buttonHeight = screenWidth > 600 ? 50 : 40;
        double fontSize = screenWidth > 600 ? 16 : 14;

        return Obx(() {
          final Color dcColor = (controller.symbol.value.dailyChangePips) < 0
              ? THEME.red
              : THEME.blue;

          var bid = controller.candles.isNotEmpty
              ? controller.candles.last.bid?.toString() ?? "0"
              : controller.symbol.value.bid?.toString() ?? "0";

          var ask = controller.candles.isNotEmpty
              ? controller.candles.last.ask?.toString() ?? "0"
              : controller.symbol.value.ask?.toString() ?? "0";

          final bool isEnableSell =
              controller.isEnableSLTP.value && controller.isBuyOrder;
          final bool isEnableBuy =
              controller.isEnableSLTP.value && !controller.isBuyOrder;

          return Row(
            children: [
              _buildRateButton(
                dcColor,
                ask,
                'Sell',
                isEnable: !isEnableSell ? controller.canSell() : false,
                width: buttonWidth,
                height: buttonHeight,
                fontSize: fontSize,
              ),
              Expanded(
                child: Row(
                  children: [
                    _buildPopupMenuButton(false),
                    Expanded(
                      child: NumericField(
                        showBorder: false,
                        isRead: false,
                        value: value.toString(),
                        decimals: decimals,
                        textStyle: THEME.texts.bodyBold.copyWith(
                          fontSize: fontSize - 2, // صغر الخط قليلاً
                        ),
                        height: buttonHeight,
                        onChange: _onChangeValue,
                      ),
                    ),
                    _buildPopupMenuButton(true),
                  ],
                ),
              ),
              _buildRateButton(
                dcColor,
                bid,
                'Buy',
                isBuy: true,
                isEnable: !isEnableBuy ? controller.canBuy() : false,
                width: buttonWidth,
                height: buttonHeight,
                fontSize: fontSize,
              ),
            ],
          );
        });
      },
    );
  }

  double get value => controller.tradingAmount.value / 100;
  SymbolDetailsData? get details => controller.symbol.value.details;
  double get maxVolume => (details?.data.maxVolume ?? 0) / 100;
  double get minVolume => (details?.data.minVolume ?? 0) / 100;
  double get step => (details?.data.stepVolume ?? 0) / 100;

  bool canDecrease(double amount) => value - amount >= minVolume;
  bool canIncrease(double amount) =>
      value + amount <= maxVolume &&
      !controller.isAmountPlusBtnDisabled(details);

  void _onTapMinus(double multiplier) {
    double newValue = value - step * multiplier;
    if (newValue >= minVolume) {
      controller.onAmountChanged(newValue);
    }
  }

  void _onTapPlus(double multiplier) {
    double newValue = value + step * multiplier;
    if (newValue <= maxVolume) {
      controller.onAmountChanged(newValue);
    }
  }

  void _onChangeValue(double inputValue) {
    double adjustedValue = (inputValue / step).round() * step;
    controller.onAmountChanged(min(maxVolume, max(minVolume, adjustedValue)));
  }

  int _getDecimals() {
    if (details == null) return 0;
    if (details!.data.minVolume < 10 || details!.data.stepVolume < 10) {
      return 2;
    } else if (details!.data.minVolume < 100 ||
        details!.data.stepVolume < 100) {
      return 1;
    }
    return 0;
  }

  Widget _buildRateButton(
    Color dcColor,
    String rate,
    String label, {
    bool isBuy = false,
    bool isEnable = true,
    double width = 125,
    double height = 40,
    double fontSize = 14,
  }) {
    return InkWell(
      onTap: !isEnable ? null : () => controller.onTopSellBuyBtn(isBuy),
      child: Container(
        width: width,
        height: height,
        color: !isEnable ? Colors.grey : dcColor,
        alignment: Alignment.center,
        child: Stack(
          children: [
            Center(
              child: Text(
                rate,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 5,
              child: Text(
                label,
                style: THEME.texts.bodyBold.copyWith(
                  fontSize: fontSize - 4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopupMenuButton(bool isIncrease) {
    return PopupMenuButton<int>(
      position: PopupMenuPosition.under,
      icon: Icon(
          isIncrease ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
      itemBuilder: (BuildContext context) {
        return [
          PopupMenuItem(
            padding: const EdgeInsets.all(3),
            child: SizedBox(
              width: 100,
              child: GridView.count(
                shrinkWrap: true,
                crossAxisCount: 2,
                children: List.generate(7, (index) {
                  var item = index + 1;
                  return InkWell(
                    onTap: () {
                      if (isIncrease) {
                        _onTapPlus(item.toDouble());
                      } else {
                        _onTapMinus(item.toDouble());
                      }
                    },
                    child: Center(
                      child: Text(
                        '${isIncrease ? '+' : '-'} ${(item * step).toStringAsFixed(_getDecimals())}',
                        style: THEME.texts.bodyMedium.copyWith(
                          color: (isIncrease
                                  ? canIncrease(item.toDouble())
                                  : canDecrease(item.toDouble()))
                              ? THEME.blue
                              : null,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ];
      },
    );
  }
}
