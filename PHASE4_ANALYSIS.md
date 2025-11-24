# تحليل Phase 4: صفحات بداية التسجيل والترجمة وتعبئة الحقول

## نظرة عامة على التدفق (Flow)

```
HomeScreen 
  └─> RegisterCaseListScreen (عند الضغط على Register Case)
      └─> RegisterCaseStartScreen (عند الضغط على case item)
          └─> RegisterCaseRecordingScreen (عند الضغط على زر الميكروفون)
              └─> RegisterCaseFieldsScreen (عند إيقاف التسجيل)
```

---

## 1. صفحة بداية التسجيل (RegisterCaseStartScreen)

### الموقع: `lib/screens/register_case_start_screen.dart`

### الوظيفة:
- صفحة البداية لعملية تسجيل حالة جديدة
- تعرض واجهة بسيطة مع زر تسجيل صوتي كبير

### المكونات الرئيسية:

#### 1.1 العنوان (Title)
```dart
'Record. Save Revisit anytime'
```
- نص ثابت (غير مترجم حالياً)
- حجم خط: 48
- التنسيق: "Record" أسود، "Save Revisit anytime" رمادي

#### 1.2 عرض الوصف (Description)
```dart
if (widget.description != null && widget.description!.isNotEmpty)
```
- يعرض `description` من case إذا كان متوفراً
- يأتي من `RegisterCaseListScreen` عند الضغط على case item
- بطاقة بيضاء شفافة مع ظل

#### 1.3 زر التسجيل (Recording Button)
```dart
GestureDetector(
  onTap: () {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const RegisterCaseRecordingScreen(),
      ),
    );
  },
  child: Container(
    // زر دائري أزرق مع أيقونة ميكروفون
  ),
)
```
- عند الضغط: ينتقل إلى `RegisterCaseRecordingScreen`
- تصميم: دائرة زرقاء (0xFF8EC9E4) بحجم 120x120

#### 1.4 نص التعليمات
```dart
'Tap the record button to let the AI listen and help you understand the patient\'s condition in real time'
```
- نص ثابت (غير مترجم حالياً)

---

## 2. صفحة التسجيل الصوتي (RegisterCaseRecordingScreen)

### الموقع: `lib/screens/register_case_recording_screen.dart`

### الوظيفة:
- تسجيل الصوت من الميكروفون
- إرسال الصوت إلى خادم WebSocket في الوقت الفعلي
- استقبال النصوص المترجمة وتحديثات النموذج
- عرض المحادثة (transcript) في الوقت الفعلي

### المكونات الرئيسية:

#### 2.1 إدارة التسجيل الصوتي
```dart
final _audioRecorder = AudioRecorder();
```
- يستخدم مكتبة `record` لتسجيل الصوت
- التنسيق: AAC LC، معدل البت: 128kbps، معدل العينة: 16kHz
- يتم حفظ الملفات مؤقتاً في `Directory.systemTemp`

#### 2.2 عميل WebSocket (RealtimeClient)
```dart
late final RealtimeClient _realtimeClient;
```
- الاتصال: `ws://ovr.wowdigital.sa/session`
- يستقبل:
  - **Transcript**: النصوص المترجمة من المحادثة
  - **Form State**: تحديثات الحقول تلقائياً
  - **Errors**: رسائل الأخطاء

#### 2.3 آلية التسجيل
```dart
// بدء التسجيل
_startRecording()
  └─> _startNewRecording() // بدء تسجيل جديد
  └─> Timer.periodic(6 seconds) // كل 6 ثواني
      └─> _flushCurrentRecording() // إرسال الصوت للخادم
          └─> _startNewRecording() // بدء تسجيل جديد
```

**التفاصيل:**
1. يبدأ تسجيل ملف صوتي جديد
2. كل 6 ثواني:
   - يتوقف التسجيل الحالي
   - يحول الملف إلى Base64
   - يرسله عبر WebSocket
   - يبدأ تسجيل ملف جديد
3. يستمر حتى يتم الضغط على Stop

#### 2.4 استقبال البيانات
```dart
_realtimeClient = RealtimeClient(
  onTranscript: (entry) {
    // إضافة نص جديد إلى قائمة المحادثة
    _transcripts.add(entry);
  },
  onFormUpdate: (partial) {
    // تحديث النموذج تلقائياً
    _formDraft.mergePartial(partial);
  },
  onError: (message) {
    // عرض رسالة خطأ
    _lastError = message;
  },
);
```

