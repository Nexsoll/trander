import 'package:flutter/material.dart';

class BtnAmount extends StatelessWidget {
  const BtnAmount(
      {super.key,
      required this.title,
      this.onTap,
      this.color,
      this.disabled = false});
  final String title;
  final Function()? onTap;
  final Color? color;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: disabled
          ? item()
          : InkWell(
              child: item(),
              onTap: onTap,
            ),
    );
  }

  Widget item() {
    return Padding(
        padding: const EdgeInsets.all(5),
        child: Text(title,
            overflow: TextOverflow.ellipsis,
            softWrap: true,
            style: TextStyle(
              color: color,
              overflow: TextOverflow.ellipsis,
            )));
  }
}
