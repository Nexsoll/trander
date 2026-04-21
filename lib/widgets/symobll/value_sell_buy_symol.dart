import 'package:ctrader_example_app/main.dart';
import 'package:flutter/material.dart';

class ValueSellBuySymol extends StatelessWidget {
  final String? rate;
  final Color color;
  final double fSize;
  const ValueSellBuySymol(
      {super.key, this.rate, required this.color, this.fSize = 12});

  @override
  Widget build(BuildContext context) {
    if (rate == null || rate!.isEmpty) {
      return Text('----',
          style: THEME.texts.headingBold.copyWith(color: color));
    }
    final List<String> parts = rate!.split('.');
    final String integerPart = parts[0];
    final String decimalPart = parts.length > 1 ? parts[1] : '';

    final String visibleDecimals =
        decimalPart.length > 2 ? decimalPart.substring(0, 2) : decimalPart;
    final int hiddenCount = decimalPart.length > 2 ? decimalPart.length - 2 : 0;

    return Stack(
      children: [
        if (hiddenCount > 0)
          Positioned(
            right: 0,
            bottom: 15,
            // height: 0,
            child: Text(
              '$hiddenCount',
              style: THEME.texts.headingBold.copyWith(
                color: color.withOpacity(0.7),
                fontSize: fSize,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              const SizedBox(
                height: 10,
              ),
              // if (hiddenCount > 0)
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: integerPart,
                      style: THEME.texts.headingBold.copyWith(
                        color: color,
                        fontSize: fSize + 4,
                      ),
                    ),
                    if (visibleDecimals.isNotEmpty) ...[
                      TextSpan(
                        text: '.',
                        style: THEME.texts.headingBold.copyWith(
                          color: color,
                          fontSize: fSize + 4,
                        ),
                      ),
                      TextSpan(
                        text: visibleDecimals,
                        style: THEME.texts.headingBold.copyWith(
                          color: color,
                          fontSize: fSize + 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
