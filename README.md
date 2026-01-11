# تطبيق مبين (Mubeen Flutter App)

تطبيق Flutter لإدارة حالات الطوارئ الطبية مع دعم الترجمة الفورية والتسجيل الصوتي.

> 📚 **للتوثيق الشامل:** راجع [فهرس التوثيق](docs/INDEX.md)

## 📋 جدول المحتويات

- [المتطلبات](#المتطلبات)
- [التثبيت](#التثبيت)
- [الإعدادات](#الإعدادات)
- [بنية المشروع](#بنية-المشروع)
- [تغيير إعدادات السيرفر](#تغيير-إعدادات-السيرفر)
- [الخدمات الرئيسية](#الخدمات-الرئيسية)
- [الشاشات](#الشاشات)
- [النماذج (Models)](#النماذج-models)
- [الترجمة واللغات](#الترجمة-واللغات)
- [API Integration](#api-integration)
- [التسجيل الصوتي والترجمة الفورية](#التسجيل-الصوتي-والترجمة-الفورية)
- [البناء والتشغيل](#البناء-والتشغيل)
- [استكشاف الأخطاء](#استكشاف-الأخطاء)

---

## 📦 المتطلبات

- Flutter SDK (الإصدار 3.0 أو أحدث)
- Dart SDK (الإصدار 3.0 أو أحدث)
- Android Studio / VS Code
- حساب Frappe Backend مع API endpoints
- OpenAI API Key (للتسجيل الصوتي والترجمة)

---

## 🚀 التثبيت

### 1. استنساخ المشروع

```bash
git clone <repository-url>
cd musaf_flutter_app
```

### 2. تثبيت الحزم

```bash
flutter pub get
```

### 3. توليد ملفات الترجمة

```bash
flutter gen-l10n
```

### 4. تشغيل التطبيق

```bash
flutter run
```

---

## ⚙️ الإعدادات

### تغيير إعدادات السيرفر

جميع إعدادات السيرفر موجودة في ملف واحد فقط:

**`lib/config/app_config.dart`**

```dart
class AppConfig {
  /// عنوان السيرفر الأساسي (Frappe Backend)
  /// لتغيير الدومين، قم بتعديل هذه القيمة فقط
  static const String frappeBaseUrl = 'https://mubeen.wowdigital.sa';
}
```

**لتغيير الدومين:**
1. افتح `lib/config/app_config.dart`
2. غيّر قيمة `frappeBaseUrl` إلى الدومين الجديد
3. احفظ الملف

**مثال:**
```dart
static const String frappeBaseUrl = 'https://your-new-domain.com';
```

> **ملاحظة مهمة:** جميع الملفات في المشروع تستخدم `AppConfig.frappeBaseUrl` تلقائياً، لذلك لا حاجة لتعديل أي ملف آخر.

---

## 📁 بنية المشروع

```
lib/
├── config/                    # إعدادات التطبيق
│   └── app_config.dart        # إعدادات السيرفر والدومين
│
├── l10n/                      # ملفات الترجمة
│   ├── app_ar.arb            # الترجمة العربية
│   ├── app_en.arb            # الترجمة الإنجليزية
│   └── app_localizations.dart # ملفات الترجمة المولدة
│
├── models/                    # نماذج البيانات
│   └── main_chat_payload.dart # نموذج بيانات Main Chat
│
├── screens/                   # شاشات التطبيق
│   ├── login_screen.dart
│   ├── register_screen.dart
│   ├── home_screen.dart
│   ├── report_case_screen.dart
│   ├── register_case_start_screen.dart
│   ├── register_case_recording_screen.dart
│   ├── register_case_fields_screen.dart
│   ├── history_screen.dart
│   ├── view_case_details_screen.dart
│   └── settings_screen.dart
│
├── services/                  # الخدمات
│   ├── frappe_client.dart    # عميل Frappe API
│   └── realtime_client.dart  # عميل OpenAI Realtime API
│
└── utils/                     # أدوات مساعدة
    └── error_translator.dart  # ترجمة الأخطاء
```

---

## 🔧 الخدمات الرئيسية

### 1. FrappeClient (`lib/services/frappe_client.dart`)

العميل الرئيسي للتفاعل مع Frappe Backend API.

**الوظائف الرئيسية:**
- `login()` - تسجيل الدخول
- `register()` - إنشاء حساب جديد
- `saveReportCase()` - حفظ حالة جديدة
- `getReportCases()` - جلب قائمة الحالات المبلغ عليها
- `getMainChatCases()` - جلب قائمة الحالات المسجلة
- `saveMobileMainChat()` - حفظ Main Chat
- `getMainChatByName()` - جلب Main Chat بالاسم
- `extractMedicalReportFromConversation()` - استخراج التقرير الطبي من المحادثة
- `getTranslationLanguages()` - جلب قائمة اللغات المتاحة
- `deleteMainChatByName()` - حذف Main Chat

**مثال الاستخدام:**
```dart
final client = FrappeClient(baseUrl: AppConfig.frappeBaseUrl);
await client.login(email: 'user@example.com', password: 'password');
```

### 2. RealtimeClient (`lib/services/realtime_client.dart`)

العميل للتفاعل مع OpenAI Realtime API للتسجيل الصوتي والترجمة الفورية.

**الميزات:**
- تسجيل الصوت في الوقت الفعلي
- تحويل الصوت إلى نص (Transcription)
- ترجمة فورية بين لغتين
- دعم اختيار لغة المسعف والمصاب
- كشف تلقائي للغة (اختياري)

**مثال الاستخدام:**
```dart
final client = RealtimeClient(
  apiKey: 'your-openai-api-key',
  paramedicLang: 'ar',  // لغة المسعف
  patientLang: 'en',    // لغة المصاب
  onTranscript: (entry) {
    // معالجة النص المترجم
  },
);
```

---

## 📱 الشاشات

### 1. LoginScreen (`lib/screens/login_screen.dart`)
- تسجيل الدخول للمستخدمين
- تذكر البريد الإلكتروني
- نسيان كلمة المرور

### 2. RegisterScreen (`lib/screens/register_screen.dart`)
- إنشاء حساب جديد
- التحقق من البيانات

### 3. HomeScreen (`lib/screens/home_screen.dart`)
- الشاشة الرئيسية بعد تسجيل الدخول
- عرض القوائم الرئيسية

### 4. ReportCaseScreen (`lib/screens/report_case_screen.dart`)
- الإبلاغ عن حالة طبية جديدة
- تحديد الموقع (إلزامي)
- تحديد الطابق (إلزامي)
- حفظ مؤقت للبيانات

### 5. RegisterCaseStartScreen (`lib/screens/register_case_start_screen.dart`)
- بدء قبول حالة مبلغ عنها
- اختيار لغة المسعف (عربي/إنجليزي)
- اختيار لغة المصاب (من قاعدة البيانات أو كشف تلقائي)
- إنشاء سجل Main Chat كمسودة

### 6. RegisterCaseRecordingScreen (`lib/screens/register_case_recording_screen.dart`)
- تسجيل الصوت في الوقت الفعلي
- عرض النص المترجم
- إيقاف/استئناف التسجيل

### 7. RegisterCaseFieldsScreen (`lib/screens/register_case_fields_screen.dart`)
- عرض الحقول المولدة من AI
- تعديل الحقول
- حفظ الحالة النهائية

### 8. HistoryScreen (`lib/screens/history_screen.dart`)
- عرض الحالات المبلغ عليها
- عرض الحالات المسجلة (مسودة/مكتملة)
- استكمال المسودات

### 9. ViewCaseDetailsScreen (`lib/screens/view_case_details_screen.dart`)
- عرض تفاصيل الحالة المكتملة
- عرض فقط (لا يمكن التعديل)

### 10. SettingsScreen (`lib/screens/settings_screen.dart`)
- إعدادات المستخدم
- تحديث الملف الشخصي

---

## 📊 النماذج (Models)

### MainChatPayload (`lib/models/main_chat_payload.dart`)

نموذج بيانات Main Chat الذي يحتوي على جميع معلومات التقرير الطبي.

**الحقول الرئيسية:**
- `reportCase` - رقم الحالة المبلغ عنها
- `name1` - اسم المريض
- `severity` - شدة الحالة
- `recommendation` - التوصيات
- `reasoning` - المنطق
- `gender` - الجنس
- `age` - العمر
- `bloodPressure` - ضغط الدم
- `heartRate` - معدل النبض
- `respiratoryRate` - معدل التنفس
- `spo2` - نسبة الأكسجين
- `temperature` - درجة الحرارة
- `gcs` - Glasgow Coma Scale
- `painScore` - درجة الألم
- وغيرها...

---

## 🌐 الترجمة واللغات

### ملفات الترجمة

- **`lib/l10n/app_ar.arb`** - الترجمة العربية
- **`lib/l10n/app_en.arb`** - الترجمة الإنجليزية

### إضافة ترجمة جديدة

1. افتح `lib/l10n/app_ar.arb` و `lib/l10n/app_en.arb`
2. أضف المفتاح الجديد:
   ```json
   {
     "newKey": "النص العربي",
     "@newKey": {
       "description": "وصف المفتاح"
     }
   }
   ```
3. شغّل `flutter gen-l10n`
4. استخدم في الكود:
   ```dart
   AppLocalizations.of(context)?.newKey ?? 'Fallback text'
   ```

### اللغات المدعومة للترجمة

يتم جلب اللغات من Frappe Backend من DocType `Translation Languages`:
- `arabic_name` - الاسم بالعربية
- `english_name` - الاسم بالإنجليزية
- `code` - كود اللغة (ISO 639-1)

---

## 🔌 API Integration

### Frappe Backend Endpoints

جميع الـ endpoints تستخدم الدومين من `AppConfig.frappeBaseUrl`:

#### Authentication
- `POST /api/method/login` - تسجيل الدخول
- `POST /api/method/musaf.api.main_chat_flutter.register` - إنشاء حساب

#### Report Cases
- `POST /api/method/musaf.api.main_chat_flutter.save_report_case` - حفظ حالة
- `GET /api/method/musaf.api.main_chat_flutter.get_report_cases` - جلب الحالات

#### Main Chat
- `POST /api/method/musaf.api.main_chat_flutter.save_mobile_main_chat` - حفظ Main Chat
- `GET /api/method/musaf.api.main_chat_flutter.get_main_chat_by_name` - جلب Main Chat
- `GET /api/method/musaf.api.main_chat_flutter.get_main_chat_cases` - جلب قائمة Main Chat
- `DELETE /api/method/musaf.api.main_chat_flutter.delete_main_chat` - حذف Main Chat

#### AI Services
- `POST /api/method/musaf.api.main_chat_flutter.extract_medical_report_from_conversation` - استخراج التقرير الطبي

#### Settings
- `GET /api/method/musaf.api.main_chat_flutter.get_settings_ai` - جلب إعدادات AI

#### Languages
- `GET /api/method/musaf.api.main_chat_flutter.get_translation_languages` - جلب اللغات

---

## 🎤 التسجيل الصوتي والترجمة الفورية

### OpenAI Realtime API

التطبيق يستخدم OpenAI Realtime API للتسجيل الصوتي والترجمة الفورية.

### الإعدادات

**في `lib/services/realtime_client.dart`:**

1. **Transcription Config:**
   ```dart
   "transcription": {
     "model": "gpt-4o-transcribe",
     "prompt": "...",  // prompt يحدد اللغات المسموحة
   }
   ```

2. **Translation:**
   - يتم استخدام prompt من Frappe Settings (`prompt_translation`)
   - أو prompt افتراضي إذا لم يكن موجوداً

### اختيار اللغات

**في `register_case_start_screen.dart`:**
- **لغة المسعف:** عربي أو إنجليزي فقط
- **لغة المصاب:** من قائمة اللغات في Frappe أو "كشف تلقائي"

### تدفق العمل

1. المستخدم يختار لغات المسعف والمصاب
2. يبدأ التسجيل الصوتي
3. OpenAI يحول الصوت إلى نص
4. OpenAI يترجم النص بين اللغتين
5. النص المترجم يظهر في الوقت الفعلي

### Prompt الترجمة

**الافتراضي:**
```
You are a real-time medical translator. The text is in {sourceLangName}. 
Translate it to {targetLangName}. Maintain medical terminology accuracy. 
Return ONLY the translation, no explanations, no source language mention, 
just the translated text.
```

**المتغيرات المتاحة:**
- `{sourceLangName}` - اسم اللغة المصدر
- `{targetLangName}` - اسم اللغة الهدف
- `{sourceLang}` - كود اللغة المصدر
- `{targetLang}` - كود اللغة الهدف

---

## 🏗️ البناء والتشغيل

### بناء APK

```bash
flutter build apk --release
```

### بناء App Bundle (لـ Google Play)

```bash
flutter build appbundle --release
```

### بناء iOS

```bash
flutter build ios --release
```

### تشغيل في وضع التطوير

```bash
flutter run
```

### تشغيل مع Hot Reload

```bash
flutter run --hot
```

---

## 🐛 استكشاف الأخطاء

### مشاكل شائعة

#### 1. خطأ في الاتصال بالسيرفر

**السبب:** الدومين غير صحيح أو السيرفر غير متاح

**الحل:**
- تحقق من `AppConfig.frappeBaseUrl` في `lib/config/app_config.dart`
- تأكد من أن السيرفر يعمل

#### 2. خطأ في الترجمة

**السبب:** OpenAI API Key غير صحيح أو غير موجود

**الحل:**
- تحقق من إعدادات Frappe Backend
- تأكد من وجود `openai_api_key` في Settings AI

#### 3. خطأ في تحميل اللغات

**السبب:** API endpoint غير متاح أو غير موجود

**الحل:**
- تحقق من وجود DocType `Translation Languages` في Frappe
- تحقق من وجود API endpoint `get_translation_languages`

#### 4. خطأ في التسجيل الصوتي

**السبب:** صلاحيات الميكروفون غير ممنوحة

**الحل:**
- تحقق من صلاحيات الميكروفون في إعدادات الجهاز
- أعد تشغيل التطبيق

### Logs والتشخيص

**في `lib/services/realtime_client.dart`:**
- جميع العمليات يتم تسجيلها باستخدام `debugPrint`
- ابحث عن:
  - `🔌` - اتصالات
  - `📤` - إرسال بيانات
  - `📥` - استقبال بيانات
  - `🔍` - اكتشاف اللغة
  - `💬` - ترجمة
  - `⚠️` - تحذيرات
  - `❌` - أخطاء

---

## 📝 ملاحظات مهمة

### 1. حفظ البيانات المؤقتة

- **Report Case:** يتم حفظ البيانات مؤقتاً في `SharedPreferences`
- **Main Chat:** يتم حفظ كمسودة في Frappe Backend

### 2. حالات Main Chat

- **Draft:** مسودة (قيد المعالجة)
- **Completed:** مكتملة (تم الحفظ النهائي)

### 3. حالات Report Case

- **تم رفع البلاغ:** حالة جديدة مبلغ عنها
- **تحت المعالجة:** قيد المعالجة من قبل المسعف
- **تمت المعالجة:** تمت معالجتها بنجاح

### 4. الأمان

- جميع API calls تستخدم HTTPS
- Tokens محفوظة في `SharedPreferences` (مشفرة على Android/iOS)
- لا يتم حفظ كلمات المرور

---

## 🔄 التحديثات المستقبلية

### ميزات مخطط لها:
- [ ] دعم المزيد من اللغات
- [ ] تحسين جودة التسجيل الصوتي
- [ ] إضافة Speaker Diarization
- [ ] دعم الميكروفونات المتعددة
- [ ] تحسين دقة الترجمة
- [ ] إضافة Offline Mode

---

## 📚 التوثيق الإضافي

للحصول على معلومات أكثر تفصيلاً:

- **[فهرس التوثيق](docs/INDEX.md)** - دليل شامل للتنقل بين ملفات التوثيق
- **[التوثيق التقني](docs/TECHNICAL_DOCUMENTATION_AR.md)** - تفاصيل تقنية مفصلة بالعربية
- **[مرجع API](docs/API_REFERENCE.md)** - مرجع شامل لجميع APIs المستخدمة
- **[دليل المستخدم (العربية)](docs/USER_MANUAL_AR.md)** - دليل شامل للمستخدم النهائي
- **[User Manual (English)](docs/USER_MANUAL_EN.md)** - Comprehensive user guide in English

---

## 📞 الدعم

للحصول على المساعدة:
1. راجع [فهرس التوثيق](docs/INDEX.md) للعثور على المعلومات المطلوبة
2. راجع هذا التوثيق
3. تحقق من Logs في Console
4. راجع كود المصدر في `lib/`

---

## 📄 الترخيص

[أضف معلومات الترخيص هنا]

---

## 👥 المساهمون

[أضف قائمة المساهمين هنا]

---

**آخر تحديث:** 2024
