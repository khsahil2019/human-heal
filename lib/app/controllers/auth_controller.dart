import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:human_heal/app/controllers/main_controller.dart';
import 'package:human_heal/app/data/models/user_model.dart';
import 'package:human_heal/app/routes/app_routes.dart';
import 'package:human_heal/app/services/api_service.dart';
import 'package:human_heal/app/services/session_helper.dart';
import 'package:human_heal/app/services/token_storage.dart';
import 'package:human_heal/app/services/user_storage.dart';
import 'package:human_heal/app/utils/snackbar_helper.dart';

class AuthController extends GetxController {
  // Observables
  var isLoading = false.obs;
  var isPasswordHidden = true.obs;
  var isConfirmPasswordHidden = true.obs;
  var loginError = ''.obs;

  // Change password loading observable
  var isChangePasswordLoading = false.obs;

  // Login controllers
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  // Signup controllers
  final nameController = TextEditingController();
  final signupEmailController = TextEditingController();
  final mobileController = TextEditingController();
  final signupPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final referralCodeController = TextEditingController();

  // Change password controllers
  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordChangeController = TextEditingController();

  // OTP verification
  var userId = ''.obs;
  var isVerified = ''.obs;

  /// Toggle password visibility (login & signup)
  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordHidden.value = !isConfirmPasswordHidden.value;
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    final token = await TokenStorage.getToken();
    final user = await UserStorage.getUser();

