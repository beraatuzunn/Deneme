# ML Kit bazı sınıfları adıyla (yansımayla) yükler; R8 onları silmesin.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }

# Yalnız Latin alfabesi okunuyor; diğer ML Kit paketleri eklenmiyor.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Zamanlanan bildirimler Gson ile saklanır; R8 sınıfları ve tür bilgisini silmesin.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
