# Flutter wrapper and platform channels
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep MOMENT native classes and MethodChannel handlers
-keep class com.moment.moment.** { *; }

# Keep AndroidX Biometric and ExifInterface
-keep class androidx.biometric.** { *; }
-keep class androidx.exifinterface.** { *; }

# Flutter PlayStoreDeferredComponentManager optional references
-dontwarn com.google.android.play.core.**
