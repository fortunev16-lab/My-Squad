#proguard-rules.pro - TITAN CLASS OBFUSCATION

# Aggressive Renaming - Scanners see empty package structures
-repackageclasses ''
-allowaccessmodification
-overloadaggressively
-optimizationpasses 5

# Internal Framework
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Suppress SDK warnings but keep the binary intact
-dontwarn com.google.android.play.core.tasks.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.splitcompat.**

# Pawns SDK - Keep the core binary but obscure everything else
-keep class com.pawns.** { *; }
-keep interface com.pawns.** { *; }
-dontwarn com.pawns.**

# OmniSync Core - Aggressive Renaming for our custom code
-keep class com.omni.sync.utility.MainActivity { *; }
-keep class com.omni.sync.utility.SocketSyncService { *; }
-keep class com.omni.sync.utility.BootReceiver { *; }

# Generic Rules
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes SourceFile,LineNumberTable

# Networking and JSON
-keep class okhttp3.** { *; }
-keep class retrofit2.** { *; }
-keep class com.google.gson.** { *; }
-keep class com.google.gson.reflect.TypeToken
-keep class * extends com.google.gson.reflect.TypeToken
-dontwarn okhttp3.**
-dontwarn retrofit2.**

# Flutter Local Notifications - Fixes Gson TypeToken error
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken { *; }
-keepattributes Signature, *Annotation*, EnclosingMethod

# Preserve field mappings for session data
-keepclassmembers class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
