import 'dart:math';

import 'package:flutter/material.dart';

class CircularModel {
  final Widget child;
  final bool isIcon;
  final ProtoOATrendbarPeriod period;
  final Function()? onTap;
  CircularModel({
    required this.child,
    required this.isIcon,
    this.onTap,
    this.period = ProtoOATrendbarPeriod.m1,
  });
}

enum ProtoOATrendbarPeriod {
  undefined,
  m1,
  m2,
  m3,
  m4,
  m5,
  m10,
  m15,
  m30,
  h1,
  h4,
  h12,
  d1,
  w1,
  mn1;

  static const List<ProtoOATrendbarPeriod> minutePeriods = [
    ProtoOATrendbarPeriod.m1,
    ProtoOATrendbarPeriod.m2,
    ProtoOATrendbarPeriod.m3,
    ProtoOATrendbarPeriod.m4,
    ProtoOATrendbarPeriod.m5,
    ProtoOATrendbarPeriod.m10,
    ProtoOATrendbarPeriod.m15,
    ProtoOATrendbarPeriod.m30,
  ];

  static const List<ProtoOATrendbarPeriod> hourlyPeriods = [
    ProtoOATrendbarPeriod.h1,
    ProtoOATrendbarPeriod.h4,
    ProtoOATrendbarPeriod.h12,
  ];

  static const List<ProtoOATrendbarPeriod> dailyPeriods = [
    ProtoOATrendbarPeriod.d1,
    ProtoOATrendbarPeriod.w1,
    ProtoOATrendbarPeriod.mn1,
  ];
}

class CircularMenu extends StatelessWidget {
  const CircularMenu({
    super.key,
    required this.onClose,
    required this.menuItems,
    required this.period,
  });
  final List<CircularModel> menuItems;
  final Function onClose;
  final ProtoOATrendbarPeriod period;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        GestureDetector(
          onTap: () => onClose(),
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.transparent, width: 50),
            ),
          ),
        ),
        GestureDetector(
          onTap: () => onClose(),
          child: CustomPaint(
            size: const Size(200, 210),
            painter: DividerCirclePainter(menuItems, period),
          ),
        ),
        ...List.generate(menuItems.length, (index) {
          final double angle = index * (pi / 7);
          final double radius = 100;
          var model = menuItems[index];
          return Positioned(
            left: 100 + radius * cos(angle) + 5,
            top: 100 + radius * sin(angle) + 5,
            child: GestureDetector(
                onTap: () {
                  model.onTap?.call();
                  onClose();
                },
                child: Container(
                    alignment: Alignment.center,
                    height: 40,
                    width: 40,
                    child: model.child)),
          );
        }),
      ],
    );
  }
}

class DividerCirclePainter extends CustomPainter {
  DividerCirclePainter(this.menuItems, this.period);
  final List<CircularModel> menuItems;
  final ProtoOATrendbarPeriod period;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 50;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    double angleStep = (2 * pi / menuItems.length);
    for (int i = 0; i < menuItems.length; i++) {
      var model = menuItems[i];

      if (model.period == period) {
        paint.color = Colors.blue.shade300;
      } else {
        paint.color = Colors.blue;
      }

      double startAngle = angleStep * i - 0.22;

      // رسم الفاصل لكل عنصر
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        angleStep - 0.002,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return false;
  }
}
