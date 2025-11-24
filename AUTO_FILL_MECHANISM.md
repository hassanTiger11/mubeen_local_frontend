# آلية ملء الحقول تلقائياً - كيف يعرف النظام مكان الحقل المناسب؟

## نظرة عامة

النظام يعتمد على **اتفاقية تسمية موحدة** بين الخادم (AI) والتطبيق. الخادم يرسل البيانات مع **مفاتيح محددة**، والتطبيق يربط هذه المفاتيح بالحقول المناسبة في النموذج.

---

## 1. التدفق الكامل

```
[المستخدم يتحدث] 
  ↓
[التسجيل الصوتي] → Base64
  ↓
[إرسال للخادم عبر WebSocket]
  ↓
[AI على الخادم]
  ├─> تحويل الصوت إلى نص (Speech-to-Text)
  ├─> تحليل النص (NLP)
  └─> استخراج المعلومات
      ↓
[إرسال form_state عبر WebSocket]
  {
    "type": "form_state",
    "payload": {
      "data": {
        "age": "45",
        "name1": "أحمد محمد",
        "chief_complaint": "ألم في الصدر",
        ...
      }
    }
  }
  ↓
[RealtimeClient يستقبل الرسالة]
  ↓
[onFormUpdate callback]
  ↓
[mergePartial() يربط المفاتيح بالحقول]
  ↓
[تحديث واجهة المستخدم تلقائياً]
```

---

## 2. اتفاقية التسمية (Naming Convention)

### 2.1 المفاتيح من الخادم

الخادم يرسل البيانات مع مفاتيح محددة باللغة الإنجليزية باستخدام **snake_case**:

```json
{
  "age": "45",
  "name1": "أحمد محمد",
  "chief_complaint": "ألم في الصدر",
  "blood_pressure": "120/80",
  "heart_rate": "75",
  "patient_information": "...",
  "n_id": "1234567890",
  "caller_phone": "0501234567",
  ...
}
```

### 2.2 الحقول في MainChatPayload

النموذج يحتوي على حقول بنفس الأسماء (لكن في camelCase):

```dart
class MainChatPayload {
  String? age;              // ← يربط بـ "age"
  String? name1;            // ← يربط بـ "name1"
  String? chiefComplaint;   // ← يربط بـ "chief_complaint"
  String? bloodPressure;    // ← يربط بـ "blood_pressure"
  String? heartRate;        // ← يربط بـ "heart_rate"
  String? patientInformation; // ← يربط بـ "patient_information"
  String? nationalId;      // ← يربط بـ "n_id"
  String? callerPhone;      // ← يربط بـ "caller_phone"
  ...
}
```

---

## 3. آلية الربط (Mapping Mechanism)

### 3.1 دالة mergePartial()

هذه الدالة هي **القلب** في عملية الربط:

```dart
void mergePartial(Map<String, dynamic> json) {
  String? getString(String key) {
    final value = json[key];
    if (value is String) return value;
    return value?.toString();
  }

  // الربط: المفتاح من الخادم → الحقل في النموذج
  patientInformation ??= getString('patient_information');
  name1 ??= getString('name1');
  age ??= getString('age');
  gender ??= getString('gender');
  nationality ??= getString('nationality');
  nationalId ??= getString('n_id');  // ملاحظة: n_id وليس nationalId
  date ??= getString('date');
  time ??= getString('time');
  callerPhone ??= getString('caller_phone');
  location ??= getString('location');
  caseCategory ??= getString('case_category');
  chiefComplaint ??= getString('chief_complaint');
  onset ??= getString('onset');
  duration ??= getString('duration');
  allergies ??= getString('allergies');
  medications ??= getString('medications');
  pastHistory ??= getString('past_history');
  bloodPressure ??= getString('blood_pressure');
  heartRate ??= getString('heart_rate');
  respiratoryRate ??= getString('respiratory_rate');
  spo2 ??= getString('spo2');
  temperature ??= getString('temperature');
  gcs ??= getString('gcs');
  monitorVitalSigns ??= getString('monitor_vital_signs');
  administerFluids ??= getString('administer_fluids');
  severity ??= getString('severity');
  recommendation ??= getString('recommendation');
  report ??= getString('report');
}
```

