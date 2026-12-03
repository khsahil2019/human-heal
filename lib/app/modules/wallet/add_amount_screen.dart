import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:human_heal/app/controllers/wallet_controller.dart';
import 'package:human_heal/app/data/constants.dart';
import 'package:human_heal/app/services/token_storage.dart';
import 'package:human_heal/app/services/user_storage.dart';
import 'package:human_heal/app/theme/color/appcolor.dart';
import 'package:human_heal/app/utils/amount_helper.dart';
import 'package:human_heal/app/utils/wallet_dialog_helper.dart';
import 'package:human_heal/app/widgets/custom_snackbar.dart';
import 'package:http/http.dart' as http;
import 'package:razorpay_flutter/razorpay_flutter.dart';

class AddAmountScreen extends StatefulWidget {
  const AddAmountScreen({super.key});

  @override
  State<AddAmountScreen> createState() => _AddAmountScreenState();
}

class _AddAmountScreenState extends State<AddAmountScreen> {
  final TextEditingController _amountController = TextEditingController();
  late Razorpay _razorpay;
  late final WalletController _walletController;

  String? razorpayKeyId;
  String? _currentOrderId;
  String _currency = 'INR';
  double? _pendingAmount;
  bool _isProcessing = false;
  final List<int> _presetAmounts = [50, 100, 200, 500, 1000];

  @override
  void initState() {
    super.initState();
    _walletController = Get.isRegistered<WalletController>()
        ? Get.find<WalletController>()
        : Get.put(WalletController());
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    _fetchPaymentKeys();
  }

  Future<void> _fetchPaymentKeys() async {
    try {
      final token = await TokenStorage.getToken() ?? '';

      log("🟡 [Step 1] Fetching Razorpay Keys...");

      final response = await http
          .get(
            Uri.parse("${AppConstants.baseUrl}/get-payment-keys"),
            headers: {
              if (token.isNotEmpty) "Authorization": "Bearer $token",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 15));

      log("🟡 Payment Key Response: ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final keyId = data['key_id']?.toString().trim() ?? '';
        if (data['status']?.toString() == "1" && keyId.isNotEmpty) {
          if (mounted) {
            setState(() {
              razorpayKeyId = keyId;
            });
          } else {
            razorpayKeyId = keyId;
          }
          log("✅ Razorpay Key Loaded: $razorpayKeyId");
        } else {
          CustomSnackbar.show(
            title: "⚠️ Razorpay Key Error",
            message:
                data['message']?.toString() ?? "Payment key missing in response",
            isError: true,
          );
        }
      } else {
        CustomSnackbar.show(
          title: "⚠️ Server Error",
          message: "Failed to load payment key (${response.statusCode})",
          isError: true,
        );
      }
    } catch (e) {
      log("❌ Error fetching payment keys: $e");
      CustomSnackbar.show(
        title: "⚠️ Fetch Key Exception",
        message: "Unable to connect to payment server.",
        isError: true,
      );
    }
  }

  @override
  void dispose() {
    _razorpay.clear();
    _amountController.dispose();
    super.dispose();
  }

  void _setPresetAmount(int amount) {
    setState(() => _amountController.text = amount.toString());
  }

