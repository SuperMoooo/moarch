/// Generates Android project support files (R8 / ProGuard rules).
class AndroidTemplates {
  AndroidTemplates._();

  /// Returns the `android/app/proguard-rules.pro` keep rules.
  ///
  /// Also rendered into `docs/SECURITY_BEFORE_DEPLOYMENT.md`, so the doc and
  /// the generated file are always the same rules.
  static String proguardRules() => r'''
# Inert until R8 is on for the release build (docs/SECURITY_BEFORE_DEPLOYMENT.md).

-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

-keep class * extends io.flutter.plugin.common.PluginRegistry { *; }

-keep class com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

-dontwarn okhttp3.**
-dontwarn okio.**
-keep class okhttp3.** { *; }
-keep interface okhttp3.** { *; }

-keepnames class kotlinx.coroutines.internal.MainDispatcherFactory { *; }
-keepnames class kotlinx.coroutines.CoroutineExceptionHandler { *; }
-dontwarn kotlinx.coroutines.**

# If you use json_serializable or freezed, keep your data package:
# -keep class com.yourcompany.yourapp.data.models.** { *; }

-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

-keepclasseswithmembernames class * {
    native <methods>;
}

-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
''';
}
