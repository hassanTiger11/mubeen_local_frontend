# إعداد Keystore للتطبيق

## الخطوات المطلوبة

### 1. إنشاء Keystore

قم بتشغيل الأمر التالي في مجلد `android`:

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

ستحتاج إلى إدخال:
- كلمة مرور للـ keystore
- كلمة مرور للمفتاح (يمكن أن تكون نفس كلمة مرور الـ keystore)
- معلومات الهوية (الاسم، المؤسسة، إلخ)

### 2. تحديث ملف key.properties

افتح ملف `android/key.properties` واملأ القيم التالية:

```properties
storePassword=كلمة_المرور_التي_أدخلتها
keyPassword=كلمة_المرور_التي_أدخلتها
keyAlias=upload
storeFile=upload-keystore.jks
```

### 3. التأكد من الأمان

- **لا ترفع** `upload-keystore.jks` أو `key.properties` على GitHub
- احفظ نسخة احتياطية آمنة من `upload-keystore.jks` وكلمة المرور
- إذا فقدت الـ keystore، لن تتمكن من تحديث التطبيق على Google Play

### 4. بناء التطبيق

بعد إعداد الـ keystore، يمكنك بناء التطبيق للإنتاج:

```bash
flutter build appbundle --release
```

أو لـ APK:

```bash
flutter build apk --release
```

## ملاحظات

- إذا لم يكن ملف `key.properties` موجوداً، سيستخدم التطبيق شهادة debug (للتطوير فقط)
- `minSdk` تم رفعه إلى 26 (Android 8.0) للأمان
- `targetSdk` تم رفعه إلى 34 (Android 14) - أحدث إصدار

