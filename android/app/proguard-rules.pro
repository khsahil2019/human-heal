# Razorpay SDK keep rules
-keepattributes *Annotation*
-keep class com.razorpay.** { *; }
-dontwarn com.razorpay.**
-keepclasseswithmembers class * {
    public void onPayment*(...);
}

# Suppress missing proguard.annotation warnings
-dontwarn proguard.annotation.**
