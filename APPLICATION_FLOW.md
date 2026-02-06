# Application Flow Documentation

This document describes all user workflows and navigation flows in the Mubeen Flutter Application.

---

## Table of Contents

1. [Application Launch & Authentication Flow](#1-application-launch--authentication-flow)
2. [User Registration Workflow](#2-user-registration-workflow)
3. [User Login Workflow](#3-user-login-workflow)
4. [Password Recovery Workflow](#4-password-recovery-workflow)
5. [Reporting a Case Workflow](#5-reporting-a-case-workflow)
6. [Registering a Case Workflow](#6-registering-a-case-workflow)
7. [Viewing Case History Workflow](#7-viewing-case-history-workflow)
8. [Settings & Profile Management Workflow](#8-settings--profile-management-workflow)
9. [Main Navigation Flow](#9-main-navigation-flow)

---

## 1. Application Launch & Authentication Flow

### Flow Diagram
```
App Start → SplashScreen → [Check Token] → [Valid?] → MainScreen
                                    ↓ No
                              LoginScreen
```

### Detailed Steps

1. **App Launch**
   - Application starts and displays `SplashScreen`
   - Shows app logo with fade-in animation (1 second delay)

2. **Token Validation**
   - `SplashScreen` checks `SharedPreferences` for stored authentication token
   - If token exists:
     - Initializes `FrappeClient` with token
     - Attempts to load cached user data from `SharedPreferences`
     - Calls `fetchProfile()` API to validate token
   - If token is valid:
     - Navigates to `MainScreen` (user is authenticated)
   - If token is invalid/missing:
     - Clears stored token and user data
     - Navigates to `LoginScreen`

3. **Navigation Outcomes**
   - **Authenticated**: User proceeds to `MainScreen` with bottom navigation
   - **Not Authenticated**: User is redirected to `LoginScreen`

### Key Screens
- **SplashScreen**: Initial screen with logo and authentication check
- **MainScreen**: Main app interface (if authenticated)
- **LoginScreen**: Authentication screen (if not authenticated)

---

## 2. User Registration Workflow

### Flow Diagram
```
LoginScreen → RegisterScreen → [Fill Form] → [Submit] → [Success] → LoginScreen
                                          ↓ Error
                                    Show Error Message
```

### Detailed Steps

1. **Access Registration**
   - User is on `LoginScreen`
   - User taps "Sign Up" link at the bottom of the login form
   - Navigates to `RegisterScreen`

2. **Fill Registration Form**
   - User enters:
     - **Full Name**: Required text field
     - **Email**: Validated for proper email format
     - **National ID**: 10-digit number
     - **Phone Number**: 9 digits (Saudi format, auto-prefixed with +966)
     - **Password**: Must meet requirements (min 6 chars, A-Z, a-z, 0-9, symbols)
     - **Account Type**: Select between "Paramedic" or "Reporter"

3. **Form Validation**
   - Real-time validation for:
     - Email format
     - Phone number format (exactly 9 digits)
     - Required fields
     - Account type selection

4. **Submit Registration**
   - User taps "Create Account" button
   - App calls `FrappeClient.register()` API
   - Shows loading indicator during submission

5. **Registration Outcomes**
   - **Success**:
     - Shows success snackbar
     - Navigates back to `LoginScreen`
     - User can now login with new credentials
   - **Error**:
     - Displays error message (translated)
     - Highlights specific field errors
     - User can correct and retry

### Key Screens
- **LoginScreen**: Entry point, contains "Sign Up" link
- **RegisterScreen**: Registration form with validation

### Features
- Language selection (English/Arabic) available
- Password visibility toggle
- Phone number formatting with Saudi flag and +966 prefix
- Comprehensive error handling with field-specific messages

---

## 3. User Login Workflow

### Flow Diagram
```
SplashScreen/LoginScreen → [Enter Credentials] → [Submit] → [Valid?] → MainScreen
                                                    ↓ No
                                              Show Error
```

### Detailed Steps

1. **Access Login**
   - User arrives at `LoginScreen` from:
     - `SplashScreen` (if not authenticated)
     - `RegisterScreen` (after registration)
     - `SettingsScreen` (after logout)
     - `ForgotPasswordScreen` (after password reset)

2. **Enter Credentials**
   - User enters:
     - **Email**: Can be pre-filled if "Remember Me" was checked previously
     - **Password**: With visibility toggle option
   - Optional: Check "Remember Me" to save email for next login

3. **Login Options**
   - **Sign In**: Standard login with credentials
   - **Forgot Password**: Navigate to password recovery
   - **Sign Up**: Navigate to registration
   - **Report Case without Login**: Guest access to report emergencies

4. **Submit Login**
   - User taps "Sign In" button
   - App validates:
     - Email format
     - Non-empty password
   - Calls `FrappeClient.login()` API

5. **Login Outcomes**
   - **Success**:
     - Receives authentication token and user data
     - Stores token and user data in `SharedPreferences`
     - Saves email if "Remember Me" is checked
     - Navigates to `MainScreen`
   - **Error**:
     - Displays error message (translated)
     - Highlights specific field errors (email/password)
     - User can retry or use recovery options

### Key Screens
- **LoginScreen**: Authentication interface
- **MainScreen**: Destination after successful login

### Features
- Remember email functionality
- Password visibility toggle
- Language selection
- Guest access to report cases
- Comprehensive error handling

---

## 4. Password Recovery Workflow

### Flow Diagram
```
LoginScreen → ForgotPasswordScreen → [Step 1: Email] → [Step 2: OTP] → [Step 3: New Password] → LoginScreen
                                                          ↓ Back
                                                    Previous Step
```

### Detailed Steps

1. **Access Password Recovery**
   - User is on `LoginScreen`
   - User taps "Forgot Password" link
   - Navigates to `ForgotPasswordScreen`

2. **Step 1: Enter Email**
   - User enters registered email address
   - User taps "Send Code" button
   - App calls `FrappeClient.forgotPassword()` API
   - OTP is sent to user's email
   - Screen transitions to OTP step

3. **Step 2: Verify OTP**
   - User receives 6-digit OTP code via email
   - User enters OTP code
   - User taps "Verify" button
   - App calls `FrappeClient.verifyPasswordResetOtp()` API
   - If valid, screen transitions to new password step
   - If invalid, shows error message

4. **Step 3: Set New Password**
   - User enters:
     - **New Password**: Must meet requirements
     - **Confirm Password**: Must match new password
   - Both fields have visibility toggles
   - User taps "Reset Password" button
   - App calls `FrappeClient.resetPassword()` API

5. **Password Reset Outcomes**
   - **Success**:
     - Shows success snackbar
     - Navigates to `LoginScreen`
     - User can login with new password
   - **Error**:
     - Displays error message
     - User can retry or go back to previous step

6. **Navigation Between Steps**
   - "Back" button allows navigation to previous step
   - On email step, "Back" returns to `LoginScreen`
   - Each step can be revisited if needed

### Key Screens
- **ForgotPasswordScreen**: Multi-step password recovery interface

### Features
- Three-step process with clear instructions
- OTP validation (6-digit code)
- Password matching validation
- Step-by-step navigation
- Error handling at each step

---

## 5. Reporting a Case Workflow

### Flow Diagram
```
LoginScreen/MainScreen → ReportCaseScreen → [Fill Case Details] → [Select Location] → [Submit] → [Success Dialog]
                                                                          ↓
                                                                    Google Maps
```

### Detailed Steps

1. **Access Report Case**
   - **Authenticated Users**: From `HomeContentScreen` → Tap "Report Case" card
   - **Guest Users**: From `LoginScreen` → Tap "Report Case without Login" button
   - Navigates to `ReportCaseScreen`

2. **Fill Case Information**
   - User enters/selects:
     - **Case Type**: Choose from 38 predefined types (Cardiac Arrest, Stroke, Trauma, etc.)
     - **Case Severity**: Select from ECHO, DELTA, BRAVO, CHARLIE, ALPHA
     - **Description**: Text field for case details
     - **Floor**: Floor number where case occurred
     - **Reporter Name**: Required for guest users (optional for authenticated)
     - **Reporter Phone**: Required for guest users (optional for authenticated)

3. **Select Location**
   - User taps "Add Location" button
   - Opens location selection bottom sheet with Google Maps
   - Options:
     - **Get Current Location**: Automatically centers map on user's GPS location
     - **Tap on Map**: User manually selects location by tapping map
   - Location is geocoded to address
   - Selected location is displayed with coordinates

4. **Draft Saving**
   - Form data is automatically saved to `SharedPreferences` as user types
   - Draft is restored if user leaves and returns
   - Prevents data loss

5. **Form Validation**
   - Validates:
     - Case type is selected
     - Case severity is selected
     - Location is selected (required)
     - Floor is entered
     - Reporter information (for guest users)

6. **Submit Case**
   - User taps "Submit" button
   - App calls `FrappeClient.createReportCase()` API
   - Shows loading indicator

7. **Submission Outcomes**
   - **Success**:
     - Shows success dialog
     - Clears form and draft data
     - User can:
       - Report another case
       - Return to previous screen
       - Login (if guest user)
   - **Error**:
     - Displays error message
     - User can correct and retry

### Key Screens
- **ReportCaseScreen**: Case reporting form with map integration
- **LoginScreen**: Entry point for guest users

### Features
- Works without authentication (guest mode)
- Google Maps integration for location selection
- Current location detection
- Address geocoding
- Auto-save draft functionality
- 38 case types and 5 severity levels
- Comprehensive validation

---

## 6. Registering a Case Workflow

### Flow Diagram
```
MainScreen → RegisterCaseListScreen → [Select Case] → RegisterCaseStartScreen → [Setup] → RegisterCaseRecordingScreen
                                                                                                    ↓
                                                                                        RegisterCaseFieldsScreen
                                                                                                    ↓
                                                                                              [Save Case]
```

### Detailed Steps

#### 6.1 View Available Cases

1. **Access Case List**
   - User is on `MainScreen` (Home tab)
   - User must have "Register Case" role
   - User taps "Register Case" card
   - Navigates to `RegisterCaseListScreen`

2. **View Cases**
   - Screen fetches list of reported cases from server
   - Displays cases with:
     - Case type and severity
     - Location and distance from current position
     - Date and time
     - Reporter phone (tap to call)
   - Cases are sorted by distance (nearest first)

3. **Select Case**
   - User taps "Accept" button on a case
   - Navigates to `RegisterCaseStartScreen`

#### 6.2 Setup Case Registration

4. **Initialize Registration**
   - `RegisterCaseStartScreen` loads:
     - API key from server (required for transcription)
     - Available translation languages
     - Case information from accepted report case

5. **Configure Languages**
   - User selects:
     - **Paramedic Language**: Arabic or English (default: Arabic)
     - **Patient Language**: From available translation languages
   - These settings affect transcription and translation

6. **Validate API Key**
   - App validates API key is available and valid
   - If invalid, shows error and prevents proceeding

7. **Start Recording**
   - User taps "Start Recording" button
   - Navigates to `RegisterCaseRecordingScreen` with:
     - API key
     - Language preferences
     - Case information
     - Main chat name (draft record)

#### 6.3 Record Conversation

8. **Audio Recording**
   - `RegisterCaseRecordingScreen` initializes:
     - Audio recorder
     - Real-time transcription client
     - Wakelock (prevents screen sleep)

9. **Start Recording Session**
   - User taps "Start" button
   - App requests microphone permission
   - Recording begins
   - Audio is streamed to transcription service in chunks (every 6 seconds)

10. **Live Transcription**
    - Real-time transcripts appear on screen:
      - Paramedic speech (in selected language)
      - Patient speech (translated to paramedic language)
    - Form data is automatically extracted from conversation
    - Transcripts are accumulated in a list

11. **Recording Controls**
    - **Pause/Resume**: Temporarily stop/continue recording
    - **Stop**: End recording session
    - Recording duration timer displays elapsed time

12. **Continue to Form**
    - User taps "Continue to Form" button
    - Or form is auto-filled when enough data is extracted
    - Navigates to `RegisterCaseFieldsScreen` with:
      - All transcripts
      - Extracted form data (draft)
      - Main chat name

#### 6.4 Complete Case Registration

13. **Review and Edit Form**
    - `RegisterCaseFieldsScreen` displays three tabs:
      - **Case Details**: Scene information, patient info, severity
      - **Medical Report**: Vital signs, exam findings, interventions
      - **Audio Transcript**: Full conversation transcript

14. **Edit Case Information**
    - User can:
      - Review auto-filled fields
      - Edit any field manually
      - Add missing information
      - Expand/collapse sections
    - Form supports comprehensive case data entry

15. **View Report Case Data**
    - Screen loads original report case information:
      - Location (displayed on map)
      - Date and time
      - Case type and severity
      - Reporter information

16. **Generate Medical Report** (Optional)
    - User can generate formatted medical report
    - Report includes all case details and findings

17. **Save Case**
    - User taps "Save" button
    - App validates required fields
    - Calls `FrappeClient.createMainChat()` or `updateMainChat()` API
    - Shows loading indicator

18. **Save Outcomes**
    - **Success**:
      - Shows success message
      - Clears draft data
      - Navigates back to case list or home
    - **Error**:
      - Displays error message
      - User can correct and retry

### Key Screens
- **RegisterCaseListScreen**: List of available cases to accept
- **RegisterCaseStartScreen**: Setup and language configuration
- **RegisterCaseRecordingScreen**: Audio recording with live transcription
- **RegisterCaseFieldsScreen**: Comprehensive case registration form

### Features
- Role-based access (Register Case role required)
- Real-time audio transcription
- Multi-language support with translation
- Automatic form field extraction
- Google Maps location display
- Comprehensive case data entry
- Medical report generation
- Draft saving functionality

---

## 7. Viewing Case History Workflow

### Flow Diagram
```
MainScreen → HistoryScreen → [Select Case] → ViewCaseDetailsScreen / ViewReportedCaseScreen
                    ↓
            [Filter/Search]
```

### Detailed Steps

1. **Access History**
   - User is on `MainScreen`
   - User taps "Cases" tab (index 1)
   - Navigates to `HistoryScreen`

2. **View Case Lists**
   - Screen displays two types of cases:
     - **Reported Cases**: Cases reported by user (or all if user has Report Case role)
     - **Registered Cases**: Cases registered by user (if user has Register Case role)
   - Role-based filtering:
     - "Report Case" only users see only reported cases tab
     - "Register Case" users see both tabs

3. **Search and Filter**
   - User can:
     - **Search**: Type to filter cases by name, type, or description
     - **Switch Tabs**: Toggle between reported and registered cases
     - **Pull to Refresh**: Reload case lists

4. **Select Case**
   - User taps on a case card
   - Navigation depends on case type:
     - **Reported Case**: Navigates to `ViewReportedCaseScreen`
     - **Registered Case**: Navigates to `ViewCaseDetailsScreen`

5. **View Reported Case Details**
   - `ViewReportedCaseScreen` displays:
     - Case type and severity
     - Location and description
     - Reporter name and phone (tap to call)
     - Date and time
   - Read-only view

6. **View Registered Case Details**
   - `ViewCaseDetailsScreen` displays three tabs:
     - **Case Details**: Scene information, patient info, severity
     - **Medical Report**: Complete medical report with all findings
     - **Audio Transcript**: Full conversation transcript
   - Additional features:
     - Location displayed on Google Maps
     - Report case information (if linked)
     - Expandable sections for organized viewing
   - Read-only view

7. **Edit Case** (Optional)
   - From `ViewCaseDetailsScreen`, user can:
     - Navigate to `RegisterCaseFieldsScreen` to edit
     - Continue registration if incomplete
     - Update case information

8. **Return to History**
   - User taps back button
   - Returns to `HistoryScreen` with previous search/filter state

### Key Screens
- **HistoryScreen**: Case history with search and filtering
- **ViewCaseDetailsScreen**: Detailed view of registered cases
- **ViewReportedCaseScreen**: Detailed view of reported cases
- **RegisterCaseFieldsScreen**: Edit case (from history)

### Features
- Dual case type display (reported vs registered)
- Role-based filtering
- Search functionality
- Pull-to-refresh
- Case detail viewing
- Location display on maps
- Medical report viewing
- Audio transcript viewing
- Case editing capability

---

## 8. Settings & Profile Management Workflow

### Flow Diagram
```
MainScreen → SettingsScreen → [Edit Profile] → [Save] → [Updated]
                    ↓
            [Change Password]
                    ↓
            [Update Avatar]
                    ↓
            [Change Language]
                    ↓
            [Logout / Delete Account]
```

### Detailed Steps

1. **Access Settings**
   - User is on `MainScreen`
   - User taps "Settings" tab (index 2)
   - Navigates to `SettingsScreen`

2. **View Profile**
   - Screen loads user profile from server
   - Displays:
     - Avatar (profile picture)
     - Full name
     - Email
     - Age
     - Medical ID
     - National ID

3. **Edit Personal Information**
   - User taps edit icon (top right)
   - Personal Information section expands
   - Fields become editable:
     - Full Name
     - Email
     - Age
     - Medical ID
     - National ID
   - User makes changes
   - User taps "Save Changes" button
   - App calls `FrappeClient.updateUserProfile()` API
   - Profile is updated and refreshed

4. **Update Avatar**
   - User taps on avatar circle
   - Bottom sheet appears with options:
     - "Choose from Gallery"
     - "Take a Photo"
   - User selects image source
   - Image is picked and compressed
   - App calls `FrappeClient.updateUserAvatar()` API
   - Avatar is updated and displayed

5. **Change Password**
   - User expands "Security Preferences" section
   - User enters:
     - Old Password
     - New Password (must meet requirements)
     - Confirm New Password (must match)
   - User taps "Save Changes" button
   - App calls `FrappeClient.updatePassword()` API
   - Success message is shown
   - Password fields are cleared

6. **Change Language**
   - In Personal Information section
   - User selects language:
     - English
     - Arabic (العربية)
   - Language changes immediately app-wide
   - Preference is saved to `SharedPreferences`

7. **Logout**
   - User taps "Logout" button
   - Confirmation may be shown (depending on implementation)
   - App clears:
     - Authentication token
     - User data from `SharedPreferences`
   - Navigates to `LoginScreen`

8. **Delete Account**
   - User taps "Delete Account" button
   - Confirmation dialog appears:
     - Warning about permanent deletion
     - "Cancel" and "Confirm Delete" options
   - If confirmed:
     - App calls `FrappeClient.deleteAccount()` API
     - Clears local data
     - Shows success message
     - Navigates to `LoginScreen`

### Key Screens
- **SettingsScreen**: Profile and settings management interface
- **LoginScreen**: Destination after logout or account deletion

### Features
- Profile editing with validation
- Avatar upload from gallery or camera
- Password change with confirmation
- Language selection with app-wide effect
- Account deletion with confirmation
- Expandable sections for organization
- Error handling and validation
- Loading states for all operations

---

## 9. Main Navigation Flow

### Flow Diagram
```
MainScreen (Bottom Navigation)
    ├── Home Tab (0) → HomeContentScreen
    ├── Cases Tab (1) → HistoryScreen
    └── Settings Tab (2) → SettingsScreen
```

### Detailed Steps

1. **Main Screen Structure**
   - `MainScreen` is the main navigation hub
   - Contains bottom navigation bar with three tabs:
     - **Home** (index 0): `HomeContentScreen`
     - **Cases** (index 1): `HistoryScreen`
     - **Settings** (index 2): `SettingsScreen`

2. **Tab Navigation**
   - User taps tab icons to switch between screens
   - Selected tab is highlighted
   - Each tab maintains its own state

3. **Back Button Behavior**
   - First back press: Shows "Press back again to exit" message
   - Second back press (within 2 seconds): Shows exit confirmation dialog
   - User confirms: App exits
   - User cancels: Returns to app

4. **Home Tab Flow**
   - Displays welcome message
   - Shows action cards:
     - "Report Case" (always visible)
     - "Register Case" (only if user has Register Case role)
   - Cards navigate to respective workflows

5. **Cases Tab Flow**
   - Displays case history
   - Supports search and filtering
   - Allows navigation to case details

6. **Settings Tab Flow**
   - Displays user profile and settings
   - Allows profile editing and account management

### Key Screens
- **MainScreen**: Main navigation container
- **HomeContentScreen**: Home tab content
- **HistoryScreen**: Cases tab content
- **SettingsScreen**: Settings tab content

### Features
- Persistent bottom navigation
- Tab state preservation
- Double-tap to exit confirmation
- Role-based UI rendering
- Safe area handling

---

## Workflow Summary

### Authentication Flows
- **Registration**: Create new account → Login
- **Login**: Authenticate → Main Screen
- **Password Recovery**: Email → OTP → New Password → Login

### Case Management Flows
- **Report Case**: Fill form → Select location → Submit
- **Register Case**: View cases → Accept → Setup → Record → Form → Save

### User Management Flows
- **View History**: Browse cases → View details
- **Settings**: Edit profile → Change password → Update avatar → Language

### Navigation Patterns
- **Main Navigation**: Bottom tabs (Home, Cases, Settings)
- **Deep Navigation**: Stack-based navigation with back button support
- **Guest Access**: Report cases without authentication

---

## Key Features Across Workflows

### Authentication
- Token-based authentication
- Token validation on app launch
- Automatic token refresh
- Guest access support

### Data Persistence
- SharedPreferences for:
  - Authentication tokens
  - User data
  - Draft forms
  - Language preferences
  - Remembered email

### Error Handling
- Translated error messages
- Field-specific error highlighting
- Network error handling
- Validation feedback

### Localization
- English and Arabic support
- App-wide language switching
- Translated error messages
- RTL support for Arabic

### Role-Based Access
- **Report Case Role**: Can report cases, view reported cases
- **Register Case Role**: Can accept and register cases, view registered cases
- **Both Roles**: Full access to all features

---

## Technical Implementation Notes

### Navigation
- Uses Flutter's `Navigator` with `MaterialPageRoute`
- `pushReplacement` for authentication flows
- `pushAndRemoveUntil` for logout flows
- `push` for detail views

### State Management
- StatefulWidget for local state
- SharedPreferences for persistent state
- Server state via FrappeClient API calls

### API Integration
- All server communication through `FrappeClient`
- Token-based authentication headers
- Error handling with `FrappeAuthException`
- Loading states for async operations

### Permissions
- Location permission for case reporting
- Microphone permission for case registration
- Camera permission for avatar upload
- Photo library permission for image selection

---

**Last Updated**: 2024
**App Version**: 1.0.0+3
**Bundle ID**: com.neoqalam.mubeen