#### 2.5 عرض المحادثة (Transcript)
```dart
Widget _buildTranscriptList()
```
- يعرض قائمة بالرسائل
- كل رسالة تحتوي على:
  - **text**: النص الأصلي
  - **translated**: الترجمة (إن وجدت)
  - **speaker**: المتحدث ('paramedic', 'patient', 'assistant')
- التصميم:
  - رسائل المسعف/المساعد: محاذاة يمين، خلفية زرقاء فاتحة
  - رسائل المريض: محاذاة يسار، خلفية رمادية

#### 2.6 الأزرار:
- **Pause/Resume**: إيقاف/استئناف التسجيل
- **Stop**: إيقاف التسجيل والانتقال لصفحة الحقول
- **Cancel**: إلغاء والعودة للخلف

#### 2.7 الانتقال للصفحة التالية
```dart
_handleStop() {
  // إيقاف التسجيل
  await _flushCurrentRecording(finalFlush: true);
  await _realtimeClient.stop();
  
  // الانتقال لصفحة الحقول
  Navigator.of(context).pushReplacement(
    MaterialPageRoute(
      builder: (_) => RegisterCaseFieldsScreen(
        transcripts: _transcripts,  // قائمة المحادثة
        formDraft: _formDraft,       // النموذج المملوء تلقائياً
      ),
    ),
  );
}
```

---

## 3. صفحة تعبئة الحقول (RegisterCaseFieldsScreen)

### الموقع: `lib/screens/register_case_fields_screen.dart`

### الوظيفة:
- عرض الحقول المملوءة تلقائياً من AI
- السماح للمستخدم بمراجعة وتعديل الحقول
- حفظ الحالة النهائية في Frappe

### المكونات الرئيسية:

#### 3.1 البيانات المستلمة
```dart
class RegisterCaseFieldsScreen extends StatefulWidget {
  final List<TranscriptEntry> transcripts;  // المحادثة الكاملة
  final MainChatPayload formDraft;         // النموذج المملوء
}
```

#### 3.2 البنية الرئيسية
```
┌─────────────────────────────┐
│ Header (Back + Title)       │
├─────────────────────────────┤
│ Chief Complaint Card        │
├─────────────────────────────┤
│ Tabs: [Details] [Report] [Transcript] │
├─────────────────────────────┤
│ Content (حسب التاب المختار)  │
├─────────────────────────────┤
│ Bottom Nav Bar              │
└─────────────────────────────┘
```

#### 3.3 Chief Complaint Card
```dart
Widget _buildChiefComplaintCard(String complaint)
```
- بطاقة زرقاء متدرجة
- عرض: 370px، ارتفاع: 148px
- تعرض `chief_complaint` من النموذج

#### 3.4 التبويبات (Tabs)
1. **Case Details**: تفاصيل الحالة الأساسية
2. **Medical Report**: التقرير الطبي الكامل
3. **Audio Transcript**: المحادثة الكاملة

#### 3.5 محتوى Case Details Tab
```dart
_buildCaseDetailsContent(data)
```
- **Scene Details**: تفاصيل المشهد (قابلة للطي)
- **ID Image**: صورة الهوية (حالياً "No Records")
- **Save Button**: زر حفظ الحالة

#### 3.6 محتوى Medical Report Tab
```dart
_buildMedicalReportContent(data)
```
أقسام قابلة للطي:
- **Severity & Actions**: الخطورة والإجراءات
- **Patient Information**: معلومات المريض
- **History**: التاريخ الطبي
- **Vital Signs**: العلامات الحيوية
- **Exam Findings**: نتائج الفحص
- **Interventions**: التدخلات

#### 3.7 محتوى Audio Transcript Tab
```dart
_buildAudioTranscriptContent()
```
- يعرض جميع الرسائل من `widget.transcripts`
- كل رسالة تحتوي على:
  - النص الأصلي
  - الترجمة (إن وجدت)
  - المتحدث

#### 3.8 عرض الحقول
```dart
Widget _buildExpandableSection(String title, String key, Widget content)
```
- كل قسم قابل للطي/الفتح
- الحالة محفوظة في `_expandedSections`

#### 3.9 حفظ الحالة
```dart
_handleSaveCase() {
  final data = widget.formDraft.toJson();
  await client.saveMobileMainChat(data);
  // عرض رسالة نجاح
  // العودة للشاشة الرئيسية
}
```
- يحول `MainChatPayload` إلى JSON
- يرسل عبر `FrappeClient.saveMobileMainChat()`
- يعرض رسالة نجاح
- يعود للشاشة الرئيسية

---

## 4. النموذج (MainChatPayload)

### الموقع: `lib/models/main_chat_payload.dart`

