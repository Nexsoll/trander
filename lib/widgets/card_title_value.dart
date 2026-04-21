import 'package:ctrader_example_app/main.dart';
import 'package:flutter/material.dart';

class CardTitleValue extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const CardTitleValue(
      {super.key, required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: <Widget>[
          Text(label, style: THEME.texts.bodyMediumSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              ". . " * 18,
              style: THEME.texts.bodyMediumSecondary.copyWith(
                color: Colors.grey.withOpacity(0.5),
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 8),
          Text(value,
              style: THEME.texts.bodyMediumSecondary.copyWith(color: color)),
        ],
      ),
    );
  }
}
