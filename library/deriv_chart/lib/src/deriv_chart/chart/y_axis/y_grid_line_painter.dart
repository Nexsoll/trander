import 'package:deriv_chart/src/theme/painting_styles/grid_style.dart';
import 'package:flutter/material.dart';

/// A `CustomPainter` that paints the Y axis grids.
class YGridLinePainter extends CustomPainter {
  /// Initializes `CustomPainter` that paints the Y axis grids.
  YGridLinePainter({
    required this.gridLineQuotes,
    required this.quoteToCanvasY,
    required this.style,
    required this.labelWidth,
  });

  /// The list of quotes.
  final List<double> gridLineQuotes;

  /// Conversion function for converting quote to chart's canvas' Y position.
  final double Function(double) quoteToCanvasY;

  /// The style of chart's grid.
  final GridStyle style;

  /// The width of the grid line's label
  final double labelWidth;

  @override
  void paint(Canvas canvas, Size size) {
    for (final double quote in gridLineQuotes) {
      final double y = quoteToCanvasY(quote);

      // رسم الخط المتقطع على المحور Y
      _drawDashedLine(
        canvas,
        Offset(0, y),
        Offset(
          size.width - labelWidth - style.labelHorizontalPadding * 2,
          y,
        ),
      );
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end) {
    const double dashWidth = 5.0;
    const double dashSpace = 5.0;

    double distance = (end.dx - start.dx).abs();
    double dashCount = distance / (dashWidth + dashSpace);

    final paint = Paint()
      ..color = Colors.grey.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    for (int i = 0; i < dashCount; i++) {
      double startX = start.dx + (i * (dashWidth + dashSpace));
      double endX = startX + dashWidth;

      if (endX > end.dx) {
        endX = end.dx;
      }

      // رسم الجزء المتقطع
      canvas.drawLine(
        Offset(startX, start.dy),
        Offset(endX, end.dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(YGridLinePainter oldDelegate) => true;

  @override
  bool shouldRebuildSemantics(YGridLinePainter oldDelegate) => false;
}
