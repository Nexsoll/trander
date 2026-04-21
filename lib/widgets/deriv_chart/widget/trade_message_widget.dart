import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/models/status_request.dart';
import 'package:flutter/material.dart';

class TradeMessageWidget extends StatelessWidget {
  const TradeMessageWidget({super.key, required this.messages});

  final List<StatusRequest> messages;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      margin: const EdgeInsets.only(left: 50),
      // width: MediaQuery.of(context).size.width * 0.8,

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: messages
            .map((message) => _buildMessageCard(message, context))
            .toList(),
      ),
    );
  }

  Widget _buildMessageCard(StatusRequest message, BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(5),
        color: THEME.background(),
      ),
      // margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Text(
            message.nameSymbol,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            message.isBuy ? 'BUY' : 'SELL',
            style: TextStyle(
              color: message.isBuy ? Colors.blue : Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            message.amount.toString(),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 8),
          if (message.isDone == null) const SizedBox(width: 30),
          if (message.isDone == null)
            Container(
              height: 10,
              width: 10,
              child: CircularProgressIndicator(),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.4),
              child: Text(
                message.msg,
                maxLines: 5,
                style: TextStyle(
                  color: message.isDone == true ? Colors.blue : Colors.red,
                  fontSize: 10,
                ),
              ),
            ),
          if (message.isDone == null) const SizedBox(width: 10),
        ],
      ),
    );
  }
}
