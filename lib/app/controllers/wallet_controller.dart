import 'dart:developer';
import 'package:get/get.dart';
import 'package:human_heal/app/data/models/wallet_model.dart';
import 'package:human_heal/app/services/api_service.dart';
import 'package:human_heal/app/services/user_storage.dart';
import 'package:human_heal/app/utils/amount_helper.dart';

class WalletController extends GetxController {
  var isLoading = false.obs;
  var balance = 0.0.obs;
  var transactions = <TransactionModel>[].obs;
  var errorMessage = ''.obs;
  var addWalletError = ''.obs;

  @override
  void onInit() {
    super.onInit();
    log("🔹 WalletController onInit called");
    fetchWalletData();
  }

  Future<void> fetchWalletData() async {
    try {
      log("🔹 Fetching wallet data...");
      isLoading.value = true;
      errorMessage.value = '';

      final user = await UserStorage.getUser();
      log("🔹 User fetched: $user");

      if (user == null || user.id == null) {
        errorMessage.value = 'User not logged in';
        log("❌ User not logged in");
        return;
      }

      final userId = user.id.toString();
      log("🔹 userId: $userId");

      await Future.wait([
        fetchWalletBalance(userId),
        fetchTransactions(userId),
      ]);

      log("✅ Wallet data fetched successfully");
    } catch (e, st) {
      errorMessage.value = e.toString();
      log("❌ Error in fetchWalletData: $e");
      log("$st");
    } finally {
      isLoading.value = false;
      log("🔹 isLoading set to false");
    }
  }

  /// Resets in-memory wallet state (used on logout or account switch).
  void clearData() {
    balance.value = 0.0;
    transactions.clear();
    errorMessage.value = '';
    addWalletError.value = '';
    isLoading.value = false;
  }

  /// Fetches the latest wallet balance from the server and returns it.
  Future<double> refreshBalance() async {
    final user = await UserStorage.getUser();
    if (user == null || user.id == null) {
      return balance.value;
    }
    await fetchWalletBalance(user.id.toString());
    return balance.value;
  }

  Future<void> fetchWalletBalance(String userId) async {
    try {
      log("🔹 Fetching wallet balance for $userId...");
      final response = await ApiService.postRequest('get-user-wallet-balance', {
        'user_id': userId,
      });

      log("🔸 fetchWalletBalance response: $response");

      if (response['status']?.toString() == '1') {
        final walletBalance = WalletBalanceModel.fromJson(response['data']);
        balance.value = walletBalance.balance;
        log("✅ Wallet balance updated: ${balance.value}");
      } else {
        errorMessage.value = response['message'] ?? 'Failed to load balance';
        log("❌ Failed to load balance: ${response['message']}");
      }
    } catch (e, st) {
      errorMessage.value = 'Failed to load balance: $e';
      log("❌ Error in fetchWalletBalance: $e");
      log("$st");
    }
  }

  Future<void> fetchTransactions(String userId) async {
    try {
      log("🔹 Fetching transactions for $userId...");
      final response = await ApiService.postRequest('wallet-list', {
        'user_id': userId,
      });

      log("🔸 fetchTransactions response: $response");

      if (response['status']?.toString() == '1') {
        final rawData = response['data'];
        final data = rawData is List ? rawData : <dynamic>[];
        transactions.value = data
            .whereType<Map<String, dynamic>>()
            .map((e) => TransactionModel.fromJson(e))
            .toList();
        log("✅ Transactions updated. Count: ${transactions.length}");
      } else {
        errorMessage.value =
            response['message'] ?? 'Failed to load transactions';
        log("❌ Failed to load transactions: ${response['message']}");
      }
    } catch (e, st) {
      errorMessage.value = 'Failed to load transactions: $e';
      log("❌ Error in fetchTransactions: $e");
      log("$st");
    }
  }

  Future<bool> addMoneyToWallet({
    required String orderId,
    required String paymentId,
    required String signature,
    required double amount,
  }) async {
    try {
      addWalletError.value = '';
      log("🔹 Adding money to wallet: $amount");
      final user = await UserStorage.getUser();
      if (user == null || user.id == null) {
        addWalletError.value = 'User not logged in';
        log("❌ User not logged in");
        return false;
      }

      final body = {
        "user_id": user.id.toString(),
        "amount": AmountHelper.formatForApi(amount),
        "order_id": orderId,
        "payment_id": paymentId,
        "signature": signature,
      };

      log("🔹 addMoneyToWallet request body: $body");

      final response = await ApiService.postRequest('add-wallet', body);

      log("🔸 addMoneyToWallet response: $response");

      if (response['status']?.toString() == '1') {
        await fetchWalletData();
        log("✅ Money added successfully to wallet");
        return true;
      } else {
        addWalletError.value =
            response['message']?.toString() ?? 'Failed to add money';
        log("❌ Failed to add money: ${response['message']}");
        return false;
      }
    } catch (e, st) {
      addWalletError.value = 'Failed to add money: $e';
      log("❌ Error in addMoneyToWallet: $e");
      log("$st");
      return false;
    }
  }
}
