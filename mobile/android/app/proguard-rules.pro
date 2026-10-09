# -----------------------------------------------------
# Flutter Core Rules
# -----------------------------------------------------
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Protect MethodChannels used by plugins
-keepclassmembers class * {
    @io.flutter.plugin.common.MethodChannel$MethodCallHandler <methods>;
}

# -----------------------------------------------------
# Firebase & Google Sign-In
# -----------------------------------------------------
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# -----------------------------------------------------
# just_audio (ExoPlayer & Media3)
# -----------------------------------------------------
-keep class com.ryanheise.just_audio.** { *; }
-keep class com.google.android.exoplayer2.** { *; }
-keep class androidx.media3.** { *; }
-dontwarn com.ryanheise.just_audio.**
-dontwarn com.google.android.exoplayer2.**
-dontwarn androidx.media3.**

# -----------------------------------------------------
# SQLite & Media Query Plugins
# -----------------------------------------------------
-keep class com.tekartik.sqflite.** { *; }
-keep class com.lucasjosino.on_audio_query.** { *; }

# -----------------------------------------------------
# Generic Plugin Utilities
# -----------------------------------------------------
-keep class androidx.lifecycle.** { *; }
-keep class androidx.annotation.** { *; }

# -----------------------------------------------------
# Play Core (deferred components, not used but referenced by Flutter)
# -----------------------------------------------------
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# -----------------------------------------------------
# jaudiotagger (Desktop Java APIs not available on Android)
# -----------------------------------------------------
-dontwarn java.awt.**
-dontwarn javax.imageio.**
