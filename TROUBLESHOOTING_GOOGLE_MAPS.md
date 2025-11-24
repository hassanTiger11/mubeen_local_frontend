# حل مشاكل Google Maps في Android

## المشكلة: Google Maps لا يعمل بعد إضافة API Key

### الخطوات المطلوبة لحل المشكلة:

## 1. تأكد من تفعيل Maps SDK for Android

1. اذهب إلى [Google Cloud Console](https://console.cloud.google.com/)
2. اختر المشروع الذي يحتوي على API Key
3. اذهب إلى **APIs & Services > Library**
4. ابحث عن **Maps SDK for Android**
5. تأكد من أنه **مفعّل (Enabled)**

## 2. تحقق من صحة API Key

- تأكد من أن API Key صحيح ولا يحتوي على مسافات إضافية
- تأكد من أن API Key غير مقيد أو مقيد بشكل صحيح

## 3. إعادة بناء التطبيق

بعد إضافة API Key، يجب إعادة بناء التطبيق:

```bash
cd /home/frappe/musaf_flutter_app
flutter clean
flutter pub get
flutter build apk
```

أو للتشغيل:
```bash
flutter run
```

## 4. تحقق من الأخطاء في Logcat

شغّل التطبيق وافتح Logcat في Android Studio أو استخدم:
```bash
flutter run
```

ابحث عن أخطاء مثل:
- `Google Maps API key not found`
- `Authentication failed`
- `API key not valid`

## 5. تحقق من Package Name

تأكد من أن Package Name في `build.gradle.kts` يطابق Package Name في Google Cloud Console:

**الملف:** `android/app/build.gradle.kts`
```kotlin
applicationId = "com.example.musaf_flutter_app"
```

إذا قمت بتقييد API Key حسب Package Name، تأكد من أن Package Name يطابق تماماً.

## 6. تحقق من SHA-1 Fingerprint (إذا كان API Key مقيد)

إذا قمت بتقييد API Key حسب SHA-1 fingerprint:

### للحصول على SHA-1:
```bash
cd android
./gradlew signingReport
```

أو:
```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

ثم أضف SHA-1 في Google Cloud Console > APIs & Services > Credentials > API Key > Application restrictions

## 7. تحقق من الأذونات

تأكد من أن الأذونات موجودة في `AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

## 8. تحقق من التكوين في AndroidManifest.xml

تأكد من أن API Key موجود في المكان الصحيح:

```xml
<application>
    ...
    <meta-data
        android:name="com.google.android.geo.API_KEY"
        android:value="YOUR_API_KEY_HERE" />
</application>
```

**ملاحظة:** يجب أن يكون داخل `<application>` وليس داخل `<activity>`

## 9. تحقق من إصدار Google Play Services

تأكد من أن Google Play Services مثبتة على الجهاز:
- افتح Google Play Store
- ابحث عن "Google Play Services"
- تأكد من أنها محدثة

## 10. اختبار API Key مباشرة

يمكنك اختبار API Key باستخدام curl:
```bash
curl "https://maps.googleapis.com/maps/api/geocode/json?address=Riyadh&key=YOUR_API_KEY"
```

إذا كان API Key صحيح، ستحصل على استجابة JSON.

## الأخطاء الشائعة:

### خطأ: "Google Maps API key not found"
- **الحل:** تأكد من أن API Key موجود في `AndroidManifest.xml` داخل `<application>`

### خطأ: "Authentication failed"
- **الحل:** 
  - تأكد من تفعيل Maps SDK for Android
  - تحقق من أن API Key صحيح
  - تأكد من أن Package Name يطابق في Google Cloud Console

### خطأ: "API key not valid"
- **الحل:**
  - تحقق من أن API Key صحيح
  - تأكد من عدم وجود مسافات إضافية
  - تحقق من أن API Key غير منتهي الصلاحية

### الخريطة تظهر لكن فارغة (Blank Map)
- **الحل:**
  - تأكد من تفعيل Maps SDK for Android
  - تحقق من أن API Key له الصلاحيات المطلوبة
  - تأكد من وجود اتصال بالإنترنت

## إذا استمرت المشكلة:

1. أنشئ API Key جديد في Google Cloud Console
2. تأكد من تفعيل Maps SDK for Android
3. لا تقيد API Key في البداية (للاختبار)
4. بعد التأكد من العمل، قم بتقييد API Key حسب Package Name و SHA-1

