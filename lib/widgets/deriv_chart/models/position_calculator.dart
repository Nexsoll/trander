import 'package:ctrader_example_app/models/asset_data.dart';
import 'package:ctrader_example_app/models/position_data.dart';
import 'package:ctrader_example_app/models/symbol_data.dart';

class PositionCalculator {
  static String calculateTakeProfit(PositionData position, SymbolData symbol) {
    final int tpRateDist = (position.rate - (position.takeProfit ?? 0)).abs();
    final double expProfit =
        SymbolData.humanicRateFromSystem(tpRateDist) * position.volume / 100;
    final AssetData? asset = symbol.trader.tree.asset(symbol.quoteAssetId);
    return asset?.formattedValue(expProfit, units: true) ?? expProfit.toString();
  }

  static String calculateStopLoss(PositionData position, SymbolData symbol) {
    final double expLoss = _calculateExpectedLoss(position);
    final AssetData? asset = symbol.trader.tree.asset(symbol.quoteAssetId);
    return asset?.formattedValue(expLoss, units: true) ?? expLoss.toString();
  }

  static double _calculateExpectedLoss(PositionData position) {
    if (position.volume.isNegative) {
      final int slRateDist = (position.rate - position.stopLoss!).abs();
      return SymbolData.humanicRateFromSystem(slRateDist) * position.volume / 100;
    }
    return SymbolData.humanicRateFromSystem(position.trailingStopDistance ?? 0) *
        position.volume /
        100;
  }

  static String? calculatePips(PositionData position, int value) {
    final double pipsValue = SymbolData.humanicRateFromSystem(value);
    return position.symbol?.details?.formattedPips(humanic: pipsValue);
  }
}