// import 'package:ctrader_example_app/models/order_data.dart';
// import 'package:ctrader_example_app/models/position_data.dart';
// import 'package:ctrader_example_app/services/socket_postions.dart';
import 'package:ctrader_example_app/states/user_state.dart';
import 'package:get_it/get_it.dart';
import 'package:flutter/material.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  @override
  void dispose() {
    super.dispose();
  }

  var userState = GetIt.I<UserState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Messages')),
      body: ListView(
        children: <Widget>[
          ListTile(
            onTap: () {},
            title: Text('Connect to Server',
                style: TextStyle(color: Colors.white)),
            subtitle: Text('Tap to establish socket connection',
                style: TextStyle(color: Colors.grey)),
            trailing: Icon(Icons.notifications, color: Colors.blue),
          ),
          ListTile(
            onTap: () {
              // final List<PositionData> positions = userState
              //     .selectedTrader.positionsManager.activities
              //     .toList()
              //     .reversed
              //     .toList();
              // final List<OrderData> orders =
              //     userState.selectedTrader.ordersManager.activities.toList();
              // SocketService().sendCloseMultipleTradesOrders(orders);
              // // socketService.sendCloseMultipleTrades(positions);
            },
            title: Text('Send Test Message',
                style: TextStyle(color: Colors.white)),
            subtitle: Text('Tap to send sample data',
                style: TextStyle(color: Colors.grey)),
            trailing: Icon(Icons.send, color: Colors.blue),
          ),
        ],
      ),
    );
  }
}