### 3.2 استخدام ??= (Null-aware assignment)

```dart
age ??= getString('age');
```

هذا يعني:
- **إذا كان `age` فارغ (null)** → املأه بالقيمة من الخادم
- **إذا كان `age` يحتوي على قيمة** → لا تغيره (يحافظ على القيمة الموجودة)

**مثال:**
```dart
// الحالة الأولى: الحقل فارغ
age = null;
age ??= getString('age');  // age = "45" ✅

// الحالة الثانية: الحقل مملوء
age = "50";
age ??= getString('age');  // age = "50" (لا يتغير) ✅
```

---

## 4. استقبال البيانات من الخادم

### 4.1 في RealtimeClient

```dart
_channel!.stream.listen(
  (dynamic data) {
    final parsed = jsonDecode(data as String) as Map<String, dynamic>;
    final type = parsed['type'] as String?;
    final payload = parsed['payload'] as Map<String, dynamic>?;

    if (type == 'form_state' && payload != null) {
      Map<String, dynamic>? dataMap;
      
      // الحالة 1: البيانات في payload.data
      if (payload['data'] is Map<String, dynamic>) {
        dataMap = payload['data'] as Map<String, dynamic>;
      } 
      // الحالة 2: البيانات مباشرة في payload
      else {
        dataMap = <String, dynamic>{};
        payload.forEach((key, value) {
          // تجاهل المفاتيح الخاصة بالـ transcript
          if (!['type', 'text', 'speaker', 'source_language', 
                'target_language', 'translated'].contains(key)) {
            dataMap![key] = value;
          }
        });
      }
      
      // استدعاء callback مع البيانات
      if (dataMap != null) {
        onFormUpdate(dataMap);
      }
    }
  },
);
```

### 4.2 في RegisterCaseRecordingScreen

```dart
_realtimeClient = RealtimeClient(
  onFormUpdate: (partial) {
    setState(() {
      // هنا يتم الربط!
      _formDraft.mergePartial(partial);
    });
  },
);
```

---

## 5. مثال عملي كامل

### 5.1 المستخدم يتحدث:
```
"المريض اسمه أحمد محمد، عمره 45 سنة، 
يعاني من ألم في الصدر منذ ساعتين. 
ضغط الدم 120 على 80، 
معدل النبض 75."
```

### 5.2 AI على الخادم يحلل ويستخرج:
```json
{
  "type": "form_state",
  "payload": {
    "data": {
      "name1": "أحمد محمد",
      "age": "45",
      "chief_complaint": "ألم في الصدر",
      "duration": "ساعتين",
      "blood_pressure": "120/80",
      "heart_rate": "75"
    }
  }
}
```

### 5.3 RealtimeClient يستقبل:
```dart
// dataMap = {
//   "name1": "أحمد محمد",
//   "age": "45",
//   "chief_complaint": "ألم في الصدر",
//   "duration": "ساعتين",
//   "blood_pressure": "120/80",
//   "heart_rate": "75"
// }

onFormUpdate(dataMap);  // استدعاء callback
```

### 5.4 mergePartial() يربط:
```dart
_formDraft.mergePartial(dataMap);

// النتيجة:
_formDraft.name1 = "أحمد محمد";           // ✅
_formDraft.age = "45";                    // ✅
_formDraft.chiefComplaint = "ألم في الصدر"; // ✅
_formDraft.duration = "ساعتين";           // ✅
_formDraft.bloodPressure = "120/80";       // ✅
_formDraft.heartRate = "75";              // ✅
```

### 5.5 واجهة المستخدم تتحدث تلقائياً:
```dart
setState(() {
  _formDraft.mergePartial(partial);
});
// ← هذا يسبب rebuild للـ UI
// ← الحقول تظهر مملوءة تلقائياً!
```

---

## 6. جدول الربط الكامل

