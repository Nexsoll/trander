import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

import '../widgets/chart_vertical_line_date.dart';

// ignore: avoid_classes_with_only_static_members
class GridLineHelper {
  static List<double> getHorizontalGridLines({
    required double max,
    required double min,
    required int minLineCount,
  }) {
    if (min.isInfinite ||
        max.isInfinite ||
        min.isNaN ||
        max.isNaN ||
        min >= max) {
      return [0.0]; // قيمة افتراضية آمنة
    }
    // إضافة هامش 10%
    double margin = (max - min).abs() * 0.1;
    max = max + margin;
    min = min - margin;

    var diff = max - min;

    // إذا كان الفرق بين القيم صغير جدًا نستخدم دقة أكبر بعد الفاصلة العشرية
    double step = diff / (minLineCount - 1);

    // تقريب الخطوة لأقرب قيمة مناسبة
    step = roundToNearest(step);

    List<double> gridLines = [];
    double current = (min / step).floor() * step; // بدءًا من قيمة مقربة

    // إضافة خطوة قبل min
    gridLines.add(
        roundToFixed(current - step, 4)); // تحديد دقة أكبر بعد الفاصلة العشرية

    while (current <= max) {
      gridLines
          .add(roundToFixed(current, 4)); // تحديد دقة أكبر بعد الفاصلة العشرية
      current += step;
    }

    // إضافة خطوة بعد max
    gridLines
        .add(roundToFixed(current, 4)); // تحديد دقة أكبر بعد الفاصلة العشرية

    return gridLines;
  }

  static double roundToNearest(double value) {
    if (value <= 0) return 0;

    int magnitude = (math.log(value) / math.log(10)).floor();
    double power = math.pow(10, magnitude).toDouble(); // تحويل num إلى double

    List<double> possibleSteps = [
      1 * power,
      2 * power,
      2.5 * power,
      5 * power,
      10 * power
    ];

    double closestStep = possibleSteps
        .reduce((a, b) => (value - a).abs() < (value - b).abs() ? a : b);
    return closestStep;
  }

  static List<ChartVerticalLineDate> getVerticalLinesDates({
    required List<DateTime> dates,
    int nDates = 4,
    bool monthDayYear = true,
  }) {
    if (dates.isEmpty) {
      return [];
    }
    var firstDate = dates.first;
    var lastDate = dates.last;
    int minDateDistance = 3;
    if (dates.length < minDateDistance * nDates + minDateDistance) {
      nDates = ((dates.length - minDateDistance) / minDateDistance).floor();
    }
    if (nDates == 0) {
      return [];
    }

    List<ChartVerticalLineDate> list = [];
    if (lastDate.year == firstDate.year && lastDate.month == firstDate.month) {
      // same year same month
      var dateDistance = dates.length ~/ nDates;
      for (var i = 1; i <= nDates; i++) {
        var dateIndex = i * dateDistance;
        var dateTime = dates[dateIndex];
        list.add(ChartVerticalLineDate(
          dateTime: dateTime,
          label: intl.DateFormat('dd').format(dateTime),
          index: dateIndex,
        ));
      }
    } else if (lastDate.year > firstDate.year) {
      // different years
      for (var i = firstDate.year + 1; i <= lastDate.year; i++) {
        var dateIndex = dates.indexWhere((d) => d.year == i);
        if (dateIndex != -1) {
          // Added check to prevent error when dateIndex is -1
          var dateTime = dates[dateIndex];
          list.add(ChartVerticalLineDate(
            dateTime: dateTime,
            label: dateTime.year.toString(),
            index: dateIndex,
          ));
        }
      }
    } else {
      // same year not same month
      var firstMonth = firstDate.month;
      var lastMonth = lastDate.month;
      for (var i = firstMonth + 1; i <= lastMonth; i++) {
        var dateIndex = dates.indexWhere((d) => d.month == i);
        if (dateIndex != -1) {
          // Added check to prevent error when dateIndex is -1
          var dateTime = dates[dateIndex];
          list.add(ChartVerticalLineDate(
            dateTime: dateTime,
            label: intl.DateFormat('MMM').format(dateTime),
            index: dateIndex,
          ));
        }
      }
    }
    return list;
  }

  static List<double> getVolumeGridLines(List<double> volumeList,
      {double? max}) {
    if (volumeList.isEmpty) return []; // Added check for empty volumeList
    if (max == null) {
      max = volumeList.first;
      for (var i = 0; i < volumeList.length; i++) {
        if (volumeList[i] > (max ?? 0)) {
          max = volumeList[i];
        }
      }
    }
    if (max == 0) return [0.0]; // Handle case where max volume is 0

    var string = (max ?? 0).floor().toString();
    var firstNum = double.parse(string.characters.toList().first);
    var times10 = string.length - 1;
    var pow10 = math.pow(10, times10).toDouble();
    if (firstNum > 5 || firstNum == 5 && (max ?? 0) >= firstNum * pow10 * 1.2) {
      return [5.0 * pow10];
    } else if (firstNum == 5 || firstNum == 4) {
      return [2.5 * pow10];
    } else if (firstNum == 3 ||
        firstNum == 2 && (max ?? 0) >= 2 * pow10 * 1.15) {
      return [2.0 * pow10];
    } else if (firstNum == 1 &&
        (max ?? 0) >= 1000000000 &&
        (max ?? 0) <= 1500000000) {
      return [1000000000.0, 500000000.0];
    } else if (firstNum == 2 || firstNum == 1 && (max ?? 0) >= pow10 * 1.2) {
      return [pow10];
    } else {
      string = ((max ?? 0) / 2).floor().toString();
      firstNum = double.parse(string.characters.toList().first);
      times10 = string.length - 1;
      pow10 = math.pow(10, times10).toDouble();
      return [firstNum * pow10];
    }
  }
}

double roundToFixed(double d, [int n = 2]) {
  return (d * math.pow(10, n)).roundToDouble() / math.pow(10, n);
}
