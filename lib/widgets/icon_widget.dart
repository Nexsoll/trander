import 'package:flutter/material.dart';

class IconWidget extends StatelessWidget {
  final IconData icon;
  final Function()? onTap;
  final double h;
  final Color? color;
  final bool isEnable;
  const IconWidget(
      {super.key,
      this.color,
      required this.icon,
      this.onTap,
      this.h = 10,
      this.isEnable = true});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isEnable ? onTap : null,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: h),
        child: Icon(
          icon,
          size: 24,
          color: isEnable ? color : Colors.grey,
        ),
      ),
    );
  }
}