| المفتاح من الخادم | الحقل في النموذج | الوصف |
|------------------|-----------------|-------|
| `patient_information` | `patientInformation` | معلومات المريض |
| `name1` | `name1` | الاسم |
| `age` | `age` | العمر |
| `gender` | `gender` | الجنس |
| `nationality` | `nationality` | الجنسية |
| `n_id` | `nationalId` | رقم الهوية |
| `date` | `date` | التاريخ |
| `time` | `time` | الوقت |
| `caller_phone` | `callerPhone` | رقم المتصل |
| `location` | `location` | الموقع |
| `case_category` | `caseCategory` | فئة الحالة |
| `chief_complaint` | `chiefComplaint` | الشكوى الرئيسية |
| `onset` | `onset` | بداية الأعراض |
| `duration` | `duration` | المدة |
| `allergies` | `allergies` | الحساسيات |
| `medications` | `medications` | الأدوية |
| `past_history` | `pastHistory` | التاريخ الطبي |
| `blood_pressure` | `bloodPressure` | ضغط الدم |
| `heart_rate` | `heartRate` | معدل النبض |
| `respiratory_rate` | `respiratoryRate` | معدل التنفس |
| `spo2` | `spo2` | نسبة الأكسجين |
| `temperature` | `temperature` | درجة الحرارة |
| `gcs` | `gcs` | Glasgow Coma Scale |
| `monitor_vital_signs` | `monitorVitalSigns` | مراقبة العلامات |
| `administer_fluids` | `administerFluids` | إعطاء السوائل |
| `severity` | `severity` | الخطورة |
| `recommendation` | `recommendation` | التوصيات |
| `report` | `report` | التقرير |

---

## 7. نقاط مهمة

### 7.1 التحديث التدريجي
- الخادم يرسل البيانات **تدريجياً** أثناء المحادثة
- كل مرة يستقبل فيها AI معلومات جديدة، يرسل تحديث
- `mergePartial()` يضيف فقط الحقول الجديدة (لا يحذف القديمة)

### 7.2 عدم استبدال القيم الموجودة
```dart
age ??= getString('age');  // لا يستبدل إذا كان مملوء
```
- إذا كان الحقل مملوء بالفعل، لا يتم تغييره
- هذا يحمي البيانات التي أدخلها المستخدم يدوياً

### 7.3 المرونة في استقبال البيانات
```dart
// يمكن أن تأتي البيانات في شكلين:
// 1. payload.data
{
  "payload": {
    "data": { "age": "45" }
  }
}

// 2. مباشرة في payload
{
  "payload": {
    "age": "45"
  }
}
```

### 7.4 تحويل الأنواع
```dart
String? getString(String key) {
  final value = json[key];
  if (value is String) return value;
  return value?.toString();  // تحويل أي نوع إلى String
}
```
- يحول أي نوع بيانات إلى String
- يضمن التوافق مع أنواع مختلفة من الخادم

---

## 8. كيف يعرف AI الحقل المناسب؟

**الجواب: AI لا يعرف الحقل مباشرة!**

بدلاً من ذلك:
1. **AI يحلل النص** ويستخرج المعلومات (اسم، عمر، أعراض، إلخ)
2. **AI يربط المعلومات بمفاتيح محددة** حسب **اتفاقية التسمية**
3. **AI يرسل البيانات مع المفاتيح الصحيحة**
4. **التطبيق يربط المفاتيح بالحقول** باستخدام `mergePartial()`

**مثال:**
```
AI يسمع: "المريض عمره 45"
  ↓
AI يستخرج: { "age": "45" }
  ↓
AI يرسل: { "age": "45" }
  ↓
mergePartial() يربط: age = "45"
```

---

## 9. الخلاصة

**آلية الربط تعتمد على:**
1. ✅ **اتفاقية تسمية موحدة** بين الخادم والتطبيق
2. ✅ **مفاتيح محددة** يرسلها الخادم
3. ✅ **دالة mergePartial()** تربط المفاتيح بالحقول
4. ✅ **استخدام ??=** لحماية القيم الموجودة
5. ✅ **تحديث تدريجي** أثناء المحادثة

**لا يحتاج النظام إلى:**
- ❌ قاعدة بيانات للربط
- ❌ ملفات تكوين
- ❌ AI يعرف بنية النموذج

**كل ما يحتاجه هو اتفاقية تسمية واضحة!**

