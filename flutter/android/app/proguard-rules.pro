# ==============================================================================
# ProGuard / R8 Rules for Biblia Inteligente (Digital Sanctuary)
# ==============================================================================
# Compatible with R8 Full Mode (AGP 8+/9+) while preserving enough DEX
# optimization & obfuscation for Google Play Console thresholds.

# --- 1. App Entry Points & HomeWidget Provider ---
-keep class com.elshaddai.biblia_inteligente.MainActivity {
    <init>();
}
-keep class com.elshaddai.biblia_inteligente.VerseWidgetProvider {
    *;
}

# --- 2. Flutter Embedding, JNI & Generated Plugin Registration ---
-keep class io.flutter.plugins.GeneratedPluginRegistrant {
    public static void registerWith(io.flutter.embedding.engine.FlutterEngine);
    <init>();
}
-keep class * implements io.flutter.embedding.engine.plugins.FlutterPlugin {
    <init>();
    *;
}
-keep class io.flutter.embedding.engine.FlutterJNI {
    *;
}
-keep class io.flutter.embedding.android.** {
    <init>(...);
    *;
}
-keep class io.flutter.plugin.common.** {
    *;
}

# --- 3. Native Plugins ---
# home_widget (invoked during app startup in main())
-keep class es.antonborri.home_widget.** {
    *;
}

# sqlite3_flutter_libs (Drift / SQLite native loader)
-keep class eu.simonbinder.sqlite3_flutter_libs.** {
    *;
}

# flutter_secure_storage (AndroidX EncryptedSharedPreferences + Tink + Protobuf)
-keep class com.it_nomads.fluttersecurestorage.** {
    *;
}
-keep class androidx.security.crypto.** {
    *;
}
-keep class com.google.crypto.tink.integration.android.** {
    *;
}
-keep class com.google.crypto.tink.aead.** {
    *;
}
-keep class com.google.crypto.tink.daead.** {
    *;
}
-keep class com.google.crypto.tink.mac.** {
    *;
}
-keep class com.google.crypto.tink.proto.** {
    *;
}
-keep class * extends com.google.crypto.tink.internal.KeyTypeManager {
    *;
}
-keep class * extends com.google.crypto.tink.KeyTemplate {
    *;
}
-keepclassmembers class * extends com.google.crypto.tink.shaded.protobuf.GeneratedMessageLite {
    <fields>;
}

# in_app_update & in_app_review (Google Play Core)
-keep class de.ffuf.in_app_update.** {
    *;
}
-keep class dev.britannio.in_app_review.** {
    *;
}
-keep class com.google.android.play.core.appupdate.** {
    *;
}
-keep class com.google.android.play.core.review.** {
    *;
}
-keep class com.google.android.play.core.install.** {
    *;
}
-keep class com.google.android.play.core.common.** {
    *;
}
-keep class com.google.android.play.core.listener.** {
    *;
}

# --- 4. General Android / JNI / Reflection Safeguards ---
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}
-keep @androidx.annotation.Keep class * {
    *;
}
-keepclasseswithmembers class * {
    @androidx.annotation.Keep <methods>;
}
-keepclasseswithmembers class * {
    @androidx.annotation.Keep <fields>;
}
-keepclasseswithmembers class * {
    @androidx.annotation.Keep <init>(...);
}
-keepclassmembers class * implements android.os.Parcelable {
    public static final ** CREATOR;
}
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# --- 5. Stacktrace & Attribute Preservation ---
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# --- 6. Harmless Optional Dependency Warnings ---
-dontwarn com.google.android.play.core.**
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
-dontwarn org.sqlite.**
-dontwarn okhttp3.**
-dontwarn okio.**
