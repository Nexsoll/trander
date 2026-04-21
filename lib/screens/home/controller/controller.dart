import 'package:ctrader_example_app/states/user_state.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';

class NavController extends GetxController {
  RxInt selectedIndex = 0.obs;
    final userState = GetIt.I<UserState>();

  void changeIndex(int index) {
    selectedIndex.value = index;
    // if(index==3){
    //       userState.loadClosedTrades();

    // }
  }

  void onInit() {
    super.onInit();
  }
}