    return token != null && token.isNotEmpty && user != null;
  }

  /// Login method
  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    loginError.value = '';

    if (email.isEmpty || password.isEmpty) {
      const msg = "Please enter both email and password.";
      loginError.value = msg;
      safeSnackbar("Missing Details", msg, isError: true);
      return;
    }

    isLoading.value = true;

    try {
      final response = await ApiService.postRequest("login", {
        "email": email,
        "password": password,
      });

      final isSuccess = response["status"]?.toString() == "1";
      if (isSuccess) {
        final userData = response["data"] is Map<String, dynamic>
            ? response["data"] as Map<String, dynamic>
            : <String, dynamic>{};
        final token = userData["token"] ?? response["token"];
        final String verifiedStatus =
            (response["is_verified"] ?? userData["is_verified"] ?? "1")
                .toString()
                .trim();

        userId.value = userData["id"]?.toString() ??
            response["user_id"]?.toString() ??
            response["id"]?.toString() ??
            "";

        if (verifiedStatus == "1") {
          if (token != null && token.toString().isNotEmpty) {
            await TokenStorage.saveToken(token.toString());
          }
          final user = UserModel.fromJson(
            userData.isNotEmpty ? userData : response,
          );
          await UserStorage.saveUser(user);

          loginError.value = '';
          safeSnackbar(
            "Welcome Back",
            response["message"]?.toString() ?? "Login successful",
            isError: false,
          );

          Future.delayed(const Duration(milliseconds: 500), () {
            Get.offAllNamed(AppRoutes.MAIN);
          });
        } else {
          safeSnackbar(
            "Verification Required",
            "Please verify the OTP sent to your mobile number.",
            isError: false,
          );
          // Navigate to OTP verification
          Future.delayed(const Duration(milliseconds: 300), () {
            Get.toNamed(
              AppRoutes.OTP_VERIFICATION_SIGNUP,
              arguments: {
                'email': email,
                'mobile': userData["mobile"]?.toString() ?? "",
                'userId': userId.value,
                'isLogin': true,
              },
            );
          });
        }
      } else {
        final msg = formatFriendlyMessage(
          response["message"]?.toString() ??
              "Incorrect email or password. Please try again.",
        );
        loginError.value = msg;
        safeSnackbar("Login Failed", msg, isError: true);
      }
    } catch (e) {
      const msg = "Unable to connect. Please check your internet and try again.";
      loginError.value = msg;
      safeSnackbar("Connection Error", msg, isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  /// Register method
  Future<void> register() async {
    final name = nameController.text.trim();
    final email = signupEmailController.text.trim();
    final mobile = mobileController.text.trim();
    final password = signupPasswordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();
    final referralCode = referralCodeController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        mobile.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      safeSnackbar("Missing Details", "Please fill all required fields", isError: true);
      return;
    }

    if (password != confirmPassword) {
      safeSnackbar("Password Mismatch", "Passwords do not match", isError: true);
      return;
    }

    isLoading.value = true;

    try {
      final response = await ApiService.postRequest("register", {
        "name": name,
        "email": email,
        "mobile": mobile,
        "referal_code": referralCode.isNotEmpty ? referralCode : "0",
        "password": password,
        "device_type": Platform.isIOS ? "iOS" : "Android",
      });

      final isSuccess = response["status"]?.toString() == "1";
      if (isSuccess) {
        userId.value = response["user_id"]?.toString() ??
            response["data"]?["id"]?.toString() ??
            response["id"]?.toString() ??
            "";

        safeSnackbar(
          "Success",
          response["message"]?.toString() ?? "Registration successful",
          isError: false,
        );

        Future.delayed(const Duration(milliseconds: 500), () {
          Get.toNamed(
            AppRoutes.OTP_VERIFICATION_SIGNUP,
            arguments: {
              'email': email,
              'mobile': mobile,
              'userId': userId.value,
              'isLogin': false,
            },
          );
        });
      } else {
        safeSnackbar(
          "Registration Failed",
          response["message"]?.toString() ?? "Registration failed",
          isError: true,
        );
      }
    } catch (e) {
      safeSnackbar("Error", "Unable to complete registration. Please try again.", isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  /// Verify OTP for signup/login
  Future<void> verifyOtp(String otp, bool isLogin) async {
    try {
      isLoading.value = true;

      final response = await ApiService.postRequest('verify-otp', {
        'user_id': userId.value,
        'otp': otp,
      });

      final isSuccess = response['status']?.toString() == "1";
      if (isSuccess) {
        final userData = response['data'] is Map<String, dynamic>
            ? response['data'] as Map<String, dynamic>
            : <String, dynamic>{};
        final token = userData['token'] ?? response['token'];

        if (token != null && token.toString().isNotEmpty) {
          await TokenStorage.saveToken(token.toString());
        }
        final user = UserModel.fromJson(
          userData.isNotEmpty ? userData : response,
        );
        await UserStorage.saveUser(user);

        safeSnackbar(
          "Success",
          response['message']?.toString() ?? "Account verified successfully",
          isError: false,
        );

        Future.delayed(const Duration(milliseconds: 500), () {
          Get.offAllNamed(AppRoutes.MAIN);
        });
      } else {
        safeSnackbar(
          "Verification Failed",
          response['message']?.toString() ?? 'Invalid OTP',
          isError: true,
        );
      }
    } catch (e) {
      safeSnackbar("Error", "Failed to verify OTP. Please try again.", isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  /// Resend OTP
  Future<void> resendOtp() async {
    try {
      isLoading.value = true;

      final response = await ApiService.postRequest('resend-otp', {
        'user_id': userId.value,
      });

      if (response['status']?.toString() == "1") {
        safeSnackbar(
          "Success",
          response['message']?.toString() ?? 'OTP resent successfully',
          isError: false,
        );
      } else {
        safeSnackbar(
          "Error",
          response['message']?.toString() ?? 'Failed to resend OTP',
          isError: true,
        );
      }
    } catch (e) {
      safeSnackbar("Error", "Failed to resend OTP. Please try again.", isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  /// Change Password method
  Future<void> changePassword() async {
    if (currentPasswordController.text.isEmpty ||
        newPasswordController.text.isEmpty ||
        confirmPasswordChangeController.text.isEmpty) {
      safeSnackbar("Missing Details", "Please fill all password fields", isError: true);
      return;
    }

    if (newPasswordController.text != confirmPasswordChangeController.text) {
      safeSnackbar("Password Mismatch", "New password and confirm password do not match", isError: true);
      return;
    }

    if (currentPasswordController.text == newPasswordController.text) {
      safeSnackbar("Invalid Password", "The new password must be different from the current password", isError: true);
      return;
    }

    final user = await UserStorage.getUser();
    if (user == null) {
      safeSnackbar("Session Error", "User not logged in", isError: true);
      return;
    }

    isChangePasswordLoading.value = true;

    try {
      final response = await ApiService.postRequest("change-password", {
        "user_id": user.id.toString(),
        "old": currentPasswordController.text.trim(),
        "new": newPasswordController.text.trim(),
        "confirm": confirmPasswordChangeController.text.trim(),
      });

      if (response["status"]?.toString() == "1") {
        safeSnackbar(
          "Success",
          response["message"]?.toString() ?? 'Password updated successfully',
          isError: false,
        );

        currentPasswordController.clear();
        newPasswordController.clear();
        confirmPasswordChangeController.clear();

        Future.delayed(const Duration(milliseconds: 500), () {
          Get.offAllNamed(AppRoutes.MAIN);
          final mainController = Get.find<MainController>();
          mainController.changeTab(4); // Profile tab
        });
      } else {
        safeSnackbar(
          "Password Update Failed",
          response["message"]?.toString() ?? 'Failed to update password',
          isError: true,
        );
      }
    } catch (e) {
      safeSnackbar("Error", "Unable to update password. Please try again.", isError: true);
    } finally {
      isChangePasswordLoading.value = false;
    }
  }

  void handleUnauthorized() async {
    await clearSessionData();

    safeSnackbar(
      "Session Expired",
      "Your account was removed or your session expired. Please log in again.",
      backgroundColor: Colors.red.shade400,
      colorText: Colors.white,
    );

    Future.delayed(const Duration(milliseconds: 500), () {
      Get.offAllNamed(AppRoutes.LOGIN);
    });
  }

  /// Logout method
  Future<void> logout() async {
    try {
      final currentUser = await UserStorage.getUser();
      if (currentUser != null && currentUser.id != null) {
        await ApiService.postRequest("logout", {
          "user_id": currentUser.id.toString(),
        });
      }
    } catch (_) {}

    await clearSessionData();
    clearSignupFields();
    clearLoginFields();

    safeSnackbar("Logged Out", "You have been logged out");

    Future.delayed(const Duration(milliseconds: 500), () {
      Get.offAllNamed(AppRoutes.LOGIN);
    });
  }

  /// Clear signup fields
  void clearSignupFields() {
    nameController.clear();
    signupEmailController.clear();
    mobileController.clear();
    signupPasswordController.clear();
    confirmPasswordController.clear();
    referralCodeController.clear();
  }

  void clearLoginFields() {
    emailController.clear();
    passwordController.clear();
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    signupEmailController.dispose();
    mobileController.dispose();
    signupPasswordController.dispose();
    confirmPasswordController.dispose();
    referralCodeController.dispose();
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordChangeController.dispose();
    super.onClose();
  }
}
