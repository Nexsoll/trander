import 'package:flutter/material.dart';

class SLTpPrinter extends CustomPainter {
  final double position;
  final String label;
  final String? subtitle; // New subtitle parameter
  final Color color;
  final double fontSize;
  final double subtitleFontSize; // New subtitle font size
  final double cardWidth;
  final double cardHeight;
  final double borderRadius;
  final bool hasArrow;
  final bool bgLable;

  SLTpPrinter({
    required this.position,
    required this.label,
    this.subtitle,
    this.color = Colors.red,
    this.fontSize = 12.0,
    this.subtitleFontSize = 8.0,
    this.cardWidth = 80.0,
    this.cardHeight = 24.0,
    this.borderRadius = 6.0,
    this.hasArrow = true,
    this.bgLable = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // Draw subtitle if exists
    if (subtitle != null) {
      final subtitleSpan = TextSpan(
        text: subtitle,
        style: TextStyle(
          color: color,
          fontSize: subtitleFontSize,
          fontWeight: FontWeight.bold,
        ),
      );
      final subtitlePainter = TextPainter(
        text: subtitleSpan,
        textDirection: TextDirection.ltr,
      )..layout();

      subtitlePainter.paint(
          canvas, Offset(8.0, position - (cardHeight + 7) / 2));
    }

    // Main label text
    final textSpan = TextSpan(
      text: label,
      style: TextStyle(
        color: bgLable ? Colors.white : Colors.white,
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();

    final arrowWidth = hasArrow ? 12.0 : 0.0;
    final boxRight = size.width;
    final boxLeft = boxRight - cardWidth;
    final boxTop = position - cardHeight / 2;
    final boxBottom = boxTop + cardHeight;

    // Draw dashed line
    final dashWidth = 5.0;
    final dashSpace = 5.0;
    double startX = 0.0;
    while (startX < boxLeft) {
      canvas.drawLine(
        Offset(startX, position),
        Offset(startX + dashWidth, position),
        paint,
      );
      startX += dashWidth + dashSpace;
    }

    // Draw remaining line if any
    if (startX < boxLeft) {
      canvas.drawLine(
        Offset(startX, position),
        Offset(boxLeft, position),
        paint,
      );
    }

    // Draw center circle
    canvas.drawCircle(
      Offset(size.width / 2, position),
      5.0,
      paint
        ..style = PaintingStyle.fill
        ..color = color.withOpacity(0.3),
    );
    canvas.drawCircle(
      Offset(size.width / 2, position),
      7.0,
      paint
        ..style = PaintingStyle.stroke
        ..color = color,
    );

    // Draw rounded rectangle
    final boxRect =
        Rect.fromLTRB(boxLeft + arrowWidth, boxTop, boxRight, boxBottom);
    final boxRRect = RRect.fromRectAndRadius(
      boxRect,
      Radius.circular(borderRadius),
    );

    if (bgLable) {
      // Solid background
      canvas.drawRRect(
        boxRRect,
        paint..style = PaintingStyle.fill,
      );
    } else {
      // Subtle blurred background
      final blurPaint = Paint()
        ..color = color.withOpacity(0.5)
        ..style = PaintingStyle.fill;

      canvas.drawRRect(boxRRect, blurPaint);

      // Dashed border
      final dashPaint = Paint()
        ..color = color
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;

      _drawDashedRect(
        canvas: canvas,
        rect: boxRect,
        borderRadius: borderRadius,
        dashWidth: dashWidth,
        dashSpace: dashSpace,
        paint: dashPaint,
      );
    }

    // Draw arrow
    final arrowPath = Path()
      ..moveTo(boxLeft + arrowWidth, boxTop + borderRadius)
      ..quadraticBezierTo(boxLeft + arrowWidth, boxTop,
          boxLeft + arrowWidth - borderRadius, boxTop)
      ..lineTo(boxLeft, position)
      ..lineTo(boxLeft + arrowWidth - borderRadius, boxBottom)
      ..quadraticBezierTo(boxLeft + arrowWidth, boxBottom, boxLeft + arrowWidth,
          boxBottom - borderRadius)
      ..close();

    if (bgLable) {
      canvas.drawPath(arrowPath, paint..style = PaintingStyle.fill);
    } else {
      // Draw arrow with subtle background
      final arrowBlurPaint = Paint()
        ..color = color.withOpacity(0.1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0)
        ..style = PaintingStyle.fill;

      canvas.drawPath(arrowPath, arrowBlurPaint);

      // Dashed arrow border
      _drawDashedPath(
        canvas: canvas,
        path: arrowPath,
        dashWidth: dashWidth,
        dashSpace: dashSpace,
        paint: paint,
      );
    }

    // Draw main text
    textPainter.paint(
      canvas,
      Offset(
        boxLeft + arrowWidth + (cardWidth - arrowWidth - textPainter.width) / 2,
        boxTop + (cardHeight - textPainter.height) / 2,
      ),
    );

    // Draw borders if bgLable is true
    if (bgLable) {
      paint.style = PaintingStyle.stroke;
      canvas.drawRRect(boxRRect, paint);
      canvas.drawPath(arrowPath, paint);
    }
  }

  // Helper to draw dashed rectangle
  void _drawDashedRect({
    required Canvas canvas,
    required Rect rect,
    required double borderRadius,
    required double dashWidth,
    required double dashSpace,
    required Paint paint,
  }) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(borderRadius)));
    _drawDashedPath(
      canvas: canvas,
      path: path,
      dashWidth: dashWidth,
      dashSpace: dashSpace,
      paint: paint,
    );
  }

  // Helper to draw dashed path
  void _drawDashedPath({
    required Canvas canvas,
    required Path path,
    required double dashWidth,
    required double dashSpace,
    required Paint paint,
  }) {
    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final start = metric.getTangentForOffset(distance)?.position;
        final end = metric.getTangentForOffset(distance + dashWidth)?.position;
        if (start != null && end != null) {
          canvas.drawLine(start, end, paint);
        }
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(SLTpPrinter oldDelegate) =>
      position != oldDelegate.position ||
      label != oldDelegate.label ||
      subtitle != oldDelegate.subtitle ||
      color != oldDelegate.color ||
      fontSize != oldDelegate.fontSize ||
      subtitleFontSize != oldDelegate.subtitleFontSize ||
      cardWidth != oldDelegate.cardWidth ||
      cardHeight != oldDelegate.cardHeight ||
      borderRadius != oldDelegate.borderRadius ||
      bgLable != oldDelegate.bgLable;
}
