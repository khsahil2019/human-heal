import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:human_heal/app/controllers/wallet_controller.dart';
import 'package:human_heal/app/modules/wallet/add_amount_screen.dart';
import 'package:human_heal/app/theme/color/appcolor.dart';
import 'package:human_heal/app/utils/snackbar_helper.dart';

/// Displays a Human Heal-themed insufficient balance popup with a clear breakdown
/// and a direct button to top up the user's wallet.
Future<void> showInsufficientBalanceDialog(
  BuildContext context, {
  required double walletBalance,
  required double requiredAmount,
  String? serverMessage,
  VoidCallback? onWalletUpdated,
}) async {
  final shortfall = (requiredAmount - walletBalance) > 0
      ? (requiredAmount - walletBalance)
      : 0.0;
  final cleanServerMsg =
      serverMessage != null && serverMessage.trim().isNotEmpty
      ? formatFriendlyMessage(serverMessage)
      : null;

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: appColor.primaryColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: appColor.primaryColor,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Insufficient Wallet Balance',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: appColor.textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              cleanServerMsg ??
                  'Please add money to your Human Heal wallet to complete this booking.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: appColor.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF6FAF6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: appColor.primaryColor.withValues(alpha: 0.22),
                ),
              ),
              child: Column(
                children: [
                  _AmountRow(
                    label: 'Current Balance',
                    value: '₹${walletBalance.toStringAsFixed(2)}',
                    valueColor: appColor.errorColor,
                  ),
                  const SizedBox(height: 8),
                  _AmountRow(
                    label: 'Required Amount',
                    value: '₹${requiredAmount.toStringAsFixed(2)}',
                    valueColor: appColor.textColor,
                  ),
                  if (shortfall > 0) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1, color: appColor.borderColor),
                    ),
                    _AmountRow(
                      label: 'Amount Needed',
                      value: '₹${shortfall.toStringAsFixed(2)}',
                      valueColor: appColor.primaryColor,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: appColor.textColor,
                      side: const BorderSide(color: appColor.borderColor),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.pop(dialogContext);
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AddAmountScreen(),
                        ),
                      );
                      if (Get.isRegistered<WalletController>()) {
                        await Get.find<WalletController>().fetchWalletData();
                      }
                      onWalletUpdated?.call();
                    },
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text(
                      'Add Money',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: appColor.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Displays a clean white-and-green/red Human Heal themed error or notice popup.
Future<void> showThemedMessageDialog(
  BuildContext context, {
  required String title,
  required String message,
  bool isError = true,
  String buttonLabel = 'OK',
}) async {
  final accent = isError ? appColor.errorColor : appColor.primaryColor;
  final icon = isError
      ? Icons.error_outline_rounded
      : Icons.check_circle_outline_rounded;

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accent, size: 30),
            ),
            const SizedBox(height: 14),
            Text(
              formatFriendlyMessage(title),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: appColor.textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              formatFriendlyMessage(message),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: appColor.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: ElevatedButton.styleFrom(
                  backgroundColor: appColor.primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  buttonLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AmountRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _AmountRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13.5, color: appColor.textSecondary),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
