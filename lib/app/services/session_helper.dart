import 'package:get/get.dart';
import 'package:human_heal/app/controllers/appointment_controller.dart';
import 'package:human_heal/app/controllers/lab_order_controller.dart';
import 'package:human_heal/app/controllers/profile_controller.dart';
import 'package:human_heal/app/controllers/wallet_controller.dart';
import 'package:human_heal/app/services/token_storage.dart';
import 'package:human_heal/app/services/user_storage.dart';

/// Clears persisted auth credentials and resets cached user-scoped controllers
/// so stale wallet balances or booking lists never leak across sessions.
Future<void> clearSessionData() async {
  await TokenStorage.clearToken();
  await UserStorage.clearUser();

  if (Get.isRegistered<WalletController>()) {
    Get.find<WalletController>().clearData();
    Get.delete<WalletController>(force: true);
  }
  if (Get.isRegistered<AppointmentController>()) {
    Get.find<AppointmentController>().appointments.clear();
    Get.delete<AppointmentController>(force: true);
  }
  if (Get.isRegistered<OrderListController>()) {
    Get.find<OrderListController>().orders.clear();
    Get.delete<OrderListController>(force: true);
  }
  if (Get.isRegistered<ProfileController>()) {
    Get.find<ProfileController>().user.value = null;
    Get.delete<ProfileController>(force: true);
  }
}
