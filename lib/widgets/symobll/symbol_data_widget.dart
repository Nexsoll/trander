import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/widgets/wrapped/wrapped_appbar.dart';
import 'package:flutter/material.dart';

class SymbolDataWidget extends StatelessWidget {
  const SymbolDataWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: WrappedAppBar(
        showBack: true,
        isCenter: false,
        title: "History",
        subTitle: Text(
          "Tste",
          style: THEME.texts.bodyMediumSecondary.copyWith(fontSize: 12),
        ),
        children: const [
          Icon(Icons.monetization_on, size: 25),
          SizedBox(
            width: 10,
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(15),
        child: Column(
          children: [
            //AmountFieldText()
          ],
        ),
      ),
    );
  }
}
