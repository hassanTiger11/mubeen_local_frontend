# Why App Crashes on iPhone - Comprehensive Analysis

## 🔴 Critical Issue: Immediate Network Call on App Launch

**Location:** `lib/screens/splash_screen.dart:72`

**Problem:** The app makes a network call (`client.fetchProfile()`) immediately when the splash screen loads, without proper error handling or timeout protection.

```dart
// Try to fetch profile to verify token
await client.fetchProfile();  // ⚠️ This can crash if network fails or times out
```

**Why it crashes:**
- If the device has no internet connection, the network call fails
- If the server is unreachable, the exception isn't properly caught
- iOS may terminate the app if it takes too long to respond
- No timeout is set, so the app can hang indefinitely

**Fix Required:**
- Add proper timeout handling
- Wrap in try-catch with specific error handling
- Add network connectivity check before making the call
- Consider deferring this check until after the UI is shown

---

## 📱 iOS Configuration Issues

### 1. Missing Photo Library Permission Description

**Location:** `ios/Runner/Info.plist`

**Problem:** The app uses `image_picker` package but doesn't have `NSPhotoLibraryUsageDescription` in Info.plist.

**Current permissions:**
- ✅ `NSMicrophoneUsageDescription` - Present
- ✅ `NSCameraUsageDescription` - Present
- ✅ `NSLocationWhenInUseUsageDescription` - Present
- ❌ `NSPhotoLibraryUsageDescription` - **MISSING**

**Fix Required:**
Add to `ios/Runner/Info.plist`:
```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>This app needs photo library access to select patient identification documents.</string>
```

**Impact:** If the app tries to access the photo library without this key, iOS will crash the app immediately.

---

### 2. Google Maps API Key Configuration

**Location:** `ios/Runner/AppDelegate.swift:12`

**Current Code:**
```swift
GMSServices.provideAPIKey("AIzaSyD5RBECsfe9USTZtJd6pPHVRFrp8KtiY4Q")
```

**Potential Issues:**
- API key might be invalid or expired
- API key might not have iOS platform enabled in Google Cloud Console
- API key might have restrictions that prevent it from working on the device
- No error handling if Google Maps initialization fails

**Why it crashes:**
- If Google Maps SDK fails to initialize, it can cause a crash
- Invalid API keys cause silent failures that manifest as crashes later
- Missing error handling means the app doesn't gracefully handle Google Maps errors

**Fix Required:**
1. Verify the API key is valid and has iOS enabled
2. Add error handling around Google Maps initialization
3. Consider lazy-loading Google Maps only when needed

---

### 3. App Transport Security (ATS) Configuration

**Location:** `ios/Runner/Info.plist`

**Problem:** If the app makes HTTP (non-HTTPS) requests, iOS will block them unless ATS exceptions are configured.

**Current Status:** No ATS configuration found.

**Impact:** 
- If `AppConfig.frappeBaseUrl` uses HTTP instead of HTTPS, requests will fail
- Network failures can cause crashes if not handled properly

**Fix Required (if using HTTP):**
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

**Note:** Only add this if absolutely necessary. HTTPS is strongly recommended.

---

### 4. Missing Launch Screen Configuration

**Location:** `ios/Runner/Info.plist:27-30`

**Current Configuration:**
```xml
<key>UILaunchStoryboardName</key>
<string>LaunchScreen</string>
<key>UIMainStoryboardFile</key>
<string>Main</string>
```

**Potential Issue:** If the LaunchScreen.storyboard or Main.storyboard files are missing or corrupted, the app will crash immediately on launch.

**Verification Required:**
- Check that `ios/Runner/Base.lproj/LaunchScreen.storyboard` exists
- Check that `ios/Runner/Base.lproj/Main.storyboard` exists

---

### 5. iOS Deployment Target Mismatch

**Location:** `ios/Podfile:2` and `ios/Podfile:41`

**Current Configuration:**
```ruby
platform :ios, '14.0'
config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '14.0'
```

**Potential Issue:** If the device is running iOS < 14.0, the app won't install. However, if there's a mismatch between the Podfile and Xcode project settings, it can cause runtime crashes.

**Verification Required:**
- Ensure Xcode project settings match Podfile (iOS 14.0 minimum)
- Check that all CocoaPods dependencies support iOS 14.0+

---

## 💻 Application Code Issues

### 1. SharedPreferences Initialization Without Error Handling

**Location:** Multiple files (`lib/main.dart:35`, `lib/screens/splash_screen.dart:42`, etc.)

