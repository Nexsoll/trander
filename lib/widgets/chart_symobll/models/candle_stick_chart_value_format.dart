import 'dart:math' as math;

import 'format_fn.dart';

class CandleStickChartValueFormat {
  static String _formatDigits(double val) {
    if (val >= 100) {
      return val.floor().toString();
    } else {
      return val.toStringAsFixed(2);
    }
  }

  static FormatFn formatPricesWithAllLetters = (double val) {
    var trillion = math.pow(10, 12);
    var billion = math.pow(10, 9);
    var million = math.pow(10, 6);
    if (val >= trillion) {
      return _formatDigits(val / trillion) + 'T';
    } else if (val >= billion) {
      return _formatDigits(val / billion) + 'B';
    }
    if (val > million) {
      return _formatDigits(val / million) + 'M';
    } else if (val >= 1000) {
      return _formatDigits(val / 1000) + 'K';
    } else {
      return formatPricesWithComma(val);
    }
  };

  static FormatFn formatPricesWithK = (double val) {
    if (val > 999999) {
      return (val / 1000).floor().toString() + 'K';
    } else if (val < 1000) {
      return formatPricesWithComma(val);
    } else {
      return formatPricesWithCommaAndDots(val);
    }
  };

  static FormatFn formatPricesWithCommaAndDots = (double val) {
    var out = val.floor().toString();
    var commaIndex = out.length - 3;
    return out.substring(0, commaIndex) + ',' + out.substring(commaIndex);
  };

  static FormatFn formatPricesWithComma = (double n) {
    var decimals = 2;
    if (n < 1) {
      decimals = 4;
    }
    return n.toStringAsFixed(decimals);
  };
}