  Future<void> _proceedToPayment() async {
    if (_isProcessing) return;

    final double amount = AmountHelper.parse(_amountController.text);

    log("🟡 [Step 2] Proceeding to payment with amount: $amount");

    if (amount <= 0) {
      CustomSnackbar.show(
        title: "⚠️ Invalid Amount",
        message: "Enter a valid amount greater than 0.",
        isError: true,
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      if (razorpayKeyId == null || razorpayKeyId!.isEmpty) {
        await _fetchPaymentKeys();
      }

      if (razorpayKeyId == null || razorpayKeyId!.isEmpty) {
        CustomSnackbar.show(
          title: "⚠️ Payment Key Missing",
          message: "Unable to load Razorpay key. Please try again.",
          isError: true,
        );
        return;
      }

      final user = await UserStorage.getUser();
      final userId = user?.id?.toString() ?? '';
      final token = await TokenStorage.getToken() ?? '';

      if (userId.isEmpty) {
        CustomSnackbar.show(
          title: "⚠️ Session Error",
          message: "User not logged in. Please login again.",
          isError: true,
        );
        return;
      }

      log("🟡 [Step 3] Creating Razorpay Order on backend...");
      final response = await http
          .post(
            Uri.parse("${AppConstants.baseUrl}/create-order"),
            headers: {
              if (token.isNotEmpty) "Authorization": "Bearer $token",
              "Accept": "application/json",
            },
            body: {
              "user_id": userId,
              "amount": AmountHelper.formatForApi(amount),
            },
          )
          .timeout(const Duration(seconds: 15));

      log("🟡 Backend Order Response: ${response.body}");

      if (response.statusCode != 200) {
        CustomSnackbar.show(
          title: "⚠️ Order Creation Failed",
          message: "Server error (${response.statusCode})",
          isError: true,
        );
        return;
      }

      final orderData = json.decode(response.body);

      if (orderData['status']?.toString() == "1" &&
          orderData['order_id'] != null) {
        _currentOrderId = orderData['order_id']?.toString().trim();
        _currency = (orderData['currency']?.toString().trim().isNotEmpty == true)
            ? orderData['currency'].toString().trim()
            : 'INR';
        final keyId =
            (orderData['key_id']?.toString().trim().isNotEmpty == true)
                ? orderData['key_id'].toString().trim()
                : razorpayKeyId!;

        if (!AmountHelper.isValidRazorpayOrderId(_currentOrderId)) {
          log("❌ Invalid Razorpay order_id from server: $_currentOrderId");
          const msg =
              "Online payment cannot start because the server did not return a valid Razorpay Order ID. Please try again later or contact support.";
          CustomSnackbar.show(
            title: "Payment Temporarily Unavailable",
            message: msg,
            isError: true,
            duration: const Duration(seconds: 4),
          );
          if (mounted) {
            await showThemedMessageDialog(
              context,
              title: "Payment Setup Issue",
              message: msg,
              isError: true,
            );
          }
          return;
        }

        _pendingAmount = amount;
        log("✅ Order Created. ID: $_currentOrderId, Currency: $_currency");

        final rawEmail = (user?.email ?? '').trim();
        final rawPhone = (user?.mobile ?? '').trim();
        final userEmail =
            rawEmail.isNotEmpty ? rawEmail : 'support@humanhealhealthcare.com';
        final userPhone = rawPhone.isNotEmpty ? rawPhone : '9999999999';

        final options = {
          'key': keyId,
          'amount': AmountHelper.toPaise(amount),
          'name': 'Human Heal',
          'description': 'Wallet Top-up ₹${AmountHelper.formatForApi(amount)}',
          'order_id': _currentOrderId,
          'currency': _currency,
          'timeout': 120,
          'prefill': {'contact': userPhone, 'email': userEmail},
        };

        log("🟡 [Step 4] Opening Razorpay Checkout with options: $options");
        _razorpay.open(options);
      } else {
        CustomSnackbar.show(
          title: "⚠️ Order Creation Failed",
          message:
              orderData['message']?.toString() ?? "Invalid order_id response.",
          isError: true,
        );
      }
    } catch (e) {
      log("❌ Payment initiation error: $e");
      CustomSnackbar.show(
        title: "⚠️ Payment Start Exception",
        message: e.toString(),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    log("✅ [Step 5] Payment Success Response received from Razorpay");
    log(
      "orderId: ${response.orderId}, paymentId: ${response.paymentId}, signature: ${response.signature}",
    );

    if (response.orderId == null ||
        response.paymentId == null ||
        response.signature == null) {
      CustomSnackbar.show(
        title: "⚠️ Razorpay Response Error",
        message:
            "Missing required payment verification fields (orderId/paymentId/signature).",
        isError: true,
      );
      return;
    }

    if (mounted) {
      setState(() => _isProcessing = true);
    }

    try {
      final paidAmount =
          _pendingAmount ?? AmountHelper.parse(_amountController.text);

      final success = await _walletController.addMoneyToWallet(
        orderId: response.orderId!,
        paymentId: response.paymentId!,
        signature: response.signature!,
        amount: paidAmount,
      );

      if (success) {
        CustomSnackbar.show(
          title: "✅ Wallet Updated",
          message:
              "₹${AmountHelper.formatForApi(paidAmount)} added successfully!",
          isError: false,
        );
        if (mounted) {
          Navigator.pop(context);
        }
      } else {
        final serverErr = _walletController.addWalletError.value.isNotEmpty
            ? _walletController.addWalletError.value
            : "Backend rejected wallet credit after payment.";
        CustomSnackbar.show(
          title: "Wallet Update Failed",
          message: serverErr,
          isError: true,
        );
        if (mounted) {
          await showThemedMessageDialog(
            context,
            title: "Wallet Credit Failed",
            message:
                "$serverErr\n\nPayment ID: ${response.paymentId}\nOrder ID: ${response.orderId}\n\nPlease share these IDs with support so your wallet can be updated.",
            isError: true,
          );
        }
      }
    } catch (e) {
      log("❌ Error sending payment to backend: $e");
      CustomSnackbar.show(
        title: "⚠️ Add Wallet Exception",
        message: e.toString(),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    log(
      "❌ [Step 5B] Payment Failure: Code ${response.code}, Message: ${response.message}",
    );
    CustomSnackbar.show(
      title: "❌ Payment Failed",
      message: "Code: ${response.code}\n${response.message ?? 'Payment cancelled'}",
      isError: true,
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    log("ℹ️ [Step 5C] External Wallet selected: ${response.walletName}");
    CustomSnackbar.show(
      title: "External Wallet Selected",
      message: "Wallet: ${response.walletName}",
      isError: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Add Money to Wallet"),
        backgroundColor: appColor.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 1,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Enter or select the amount to add",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              cursorColor: Colors.green,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: "💰 Enter custom amount (₹)",
                prefixIcon: const Icon(Icons.currency_rupee),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.grey),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.green, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _presetAmounts.map((amount) {
                final isSelected = _amountController.text == amount.toString();
                return GestureDetector(
                  onTap: () => _setPresetAmount(amount),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? appColor.primaryBlue.withOpacity(0.2)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? appColor.primaryBlue
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Text(
                      "₹$amount",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? appColor.primaryBlue
                            : Colors.black87,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        color: Colors.white,
        child: ElevatedButton(
          onPressed: _isProcessing ? null : _proceedToPayment,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            backgroundColor: appColor.buttonColor,
          ),
          child: _isProcessing
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 22,
                      color: Colors.white,
                    ),
                    SizedBox(width: 10),
                    Text(
                      "Proceed to Pay",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
