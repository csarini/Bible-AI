# ==============================================================================
# ProGuard / R8 Rules for Biblia Inteligente (Digital Sanctuary)
# ==============================================================================
# Flutter embedding and plugins include their own consumer-rules.pro files, and
# AndroidManifest.xml components (MainActivity, VerseWidgetProvider) are kept by
# AAPT2. Avoid broad package-level `-keep` rules so R8 can optimize & obfuscate
# DEX bytecode above Google Play's threshold.

# Preserve VerseWidgetProvider class & constructor for HomeWidget dynamic lookup
-keep class com.elshaddai.biblia_inteligente.VerseWidgetProvider {
    <init>();
}

# Preserve annotations, generic signatures, and line numbers for Play Console crash reports
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Suppress harmless missing-class warnings from optional transitive dependencies
-dontwarn com.google.android.play.core.**
-dontwarn org.sqlite.**
-dontwarn okhttp3.**
-dontwarn okio.**
