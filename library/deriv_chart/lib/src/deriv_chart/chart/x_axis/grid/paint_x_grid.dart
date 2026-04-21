import 'package:deriv_chart/src/deriv_chart/chart/helpers/paint_functions/paint_text.dart';
import 'package:deriv_chart/src/deriv_chart/chart/x_axis/grid/check_new_day.dart';
import 'package:deriv_chart/src/deriv_chart/chart/x_axis/grid/time_label.dart';
import 'package:deriv_chart/src/deriv_chart/chart/y_axis/y_axis_config.dart';
import 'package:deriv_chart/src/theme/chart_theme.dart';
import 'package:deriv_chart/src/theme/painting_styles/grid_style.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Paints x-axis grid lines and labels.
void paintXGrid(
  Canvas canvas,
  Size size, {
  required List<double> xCoords,
  required ChartTheme style,
  required List<DateTime> timestamps,
  required double msPerPx,
}) {
  assert(timestamps.length == xCoords.length);
  final GridStyle gridStyle =
      style.gridStyle.copyWith(gridLineColor: Colors.grey.withOpacity(0.5));

  _paintTimeGridLines(
    canvas,
    size,
    xCoords,
    style,
    gridStyle,
    timestamps,
    msPerPx,
  );

  if (kIsWeb) {
    _paintTimeLabelsWeb(
      canvas,
      size,
      xCoords: xCoords,
      gridStyle: gridStyle,
      timestamps: timestamps,
    );
  } else {
    _paintTimeLabels(
      canvas,
      size,
      xCoords: xCoords,
      gridStyle: gridStyle,
      timestamps: timestamps,
    );
  }
}

void _paintTimeGridLines(
  Canvas canvas,
  Size size,
  List<double> xCoords,
  ChartTheme style,
  GridStyle gridStyle,
  List<DateTime> time,
  double msPerPx,
) {
  for (int i = 0; i < xCoords.length; i++) {
    YAxisConfig.instance.yAxisClipping(canvas, size, () {
      // إعداد الـ Paint
      final paint = Paint()
        ..color = (msPerPx < 300000 && checkNewDate(time[i]))
            ? style.verticalBarrierStyle.color
            : gridStyle.gridLineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5;

      // رسم الخط المتقطع
      _drawDashedLine(canvas, paint, xCoords[i], 0, xCoords[i],
          size.height - gridStyle.xLabelsAreaHeight);
    });
  }
}

/// رسم خط متقطع باستخدام path
void _drawDashedLine(
    Canvas canvas, Paint paint, double x1, double y1, double x2, double y2) {
  const double dashWidth = 5.0;
  const double dashSpace = 5.0;

  double distance = (y2 - y1).abs();
  double dashCount = distance / (dashWidth + dashSpace);

  for (int i = 0; i < dashCount; i++) {
    double startY = y1 + (i * (dashWidth + dashSpace));
    double endY = startY + dashWidth;

    if (endY > y2) {
      endY = y2;
    }

    // رسم الجزء المتقطع
    canvas.drawLine(
      Offset(x1, startY),
      Offset(x1, endY),
      paint,
    );
  }
}

void _paintTimeLabels(
  Canvas canvas,
  Size size, {
  required List<double> xCoords,
  required GridStyle gridStyle,
  required List<DateTime> timestamps,
}) {
  for (int index = 0; index < timestamps.length; index++) {
    paintText(
      canvas,
      text: timeLabel(timestamps[index]),
      anchor: Offset(
        xCoords[index],
        size.height - gridStyle.xLabelsAreaHeight / 2,
      ),
      style: gridStyle.xLabelStyle,
    );
  }
}

void _paintTimeLabelsWeb(
  Canvas canvas,
  Size size, {
  required List<double> xCoords,
  required GridStyle gridStyle,
  required List<DateTime> timestamps,
}) {
  final TextStyle textStyle = TextStyle(
    fontSize: gridStyle.xLabelStyle.fontSize,
    height: gridStyle.xLabelStyle.height,
    color: gridStyle.xLabelStyle.color,
  );

  for (int index = 0; index < timestamps.length; index++) {
    paintText(
      canvas,
      text: timeLabel(timestamps[index]),
      anchor: Offset(
        xCoords[index],
        size.height - gridStyle.xLabelsAreaHeight / 2,
      ),
      style: textStyle,
    );
  }
}
