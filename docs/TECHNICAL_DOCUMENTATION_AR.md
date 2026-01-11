# التوثيق التقني - تطبيق مبين

## 📚 الفهرس

1. [البنية المعمارية](#البنية-المعمارية)
2. [إدارة الحالة (State Management)](#إدارة-الحالة-state-management)
3. [التفاعل مع API](#التفاعل-مع-api)
4. [التسجيل الصوتي والترجمة](#التسجيل-الصوتي-والترجمة)
5. [إدارة البيانات المؤقتة](#إدارة-البيانات-المؤقتة)
6. [الترجمة واللغات](#الترجمة-واللغات)
7. [الأمان والصلاحيات](#الأمان-والصلاحيات)
8. [أفضل الممارسات](#أفضل-الممارسات)

---

## 🏗️ البنية المعمارية

### النمط المعماري

التطبيق يستخدم **MVC Pattern** مع بعض عناصر **Service Layer**:

```
┌─────────────────────────────────────────┐
│           UI Layer (Screens)            │
│  (StatefulWidget, StatelessWidget)      │
└─────────────────┬───────────────────────┘
                  │
┌─────────────────▼───────────────────────┐
│        Service Layer                   │
│  - FrappeClient                        │
│  - RealtimeClient                      │
└─────────────────┬───────────────────────┘
                  │
┌─────────────────▼───────────────────────┐
│        Data Layer                      │
│  - Models (MainChatPayload)            │
│  - SharedPreferences                   │
│  - API Responses                       │
└─────────────────────────────────────────┘
```

### المكونات الرئيسية

#### 1. Screens (UI Layer)
- **المسؤولية:** عرض البيانات وجمع المدخلات من المستخدم
- **الموقع:** `lib/screens/`
- **النمط:** StatefulWidget مع setState() لإدارة الحالة المحلية

#### 2. Services (Business Logic)
- **المسؤولية:** منطق العمل والتفاعل مع APIs
- **الموقع:** `lib/services/`
- **الملفات:**
  - `frappe_client.dart` - Frappe Backend API
  - `realtime_client.dart` - OpenAI Realtime API

#### 3. Models (Data Structures)
- **المسؤولية:** تعريف هياكل البيانات
- **الموقع:** `lib/models/`
- **الملفات:**
  - `main_chat_payload.dart` - نموذج Main Chat

#### 4. Config (Configuration)
- **المسؤولية:** إعدادات التطبيق المركزية
- **الموقع:** `lib/config/`
- **الملفات:**
  - `app_config.dart` - إعدادات السيرفر والدومين

---

## 🔄 إدارة الحالة (State Management)

### الحالة المحلية (Local State)

كل شاشة تدير حالتها المحلية باستخدام `StatefulWidget` و `setState()`:

```dart
class _MyScreenState extends State<MyScreen> {
  bool _isLoading = false;
  String? _error;
  
  void _loadData() {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    
    // Load data...
    
    setState(() {
      _isLoading = false;
    });
  }
}
```

### الحالة المستمرة (Persistent State)

#### 1. SharedPreferences
- **الاستخدام:** حفظ البيانات المؤقتة (drafts, tokens, user data)
- **المثال:**
  ```dart
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('key', 'value');
  final value = prefs.getString('key');
  ```

#### 2. Frappe Backend
- **الاستخدام:** حفظ البيانات الدائمة (Main Chat, Report Cases)
- **المثال:**
  ```dart
  await client.saveMobileMainChat(payload);
  ```

### تدفق البيانات

```
User Input → Screen State → Service → API → Backend
                ↓                              ↓
            setState()                    Response
                ↓                              ↓
            UI Update ←─────────────────── Data
```

---

## 🔌 التفاعل مع API

### FrappeClient

#### البنية الأساسية

```dart
class FrappeClient {
  final String _baseUrl;
  final http.Client _http;
  String? _authToken;
  
  // Methods...
}
```

#### Authentication Flow

1. **Login:**
   ```dart
   await client.login(email: '...', password: '...');
   // Token يتم حفظه تلقائياً في SharedPreferences
   ```

2. **استخدام Token:**
   ```dart
   final token = prefs.getString('musaf_auth_token');
   client.setAuthToken(token);
   ```

3. **Headers:**
   ```dart
   {
     'Authorization': 'token $token',
     'Content-Type': 'application/json',
   }
   ```

#### Error Handling

```dart
try {
  final response = await client.getReportCases();
} on FrappeAuthException catch (e) {
  // خطأ في المصادقة
} catch (e) {
  // خطأ عام
}
```

### API Endpoints Structure

جميع الـ endpoints تتبع النمط:
```
{baseUrl}/api/method/{module}.{method}
```

**مثال:**
```
https://mubeen.wowdigital.sa/api/method/musaf.api.main_chat_flutter.get_report_cases
```

---

## 🎤 التسجيل الصوتي والترجمة

### RealtimeClient Architecture

```
┌─────────────────────────────────────────┐
│         AudioRecorder                    │
│    (Microphone Input)                    │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│      Transcription Stream                │
│    (WebSocket to OpenAI)                │
│    - Converts Audio → Text              │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│      Translation Stream                 │
│    (WebSocket to OpenAI)                │
│    - Translates Text                    │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│         UI Update                       │
│    (Real-time Display)                  │
└─────────────────────────────────────────┘
```

### Transcription Flow

1. **بدء التسجيل:**
   ```dart
   await _realtimeClient.start();
   ```

2. **إعداد Session:**
   ```dart
   {
     "type": "session.update",
     "session": {
       "type": "transcription",
       "audio": {
         "input": {
           "transcription": {
             "model": "gpt-4o-transcribe",
             "prompt": "...",  // يحدد اللغات المسموحة
           }
         }
       }
     }
   }
   ```

3. **استقبال النص:**
   ```dart
   conversation.item.input_audio_transcription.completed
   ```

### Translation Flow

1. **إرسال النص للترجمة:**
   ```dart
   {
     "type": "conversation.item.create",
     "item": {
       "type": "message",
       "role": "user",
       "content": [{"type": "input_text", "text": "..."}]
     }
   }
   ```

2. **استقبال الترجمة:**
   ```dart
   response.output_text.delta
   response.output_text.done
   ```

### Language Detection

```dart
// 1. اكتشاف اللغة من النص
final detectedLang = await _detectLanguageWithAI(text);

// 2. تطابق مع اللغات المحددة
final matchedLang = _matchLanguage(detectedLang);

// 3. تحديد اتجاه الترجمة
if (matchedLang == _paramedicLang) {
  // ترجم للغة المصاب
} else {
  // ترجم للغة المسعف
}
```

### Script Conversion (Hindi/Urdu)

```dart
// إذا كانت لغة المصاب هي Hindi
if (_patientLang == 'hi' && matchedLang == 'ur') {
  // تحويل Urdu script إلى Hindi Devanagari
  _fullTranscript = await _convertToHindiScriptIfNeeded(text);
}
```

---

## 💾 إدارة البيانات المؤقتة

### SharedPreferences Keys

#### Authentication
- `musaf_auth_token` - Token المصادقة
- `musaf_user_data` - بيانات المستخدم (JSON)

#### Report Case Draft
- `report_case_draft_description` - الوصف
- `report_case_draft_floor` - الطابق
- `report_case_draft_reporter_name` - اسم المبلغ
- `report_case_draft_reporter_phone` - رقم المبلغ
- `report_case_draft_case_type` - نوع الحالة
- `report_case_draft_case_severity` - شدة الحالة
- `report_case_draft_location_address` - عنوان الموقع
- `report_case_draft_location_lat` - خط العرض
- `report_case_draft_location_lng` - خط الطول

#### Main Chat Draft
- `draft_main_chat_name_{reportCaseName}` - اسم Main Chat المسودة

### حفظ البيانات المؤقتة

```dart
// حفظ
final prefs = await SharedPreferences.getInstance();
await prefs.setString('key', 'value');

// جلب
final value = prefs.getString('key');

// حذف
await prefs.remove('key');
```

### مسح البيانات المؤقتة

```dart
// مسح جميع بيانات Report Case
await _clearDraftData();
```

---

## 🌐 الترجمة واللغات

### ملفات الترجمة

#### ARB Files
- `lib/l10n/app_ar.arb` - العربية
- `lib/l10n/app_en.arb` - الإنجليزية

#### Generated Files
- `lib/l10n/app_localizations.dart` - Base class
- `lib/l10n/app_localizations_ar.dart` - العربية
- `lib/l10n/app_localizations_en.dart` - الإنجليزية

### استخدام الترجمة

```dart
// في Widget
AppLocalizations.of(context)?.keyName ?? 'Fallback'

// خارج Widget
final loc = AppLocalizations.of(context);
loc?.keyName ?? 'Fallback'
```

### إضافة ترجمة جديدة

1. **في `app_ar.arb`:**
   ```json
   {
     "newKey": "النص العربي",
     "@newKey": {
       "description": "وصف المفتاح"
     }
   }
   ```

2. **في `app_en.arb`:**
   ```json
   {
     "newKey": "English Text"
   }
   ```

3. **تشغيل:**
   ```bash
   flutter gen-l10n
   ```

4. **الاستخدام:**
   ```dart
   AppLocalizations.of(context)?.newKey ?? 'Fallback'
   ```

### لغات الترجمة (Translation Languages)

يتم جلب اللغات من Frappe Backend:

```dart
final languages = await client.getTranslationLanguages();
// Returns: List<Map<String, dynamic>>
// {
//   'code': 'ar',
//   'arabic_name': 'العربية',
//   'english_name': 'Arabic'
// }
```

---

## 🔒 الأمان والصلاحيات

### Authentication

#### Token Storage
- **الموقع:** SharedPreferences
- **المفتاح:** `musaf_auth_token`
- **الحماية:** مشفرة تلقائياً على Android/iOS

#### Token Usage
```dart
// في كل API call
headers: {
  'Authorization': 'token $token',
}
```

### Permissions

#### Android (`android/app/src/main/AndroidManifest.xml`)
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
```

#### iOS (`ios/Runner/Info.plist`)
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>نحتاج موقعك لتحديد موقع الحالة</string>
<key>NSMicrophoneUsageDescription</key>
<string>نحتاج الميكروفون لتسجيل المحادثة</string>
```

### Request Permissions

```dart
// الموقع
final status = await Permission.location.request();

// الميكروفون
final status = await Permission.microphone.request();
```

---

## ✅ أفضل الممارسات

### 1. Error Handling

```dart
try {
  final result = await client.someMethod();
} on FrappeAuthException catch (e) {
  // معالجة خطأ المصادقة
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(e.message)),
  );
} catch (e) {
  // معالجة خطأ عام
  debugPrint('Error: $e');
}
```

### 2. Loading States

```dart
bool _isLoading = false;

Future<void> _loadData() async {
  setState(() => _isLoading = true);
  try {
    // Load data
  } finally {
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
}
```

### 3. Navigation

```dart
// مع await لتحديث البيانات بعد الرجوع
final result = await Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => NextScreen()),
);
if (result == true) {
  _refreshData();
}
```

### 4. Memory Management

```dart
@override
void dispose() {
  _controller.dispose();
  _focusNode.dispose();
  super.dispose();
}
```

### 5. Debugging

```dart
// استخدام debugPrint بدلاً من print
debugPrint('🔍 Debug message');

// Logs منظمة
debugPrint('📤 Sending request');
debugPrint('📥 Received response');
debugPrint('⚠️ Warning message');
debugPrint('❌ Error message');
```

### 6. Code Organization

```
lib/
├── config/          # Configuration
├── l10n/            # Localization
├── models/          # Data models
├── screens/         # UI screens
├── services/        # Business logic
└── utils/           # Utilities
```

---

## 🔍 Debugging Tips

### 1. Enable Debug Mode

```dart
// في main.dart
void main() {
  debugPrint('🚀 App started');
  runApp(MyApp());
}
```

### 2. Network Logging

```dart
// في FrappeClient
debugPrint('📤 Request: $method $uri');
debugPrint('📥 Response: ${response.statusCode}');
```

### 3. State Debugging

```dart
@override
void setState(VoidCallback fn) {
  debugPrint('🔄 State update: ${runtimeType}');
  super.setState(fn);
}
```

### 4. Performance Monitoring

```dart
final stopwatch = Stopwatch()..start();
// ... operation ...
stopwatch.stop();
debugPrint('⏱️ Operation took: ${stopwatch.elapsedMilliseconds}ms');
```

---

## 📚 مراجع إضافية

### Flutter Documentation
- [Flutter Docs](https://flutter.dev/docs)
- [Dart Language](https://dart.dev/guides)

### Packages Used
- `http` - HTTP requests
- `shared_preferences` - Local storage
- `web_socket_channel` - WebSocket connections
- `record` - Audio recording
- `geolocator` - Location services
- `google_maps_flutter` - Maps
- `permission_handler` - Permissions

### APIs
- [OpenAI Realtime API](https://platform.openai.com/docs/guides/realtime)
- [Frappe Framework](https://frappeframework.com/docs)

---

**آخر تحديث:** 2024

