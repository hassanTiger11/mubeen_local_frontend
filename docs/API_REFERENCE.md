# مرجع API - تطبيق مبين

## 📋 جدول المحتويات

- [Frappe Backend API](#frappe-backend-api)
- [OpenAI Realtime API](#openai-realtime-api)
- [Request/Response Examples](#requestresponse-examples)

---

## 🔌 Frappe Backend API

### Base URL

جميع الـ endpoints تستخدم:
```
{AppConfig.frappeBaseUrl}/api/method/{module}.{method}
```

**الافتراضي:** `https://mubeen.wowdigital.sa`

---

### Authentication

#### Login
```http
POST /api/method/login
Content-Type: application/json

{
  "usr": "user@example.com",
  "pwd": "password"
}
```

**Response:**
```json
{
  "message": "Logged In",
  "home_page": "/app",
  "full_name": "User Name"
}
```

#### Register
```http
POST /api/method/musaf.api.main_chat_flutter.register
Content-Type: application/json
Authorization: token {token}

{
  "email": "user@example.com",
  "password": "password",
  "full_name": "User Name",
  "phone": "1234567890"
}
```

---

### Report Cases

#### Save Report Case
```http
POST /api/method/musaf.api.main_chat_flutter.save_report_case
Content-Type: application/json
Authorization: token {token}

{
  "location_address": "Address",
  "floor": "2",
  "description": "Case description",
  "case_type": "Emergency",
  "case_severity": "High",
  "reporter_name": "Reporter Name",
  "reporter_phone": "1234567890"
}
```

**Response:**
```json
{
  "message": {
    "name": "REPORT-00001"
  }
}
```

#### Get Report Cases
```http
GET /api/method/musaf.api.main_chat_flutter.get_report_cases
Authorization: token {token}
```

**Response:**
```json
{
  "message": [
    {
      "name": "REPORT-00001",
      "creation": "2024-01-01 10:00:00",
      "status": "تم رفع البلاغ",
      "location_address": "Address"
    }
  ]
}
```

---

### Main Chat

#### Save Main Chat
```http
POST /api/method/musaf.api.main_chat_flutter.save_mobile_main_chat
Content-Type: application/json
Authorization: token {token}

{
  "report_case": "REPORT-00001",
  "status": "Draft",
  "name1": "Patient Name",
  "severity": "High",
  "recommendation": "Recommendation",
  "reasoning": "Reasoning",
  "gender": "Male",
  "age": 30,
  "blood_pressure": "120/80",
  "heart_rate": 72,
  "respiratory_rate": 18,
  "spo2": 98,
  "temperature": 36.5,
  "gcs": 15,
  "pain_score": 3
}
```

**Response:**
```json
{
  "message": {
    "name": "MAIN-CHAT-00001"
  }
}
```

#### Get Main Chat by Name
```http
GET /api/method/musaf.api.main_chat_flutter.get_main_chat_by_name?name=MAIN-CHAT-00001
Authorization: token {token}
```

**Response:**
```json
{
  "message": {
    "name": "MAIN-CHAT-00001",
    "status": "Draft",
    "name1": "Patient Name",
    "severity": "High",
    ...
  }
}
```

#### Get Main Chat Cases
```http
GET /api/method/musaf.api.main_chat_flutter.get_main_chat_cases
Authorization: token {token}
```

**Response:**
```json
{
  "message": [
    {
      "name": "MAIN-CHAT-00001",
      "creation": "2024-01-01 10:00:00",
      "status": "Draft",
      "report_case": "REPORT-00001"
    }
  ]
}
```

#### Delete Main Chat
```http
DELETE /api/method/musaf.api.main_chat_flutter.delete_main_chat?name=MAIN-CHAT-00001
Authorization: token {token}
```

**Response:**
```json
{
  "message": "Deleted"
}
```

---

### AI Services

#### Extract Medical Report
```http
POST /api/method/musaf.api.main_chat_flutter.extract_medical_report_from_conversation
Content-Type: application/json
Authorization: token {token}

{
  "conversation_text": "paramedic: Hello\npatient: I have pain"
}
```

**Response:**
```json
{
  "message": {
    "name1": "Patient Name",
    "severity": "High",
    "recommendation": "Recommendation",
    ...
  }
}
```

---

### Settings

#### Get Settings AI
```http
GET /api/method/musaf.api.main_chat_flutter.get_settings_ai
Authorization: token {token}
```

**Response:**
```json
{
  "message": {
    "openai_api_key": "sk-...",
    "prompt_translation": "You are a translator..."
  }
}
```

---

### Languages

#### Get Translation Languages
```http
GET /api/method/musaf.api.main_chat_flutter.get_translation_languages
Authorization: token {token}
```

**Response:**
```json
{
  "message": {
    "languages": [
      {
        "code": "ar",
        "arabic_name": "العربية",
        "english_name": "Arabic"
      },
      {
        "code": "en",
        "arabic_name": "الإنجليزية",
        "english_name": "English"
      }
    ]
  }
}
```

---

## 🤖 OpenAI Realtime API

### WebSocket Connection

```
wss://api.openai.com/v1/realtime?intent=transcription
```

### Headers

```http
Authorization: Bearer {api_key}
```

### Session Update

```json
{
  "type": "session.update",
  "session": {
    "type": "transcription",
    "audio": {
      "input": {
        "format": {
          "type": "audio/pcm",
          "rate": 24000
        },
        "noise_reduction": {
          "type": "far_field"
        },
        "transcription": {
          "model": "gpt-4o-transcribe",
          "prompt": "You are transcribing a medical emergency conversation..."
        },
        "turn_detection": {
          "type": "server_vad",
          "threshold": 0.5,
          "prefix_padding_ms": 300,
          "silence_duration_ms": 500
        }
      }
    },
    "include": ["item.input_audio_transcription.logprobs"]
  }
}
```

### Transcription Event

**Input:**
```json
{
  "type": "conversation.item.input_audio_transcription.completed",
  "item": {
    "id": "item_123",
    "type": "input_audio_transcription",
    "status": "completed",
    "text": "Hello, how are you?"
  }
}
```

### Translation Event

**Input:**
```json
{
  "type": "conversation.item.create",
  "item": {
    "type": "message",
    "role": "user",
    "content": [
      {
        "type": "input_text",
        "text": "Hello, how are you?"
      }
    ]
  }
}
```

**Output:**
```json
{
  "type": "response.output_text.delta",
  "delta": "مرحبا، كيف حالك؟"
}
```

```json
{
  "type": "response.output_text.done",
  "text": "مرحبا، كيف حالك؟"
}
```

---

## 📝 Request/Response Examples

### Complete Flow Example

#### 1. Login
```dart
final client = FrappeClient(baseUrl: AppConfig.frappeBaseUrl);
final result = await client.login(
  email: 'user@example.com',
  password: 'password',
);
// Token saved automatically
```

#### 2. Save Report Case
```dart
final reportCase = await client.saveReportCase(
  locationAddress: 'Address',
  floor: '2',
  description: 'Description',
);
// Returns: {'name': 'REPORT-00001'}
```

#### 3. Start Recording
```dart
final realtimeClient = RealtimeClient(
  apiKey: 'sk-...',
  paramedicLang: 'ar',
  patientLang: 'en',
  onTranscript: (entry) {
    print('${entry.speaker}: ${entry.text}');
    print('Translation: ${entry.translated}');
  },
);
await realtimeClient.start();
```

#### 4. Save Main Chat
```dart
final mainChat = await client.saveMobileMainChat(
  MainChatPayload.fromPartial({
    'report_case': 'REPORT-00001',
    'status': 'Draft',
    'name1': 'Patient Name',
    ...
  }),
);
// Returns: {'name': 'MAIN-CHAT-00001'}
```

#### 5. Extract Medical Report
```dart
final report = await client.extractMedicalReportFromConversation(
  conversationText: 'paramedic: Hello\npatient: I have pain',
);
// Returns: MainChatPayload with extracted fields
```

#### 6. Update Main Chat (Complete)
```dart
await client.saveMobileMainChat(
  MainChatPayload.fromPartial({
    'name': 'MAIN-CHAT-00001',
    'status': 'Completed',
    ...
  }),
);
```

---

## 🔒 Error Handling

### Frappe API Errors

```dart
try {
  await client.someMethod();
} on FrappeAuthException catch (e) {
  // Authentication error
  print('Auth error: ${e.message}');
} on http.ClientException catch (e) {
  // Network error
  print('Network error: $e');
} catch (e) {
  // General error
  print('Error: $e');
}
```

### OpenAI API Errors

```dart
try {
  await realtimeClient.start();
} catch (e) {
  print('OpenAI error: $e');
  // Handle error
}
```

---

## 📊 Status Codes

### HTTP Status Codes

- `200` - Success
- `400` - Bad Request
- `401` - Unauthorized
- `403` - Forbidden
- `404` - Not Found
- `500` - Internal Server Error

### Frappe Response Format

```json
{
  "message": {
    // Success data
  }
}
```

أو

```json
{
  "exc_type": "ValidationError",
  "exc": "Error message"
}
```

---

**آخر تحديث:** 2024

