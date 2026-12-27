# FlowState ProGuard / R8 keep rules

# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# FlowState native Android components (registered in AndroidManifest.xml / MethodChannel)
-keep class com.flowstate.flow_state_app.MainActivity { *; }
-keep class com.flowstate.flow_state_app.AppBlockerService { *; }
-keep class com.flowstate.flow_state_app.InterceptActivity { *; }
-keep class com.flowstate.flow_state_app.FlowStateWidgetProvider { *; }

# flutter_local_notifications
-keep class com.dexterous.** { *; }
-keepclassmembers class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.**

# Gson (used internally by flutter_local_notifications for notification payloads)
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class com.google.gson.** { *; }
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# flutter_background_service
-keep class id.flutter.flutter_background_service.** { *; }
-dontwarn id.flutter.flutter_background_service.**

# audioplayers
-keep class xyz.luan.audioplayers.** { *; }
-dontwarn xyz.luan.audioplayers.**

# Kotlin coroutines / metadata (if pulled in by plugins)
-dontwarn kotlin.**
-dontwarn kotlinx.coroutines.**