### الوظيفة:
- نموذج بيانات يحتوي على جميع حقول الحالة الطبية

### الحقول الرئيسية:

#### 4.1 معلومات المريض
- `patientInformation`: معلومات عامة
- `name1`: الاسم
- `age`: العمر
- `gender`: الجنس
- `nationality`: الجنسية
- `nationalId`: رقم الهوية

#### 4.2 معلومات الحالة
- `date`: التاريخ
- `time`: الوقت
- `callerPhone`: رقم المتصل
- `location`: الموقع
- `caseCategory`: فئة الحالة
- `chiefComplaint`: الشكوى الرئيسية

#### 4.3 التاريخ الطبي
- `onset`: بداية الأعراض
- `duration`: المدة
- `allergies`: الحساسيات
- `medications`: الأدوية
- `pastHistory`: التاريخ الطبي السابق

#### 4.4 العلامات الحيوية
- `bloodPressure`: ضغط الدم
- `heartRate`: معدل النبض
- `respiratoryRate`: معدل التنفس
- `spo2`: نسبة الأكسجين
- `temperature`: درجة الحرارة
- `gcs`: Glasgow Coma Scale

#### 4.5 التدخلات
- `monitorVitalSigns`: مراقبة العلامات الحيوية
- `administerFluids`: إعطاء السوائل
- `severity`: الخطورة
- `recommendation`: التوصيات
- `report`: التقرير

### التحديث التلقائي
```dart
_formDraft.mergePartial(partial)
```
- يتم استدعاؤها عند استقبال `form_state` من WebSocket
- تدمج البيانات الجديدة مع البيانات الموجودة

---

## 5. عميل WebSocket (RealtimeClient)

### الموقع: `lib/services/realtime_client.dart`

### الوظيفة:
- إدارة الاتصال WebSocket مع الخادم
- إرسال الصوت واستقبال النتائج

### الرسائل المستلمة:

#### 5.1 Transcript Message
```json
{
  "type": "transcript",
  "payload": {
    "speaker": "paramedic|patient|assistant",
    "text": "النص الأصلي",
    "translated": "الترجمة",
    "source_language": "ar",
    "target_language": "en"
  }
}
```

#### 5.2 Form State Message
```json
{
  "type": "form_state",
  "payload": {
    "data": {
      "chief_complaint": "...",
      "age": "...",
      // ... باقي الحقول
    }
  }
}
```

#### 5.3 Error Message
```json
{
  "type": "error",
  "payload": {
    "message": "رسالة الخطأ"
  }
}
```

### إرسال الصوت
```dart
await _realtimeClient.flushRecording(base64Audio);
```
- يتم إرسال الصوت كـ Base64 string
- الخادم يعالج الصوت ويرسل النتائج

---

## 6. ملخص التدفق الكامل

```
1. المستخدم يضغط على "Register Case"
   └─> RegisterCaseListScreen

2. المستخدم يختار case من القائمة
   └─> RegisterCaseStartScreen (مع description)

3. المستخدم يضغط على زر الميكروفون
   └─> RegisterCaseRecordingScreen
       ├─> بدء التسجيل الصوتي
       ├─> الاتصال بـ WebSocket
       ├─> إرسال الصوت كل 6 ثواني
       ├─> استقبال Transcripts
       ├─> استقبال Form Updates
       └─> عرض المحادثة في الوقت الفعلي

4. المستخدم يضغط Stop
   └─> RegisterCaseFieldsScreen
       ├─> عرض Chief Complaint
       ├─> عرض الحقول في 3 تبويبات
       ├─> السماح بالتعديل
       └─> حفظ الحالة في Frappe
```

---

## 7. النقاط المهمة للتطوير

### 7.1 الترجمة
- معظم النصوص ثابتة وغير مترجمة
- يجب إضافة ترجمة لجميع النصوص

### 7.2 معالجة الأخطاء
- يجب تحسين معالجة أخطاء WebSocket
- إضافة إعادة محاولة تلقائية

### 7.3 الأداء
- تحسين عرض Transcripts الكبيرة
- تحسين استخدام الذاكرة

### 7.4 UX
- إضافة مؤشرات تحميل أفضل
- تحسين رسائل الخطأ

---

## 8. الملفات المرتبطة

### الشاشات:
- `register_case_start_screen.dart`
- `register_case_recording_screen.dart`
- `register_case_fields_screen.dart`

### الخدمات:
- `realtime_client.dart`
- `frappe_client.dart`

### النماذج:
- `main_chat_payload.dart`

### المكتبات المستخدمة:
- `record`: لتسجيل الصوت
- `web_socket_channel`: للاتصال WebSocket

