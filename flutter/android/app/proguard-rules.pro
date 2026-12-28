# ==============================================================================
# ProGuard / R8 Rules for Biblia Inteligente (Digital Sanctuary)
# ==============================================================================
# Standard broad keep rules restored while R8 minification is disabled.

# Flutter Wrapper & Embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# App Entry Points & HomeWidget Provider
-keep class com.elshaddai.biblia_inteligente.** { *; }
-keep class es.antonborri.home_widget.** { *; }

# Native Plugins
-keep class eu.simonbinder.sqlite3_flutter_libs.** { *; }
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class androidx.security.crypto.** { *; }
-keep class com.google.crypto.tink.** { *; }
-keep class de.ffuf.in_app_update.** { *; }
-keep class dev.britannio.in_app_review.** { *; }
-keep class com.google.android.play.core.** { *; }

# General Safeguards
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod,SourceFile,LineNumberTable

# Suppress optional dependency warnings
-dontwarn com.google.android.play.core.**
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
-dontwarn org.sqlite.**
-dontwarn okhttp3.**
-dontwarn okio.**