**Problem:** `SharedPreferences.getInstance()` is called without error handling. On iOS, this can fail in certain scenarios (e.g., if the app's container is corrupted).

**Current Code:**
```dart
final prefs = await SharedPreferences.getInstance();
```

**Why it crashes:**
- If SharedPreferences fails to initialize, the exception isn't caught
- The app continues with a null reference, causing crashes later

**Fix Required:**
```dart
try {
  final prefs = await SharedPreferences.getInstance();
  // Use prefs
} catch (e) {
  // Handle error gracefully
  debugPrint('Failed to initialize SharedPreferences: $e');
  // Fallback behavior
}
```

---

### 2. Synchronous Operations in initState

**Location:** `lib/main.dart:28-30`

**Problem:** `_loadLanguage()` is called in `initState()` and makes an async call to SharedPreferences. While this is generally safe, if it fails, it can cause issues.

**Current Code:**
```dart
@override
void initState() {
  super.initState();
  _loadLanguage();  // Async operation without await
}
```

**Impact:** If `_loadLanguage()` throws an unhandled exception, it can crash the app.

**Fix Required:** Already has try-catch, but ensure all error paths are covered.

---

### 3. Asset Loading Without Error Handling

**Location:** `lib/screens/splash_screen.dart:121-124`

**Problem:** The splash screen loads an asset (`assets/icon.png`) without error handling.

**Current Code:**
```dart
child: Image.asset(
  'assets/icon.png',
  fit: BoxFit.contain,
),
```

**Why it crashes:**
- If the asset file is missing or corrupted, `Image.asset()` throws an exception
- No error handling means the app crashes

**Fix Required:**
```dart
Image.asset(
  'assets/icon.png',
  fit: BoxFit.contain,
  errorBuilder: (context, error, stackTrace) {
    return const Icon(Icons.error); // Fallback UI
  },
)
```

---

### 4. Network Calls Without Timeout

**Location:** `lib/services/frappe_client.dart` (multiple locations)

**Problem:** HTTP requests don't have explicit timeouts configured, which can cause the app to hang or crash if the server is slow or unreachable.

**Impact:**
- Long-running requests can cause iOS to terminate the app
- No timeout means requests can hang indefinitely
- User experience is poor (app appears frozen)

**Fix Required:**
- Add timeout to all HTTP requests
- Implement retry logic with exponential backoff
- Show loading indicators with timeout warnings

---

### 5. Permission Requests on App Launch

**Location:** `lib/services/realtime_client.dart:76`

**Problem:** The app requests microphone permission, but this might be happening too early in the app lifecycle.

**Current Code:**
```dart
final status = await Permission.microphone.request();
```

**Why it crashes:**
- Requesting permissions before the app is fully initialized can cause issues
- If permission is denied permanently, the app might not handle it gracefully
- Permission dialogs shown too early can interfere with app launch

**Fix Required:**
- Defer permission requests until they're actually needed
- Handle all permission states (granted, denied, permanently denied)
- Show appropriate UI for each permission state

---

### 6. JSON Decoding Without Error Handling

**Location:** `lib/screens/splash_screen.dart:62`

**Problem:** JSON decoding is wrapped in try-catch, but the error is silently ignored.

**Current Code:**
```dart
try {
  final decoded = jsonDecode(userJson);
  if (decoded is Map<String, dynamic>) {
    client.setCurrentUser(decoded);
  }
} catch (_) {
  // Ignore JSON decode errors  ⚠️ Silent failure
}
```

**Impact:** If the JSON is corrupted, the app continues with invalid data, which can cause crashes later.

**Fix Required:**
- Log the error for debugging
- Clear corrupted data
- Handle the error case explicitly

---

## 🔍 Common iOS-Specific Crash Causes

### 1. Thread Safety Issues

**Problem:** iOS is very strict about thread safety. Operations that modify UI must be on the main thread.

**Potential Issues:**
- Network callbacks might not be on the main thread
- SharedPreferences operations might not be thread-safe in all scenarios
- State updates after async operations might happen off the main thread

**Fix Required:**
- Ensure all UI updates are wrapped in `if (mounted)` checks
- Use `WidgetsBinding.instance.addPostFrameCallback` for UI updates after async operations
- Verify all setState calls are on the main thread

---

### 2. Memory Pressure

**Problem:** iOS can terminate apps that use too much memory.

**Potential Issues:**
- Large images loaded without optimization
- Memory leaks from unclosed streams or connections
- Too many simultaneous network requests

**Fix Required:**
- Implement image caching and resizing
- Close all streams and connections properly
- Limit concurrent network requests
- Monitor memory usage

---

### 3. Background Execution Limitations

**Problem:** iOS has strict limits on background execution.

**Potential Issues:**
- Network requests might be cancelled when app goes to background
- Audio recording might be interrupted
- Location updates might be suspended

**Fix Required:**
- Handle background/foreground transitions properly
- Request appropriate background modes if needed
- Save state when app goes to background

---

## 🛠️ Recommended Fixes (Priority Order)

### Priority 1: Critical (Fix Immediately)

1. **Add Photo Library Permission**
   - Add `NSPhotoLibraryUsageDescription` to Info.plist

2. **Add Error Handling to Network Calls**
   - Wrap `client.fetchProfile()` in try-catch with timeout
   - Add network connectivity check

3. **Add Asset Error Handling**
   - Add `errorBuilder` to all `Image.asset()` calls

4. **Verify Google Maps API Key**
   - Check API key validity and iOS platform enablement
   - Add error handling for Google Maps initialization

### Priority 2: Important (Fix Soon)

5. **Add SharedPreferences Error Handling**
   - Wrap all `SharedPreferences.getInstance()` calls in try-catch

6. **Add HTTP Request Timeouts**
   - Configure timeouts for all HTTP requests
   - Add retry logic

7. **Improve JSON Error Handling**
   - Log JSON decode errors
   - Clear corrupted data

### Priority 3: Nice to Have (Fix When Possible)

8. **Optimize Memory Usage**
   - Implement image caching
   - Close streams properly

9. **Improve Permission Handling**
   - Defer permission requests until needed
   - Handle all permission states

10. **Add App Transport Security Configuration**
    - Configure ATS if using HTTP (prefer HTTPS)

---

## 🔬 Debugging Steps

### 1. Check Device Logs

Connect your iPhone to a Mac and use Console.app or Xcode to view crash logs:

```bash
# On Mac, open Console.app
# Filter by your app's bundle ID: com.neoqalam.mubeen
# Look for crash reports and error messages
```

### 2. Enable Flutter Debug Logging

Run the app with verbose logging:

```bash
flutter run --verbose
```

### 3. Check Xcode Console

If you have access to Xcode:
- Open the project in Xcode
- Run on device
- Check the console for error messages

### 4. Test Network Connectivity

Verify the app can reach the server:

```dart
// Add this test in splash_screen.dart
try {
  final response = await http.get(Uri.parse('https://mubeen.neoqalam.com'));
  print('Server reachable: ${response.statusCode}');
} catch (e) {
  print('Server unreachable: $e');
}
```

### 5. Test Without Network

Test the app with airplane mode enabled to see if network issues cause crashes.

### 6. Test With Invalid Data

Clear app data and test with corrupted SharedPreferences to see if error handling works.

---

## 📋 Checklist for Fixing Crashes

- [ ] Add `NSPhotoLibraryUsageDescription` to Info.plist
- [ ] Add error handling to `client.fetchProfile()` in splash_screen.dart
- [ ] Add timeout to all HTTP requests
- [ ] Add `errorBuilder` to all `Image.asset()` calls
- [ ] Verify Google Maps API key is valid and iOS-enabled
- [ ] Add try-catch around all `SharedPreferences.getInstance()` calls
- [ ] Add network connectivity check before making requests
- [ ] Test app with airplane mode enabled
- [ ] Test app with invalid/corrupted SharedPreferences data
- [ ] Verify all assets exist and are properly referenced
- [ ] Check device logs for specific error messages
- [ ] Test on multiple iOS versions (14.0+)
- [ ] Test on different iPhone models

---

## 🎯 Most Likely Root Cause

Based on the analysis, the **most likely cause** of the immediate crash is:

1. **Missing Photo Library Permission** - If the app tries to access photos without the Info.plist key, iOS terminates it immediately
2. **Network Call Failure on Launch** - The `fetchProfile()` call in splash_screen.dart without proper error handling
3. **Google Maps Initialization Failure** - Invalid or misconfigured API key causing silent failure

**Recommended First Fix:**
Add the missing `NSPhotoLibraryUsageDescription` key and add comprehensive error handling to the splash screen's network call.

---

## 📚 Additional Resources

- [iOS Info.plist Keys Reference](https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/CocoaKeys.html)
- [Flutter iOS Deployment Guide](https://docs.flutter.dev/deployment/ios)
- [Google Maps iOS SDK Setup](https://developers.google.com/maps/documentation/ios-sdk/get-api-key)
- [Flutter Error Handling Best Practices](https://docs.flutter.dev/testing/errors)

---

**Last Updated:** 2024
**App Version:** 1.0.0+3
**Bundle ID:** com.neoqalam.mubeen
