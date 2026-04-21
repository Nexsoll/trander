import 'dart:async';
import 'dart:developer';

import 'package:ctrader_example_app/main.dart';
import 'package:ctrader_example_app/remote/remote_api_manager.dart';
import 'package:ctrader_example_app/screens/account_screen.dart';
import 'package:ctrader_example_app/screens/activity_screen.dart';
import 'package:ctrader_example_app/screens/home/controller/controller.dart';
import 'package:ctrader_example_app/screens/home/controller/quotes_controller.dart';
import 'package:ctrader_example_app/screens/home/navigation_bar_screen/charts_screen.dart';
import 'package:ctrader_example_app/screens/home/navigation_bar_screen/messages_screen.dart';
import 'package:ctrader_example_app/screens/home/navigation_bar_screen/quotes_screen.dart';
import 'package:ctrader_example_app/services/login_manager.dart';
import 'package:ctrader_example_app/services/socket_postions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import '../../states/user_state.dart';
import '../../widgets/deriv_chart/controller/deriv_controller.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  static const String ROUTE_NAME = '/market';

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final NavController navController = Get.put(NavController());
  late DerivController derivController;
  final socketService = SocketService();
  final connectionChecker = InternetConnectionChecker.instance;
  StreamSubscription<InternetConnectionStatus>? subscription;
  final UserState userState = GetIt.I<UserState>();

  final List<Widget> pages = <Widget>[
    const QuotesScreen(),
    const ChartsScreen(),
    const AccountScreen(
      showDeals: true,
    ),
    const ActivityScreen(),
    const MessagesScreen(),
  ];

  @override
  void initState() {
    super.initState();
    Get.put(QuotesController());
    derivController = Get.put(DerivController(context: context));
    socketService.initSocket();
    socketService.connect();
    _onApplicationResumed();
  }

  Future<void> _onApplicationResumed() async {
    LoginManager().saveTraderData(userState);
    await Future.delayed(Duration(seconds: 5));
    subscription = connectionChecker.onStatusChange
        .listen((InternetConnectionStatus status) async {
      var isAuth = userState.selectedTrader.remoteApi.isAutorized;
      var isCon = userState.selectedTrader.remoteApi.isConnected;
      if (status == InternetConnectionStatus.connected && (!isAuth || !isCon)) {
        log('Internet connection available');
        log("resum----------------------------------------------");
        GetIt.I<RemoteAPIManager>().onAppResumed();
      }
    });
  }

  @override
  void dispose() {
    subscription?.cancel();
    socketService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => Scaffold(
          backgroundColor: THEME.background(),
          body: pages[navController.selectedIndex.value],
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: navController.selectedIndex.value,
            onTap: navController.changeIndex,
            backgroundColor: THEME.background(),
            showUnselectedLabels: true,
            selectedItemColor: THEME.blue,
            unselectedItemColor: Colors.grey,
            items: const <BottomNavigationBarItem>[
              BottomNavigationBarItem(
                  icon: Icon(Icons.swap_vert), label: 'Quotes'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.candlestick_chart), label: 'Charts'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.show_chart), label: 'Trade'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.history), label: 'History'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.message), label: 'Messages'),
            ],
          ),
        ));
  }
}

class MarketWatchSection extends StatelessWidget {
  MarketWatchSection({super.key});

  final List<String> instruments = <String>[
    'EUR/USD',
    'GBP/USD',
    'Gold',
    'Apple',
    'Tesla'
  ];
  final List<double> prices = <double>[1.1200, 1.3100, 1800.50, 145.30, 700.20];

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ListView.builder(
        itemCount: instruments.length,
        itemBuilder: (BuildContext context, int index) {
          return ListTile(
            title: Text(instruments[index],
                style: const TextStyle(color: Colors.white)),
            trailing: Text('\$${prices[index]}',
                style: const TextStyle(color: Colors.green)),
          );
        },
      ),
    );
  }
}
