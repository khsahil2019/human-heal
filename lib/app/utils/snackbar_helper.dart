import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:human_heal/app/theme/color/appcolor.dart';

/// Global [ScaffoldMessengerState] key attached to [GetMaterialApp] so snackbars
/// render reliably across GetX routes, MaterialPageRoute pushes, and async callbacks.
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Cleans trailing spaces before punctuation returned by some backend endpoints.
String formatFriendlyMessage(String raw) {
  return raw.trim().replaceAll(RegExp(r'\s+([.!?])'), r'$1');
}

/// Safe, themed snackbar that renders consistently via [rootScaffoldMessengerKey]
/// (with fallback to [ScaffoldMessenger.maybeOf]) and automatically styles error vs success.
void safeSnackbar(
  String title,
  String message, {
  SnackPosition snackPosition = SnackPosition.BOTTOM,
  Color? backgroundColor,
  Color? colorText,
  Duration? duration,
  bool? isError,
}) {
  final lowerTitle = title.toLowerCase();
  final resolvedIsError =
      isError ??
      (backgroundColor == Colors.red ||
          backgroundColor == Colors.redAccent ||
          backgroundColor == appColor.errorColor ||
          lowerTitle.contains('error') ||
          lowerTitle.contains('fail') ||
          lowerTitle.contains('expired') ||
          lowerTitle.contains('invalid') ||
          lowerTitle.contains('warning'));

  final Color bg =
      backgroundColor ??
      (resolvedIsError ? appColor.errorColor : appColor.primaryColor);
  final Color fg = colorText ?? Colors.white;
  final IconData icon = resolvedIsError
      ? Icons.error_outline_rounded
      : Icons.check_circle_outline_rounded;

  final cleanTitle = formatFriendlyMessage(title);
  final cleanMsg = formatFriendlyMessage(message);

  WidgetsBinding.instance.addPostFrameCallback((_) {
    try {
      final messenger =
          rootScaffoldMessengerKey.currentState ??
          (Get.context != null ? ScaffoldMessenger.maybeOf(Get.context!) : null);

      if (messenger != null) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: bg,
            elevation: 6,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            duration: duration ?? const Duration(seconds: 3),
            content: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: fg, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (cleanTitle.isNotEmpty)
                        Text(
                          cleanTitle,
                          style: TextStyle(
                            color: fg,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      if (cleanMsg.isNotEmpty) ...[
                        if (cleanTitle.isNotEmpty) const SizedBox(height: 2),
                        Text(
                          cleanMsg,
                          style: TextStyle(color: fg, fontSize: 13.5),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
        return;
      }

      if (Get.context != null) {
        Get.snackbar(
          cleanTitle,
          cleanMsg,
          snackPosition: snackPosition,
          backgroundColor: bg,
          colorText: fg,
          duration: duration ?? const Duration(seconds: 3),
        );
      }
    } catch (e) {
      debugPrint('[SnackbarHelper] Could not show snackbar: $e');
    }
  });
  WidgetsBinding.instance.ensureVisualUpdate();
}
