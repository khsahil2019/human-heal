import 'package:get/get.dart';
import 'package:human_heal/app/utils/snackbar_helper.dart';

class CustomSnackbar {
  static void show({
    required String title,
    required String message,
    bool isError = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    safeSnackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      isError: isError,
      duration: duration,
    );
  }
}
