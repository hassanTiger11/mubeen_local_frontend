# إعداد Google Maps API Key

## الملفات التي تحتاج إلى تحديث:

### 1. Android (AndroidManifest.xml)
**الملف:** `android/app/src/main/AndroidManifest.xml`

**السطر 39-41:**
```xml
<!-- Google Maps API Key -->
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_GOOGLE_MAPS_API_KEY" />
```

**استبدل `YOUR_GOOGLE_MAPS_API_KEY` بمفتاح API الخاص بك.**

---

### 2. iOS (AppDelegate.swift)
**الملف:** `ios/Runner/AppDelegate.swift`

**السطر 11:**
```swift
GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY")
```

**استبدل `YOUR_GOOGLE_MAPS_API_KEY` بمفتاح API الخاص بك.**

---

## كيفية الحصول على Google Maps API Key:

1. اذهب إلى [Google Cloud Console](https://console.cloud.google.com/)
2. أنشئ مشروع جديد أو اختر مشروع موجود
3. فعّل **Maps SDK for Android** و **Maps SDK for iOS**
4. اذهب إلى **APIs & Services > Credentials**
5. اضغط على **Create Credentials > API Key**
6. انسخ المفتاح واستخدمه في الملفات أعلاه

## ملاحظات مهمة:

- **لـ Android:** تأكد من تفعيل **Maps SDK for Android** في Google Cloud Console
- **لـ iOS:** تأكد من تفعيل **Maps SDK for iOS** في Google Cloud Console
- يمكنك تقييد المفتاح حسب Bundle ID (لـ iOS) و Package Name (لـ Android) للأمان
- بعد التحديث، قم بإعادة بناء التطبيق:
  ```bash
  flutter clean
  flutter pub get
  flutter build apk  # لـ Android
  flutter build ios  # لـ iOS
  ```

