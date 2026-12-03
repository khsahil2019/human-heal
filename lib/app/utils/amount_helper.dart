/// Utilities for parsing, formatting, and validating monetary amounts and order IDs.
class AmountHelper {
  /// Parses a currency string such as `"Rs.999"`, `"₹1,200.50"`, or `"200"`
  /// without stripping decimal points.
  static double parse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 0.0;
    final cleaned = raw.replaceAll(',', '').trim();
    final match = RegExp(r'\d+(?:\.\d+)?').firstMatch(cleaned);
    if (match == null) return 0.0;
    return double.tryParse(match.group(0)!) ?? 0.0;
  }

  /// Formats a numeric amount cleanly for backend APIs (e.g. `200.0` -> `"200"`).
  static String formatForApi(double amount) {
    if (amount == amount.roundToDouble()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2);
  }

  /// Converts rupee amount to integer paise safely using rounding.
  static int toPaise(double amount) {
    return (amount * 100).round();
  }

  /// Checks whether [orderId] matches Razorpay's `order_...` identifier format.
  static bool isValidRazorpayOrderId(String? orderId) {
    if (orderId == null) return false;
    final trimmed = orderId.trim();
    return trimmed.startsWith('order_') && trimmed.length > 6;
  }
}
