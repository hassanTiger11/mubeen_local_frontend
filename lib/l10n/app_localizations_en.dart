// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Mubeen';

  @override
  String get login => 'Login';

  @override
  String get createAccount => 'Create Account';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get userName => 'User Name';

  @override
  String get nationalId => 'National ID';

  @override
  String get phoneNumber => 'Phone Number';

  @override
  String get rememberMe => 'Remember me';

  @override
  String get forgotPassword => 'Forgot Password ?';

  @override
  String get forgotPasswordTitle => 'Forgot Password';

  @override
  String get signIn => 'Sign In';

  @override
  String get signUp => 'Sign Up';

  @override
  String alreadyHaveAccount(String signIn) {
    return 'Already have an account? $signIn';
  }

  @override
  String dontHaveAccount(String signUp) {
    return 'Don\'t have an account? $signUp';
  }

  @override
  String get pleaseEnterEmail => 'Please enter your email';

  @override
  String get pleaseEnterPassword => 'Please enter your password';

  @override
  String get pleaseEnterUserName => 'Please enter your user name';

  @override
  String get pleaseEnterFullName => 'Please enter your full name';

  @override
  String get pleaseEnterId => 'Please enter your ID';

  @override
  String welcome(String name) {
    return 'Welcome $name';
  }

  @override
  String get settings => 'Settings';

  @override
  String get chooseFromGallery => 'Choose from Gallery';

  @override
  String get takeAPhoto => 'Take a Photo';

  @override
  String get logout => 'Logout';

  @override
  String get personalInformation => 'Personal Information';

  @override
  String get securityPreferences => 'Security Preferences';

  @override
  String get fullName => 'Full Name';

  @override
  String get age => 'Age';

  @override
  String get medicalId => 'Medical ID';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get cancel => 'Cancel';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get oldPassword => 'Old Password';

  @override
  String get newPassword => 'New Password';

  @override
  String get confirmNewPassword => 'Confirm New Password';

  @override
  String get passwordUpdatedSuccessfully => 'Password updated successfully.';

  @override
  String get youAreNotLoggedIn => 'You are not logged in.';

  @override
  String get failedToLoadProfile => 'Failed to load profile.';

  @override
  String get failedToSaveChanges => 'Failed to save changes.';

  @override
  String get failedToUpdatePassword => 'Failed to update password.';

  @override
  String get failedToUpdateAvatar => 'Failed to update avatar.';

  @override
  String get reportCase => 'Report Case';

  @override
  String get reportCaseWithoutLogin => 'Report Case without Login';

  @override
  String get addLocation => 'Add Location';

  @override
  String get supportOthersWithCaseLocation =>
      'Support others with the case location';

  @override
  String get floor => 'Floor';

  @override
  String get enterFloor => 'Enter floor number';

  @override
  String get caseType => 'Case Type';

  @override
  String get selectCaseType => 'Select Case Type';

  @override
  String get caseSeverity => 'Case Severity';

  @override
  String get selectCaseSeverity => 'Select Case Severity';

  @override
  String get reporterName => 'Reporter Name';

  @override
  String get reporterPhoneNumber => 'Reporter Phone Number';

  @override
  String get pleaseEnterReporterName => 'Please enter reporter name';

  @override
  String get pleaseEnterReporterPhone => 'Please enter reporter phone number';

  @override
  String get description => 'Description';

  @override
  String get describeTheSituation => 'Describe the situation';

  @override
  String get report => 'Report';

  @override
  String get location => 'Location';

  @override
  String get currentLocation => 'Current Location';

  @override
  String get pinOnMap => 'Pin on Map';

  @override
  String get history => 'History';

  @override
  String get searchCase => 'Search Case';

  @override
  String get registeredCases => 'My Registered Cases';

  @override
  String get reportedCases => 'My Reported Cases';

  @override
  String get justNow => 'Just now';

  @override
  String minutesAgo(int count) {
    return '$count minutes ago';
  }

  @override
  String hoursAgo(int count) {
    return '$count hour ago';
  }

  @override
  String daysAgo(int count) {
    return '$count day ago';
  }

  @override
  String get failedToLoadCases => 'Failed to load cases.';

  @override
  String get registerCase => 'Register Case';

  @override
  String get reportSentSuccessfully => 'Report sent successfully';

  @override
  String get home => 'Home';

  @override
  String get search => 'Search';

  @override
  String get cases => 'My History';

  @override
  String get pleaseEnterPhoneNumber => 'Please enter your phone number';

  @override
  String get accountType => 'Account Type';

  @override
  String get pleaseSelectAccountType => 'Please select account type';

  @override
  String get rapidCare => 'RapidCare';

  @override
  String get paramedic => 'Paramedic';

  @override
  String get rapidAlertsForTeamResponse => 'Rapid alerts for team response';

  @override
  String get recordAndTrackCase => 'Record and track a case';

  @override
  String get noCasesFound => 'No cases found';

  @override
  String get minute => 'minute';

  @override
  String get minutes => 'minutes';

  @override
  String get hour => 'hour';

  @override
  String get hours => 'hours';

  @override
  String get day => 'day';

  @override
  String get days => 'days';

  @override
  String get ago => 'ago';

  @override
  String get pleaseEnterDescription => 'Please enter a description.';

  @override
  String get pleaseEnterLocation => 'Please select a location.';

  @override
  String get pleaseEnterFloor => 'Please enter floor number.';

  @override
  String get failedToSaveReportCase =>
      'Failed to save report case. Please try again.';

  @override
  String get locationServicesDisabled => 'Location services are disabled.';

  @override
  String get locationPermissionsDenied => 'Location permissions are denied.';

  @override
  String get locationPermissionsPermanentlyDenied =>
      'Location permissions are permanently denied.';

  @override
  String get errorGettingLocation => 'Error getting location';

  @override
  String get clientNotInitialized => 'Client not initialized.';

  @override
  String get failedToLoadCasesCheckConnection =>
      'Failed to load cases. Please check your internet connection and try again.';

  @override
  String get couldNotOpenGoogleMaps => 'Could not open Google Maps';

  @override
  String get connectionError =>
      'Connection error. Please check your internet connection.';

  @override
  String get unableToUpdateProfile => 'Unable to update profile.';

  @override
  String get emptyResponseFromServer => 'Empty response from server.';

  @override
  String get unexpectedResponse => 'Unexpected response from server.';

  @override
  String get locationNotAvailable => 'Location not available';

  @override
  String get useYourCurrentGpsLocation => 'Use your current GPS location';

  @override
  String get tapOnMapToSelectLocation => 'Tap on the map to select a location';

  @override
  String get nationalIdAlreadyRegistered =>
      'This national ID is already registered.';

  @override
  String get emailAlreadyRegistered => 'This email is already registered.';

  @override
  String get emailAlreadyInUse => 'This email is already in use.';

  @override
  String get invalidEmail => 'Invalid email address.';

  @override
  String get invalidPhoneNumber => 'Phone number must be 9 digits.';

  @override
  String get invalidReporterPhoneNumber =>
      'Reporter phone number must be 10 digits.';

  @override
  String get invalidPassword => 'Invalid password.';

  @override
  String get passwordTooShort => 'Password is too short.';

  @override
  String get unableToRegister => 'Unable to register. Please try again.';

  @override
  String get unableToSignIn => 'Unable to sign in. Please try again.';

  @override
  String get invalidResponseFormat => 'Invalid response format from server.';

  @override
  String get loginFailed => 'Login failed. Please try again.';

  @override
  String get unableToFetchProfile => 'Unable to fetch profile.';

  @override
  String get unableToSaveCase => 'Unable to save case.';

  @override
  String get unableToSaveReportCase => 'Unable to save report case.';

  @override
  String get unableToUpdatePassword => 'Unable to update password.';

  @override
  String get unableToUpdateAvatar => 'Unable to update avatar.';

  @override
  String get unableToFetchReportCases => 'Unable to fetch report cases.';

  @override
  String get emptyResponseFromServerWhenSavingCase =>
      'Empty response from server when saving case.';

  @override
  String get emptyResponseFromServerWhileSavingReportCase =>
      'Empty response from server while saving report case.';

  @override
  String get emptyResponseFromServerWhileUpdatingAvatar =>
      'Empty response from server while updating avatar.';

  @override
  String get emptyResponseFromServerWhileFetchingReportCases =>
      'Empty response from server while fetching report cases.';

  @override
  String get unexpectedResponseWhileSavingCase =>
      'Unexpected response while saving case.';

  @override
  String get unexpectedResponseWhileSavingReportCase =>
      'Unexpected response while saving report case.';

  @override
  String get unexpectedResponseWhileUpdatingAvatar =>
      'Unexpected response while updating avatar.';

  @override
  String get unexpectedResponseWhileFetchingReportCases =>
      'Unexpected response while fetching report cases.';

  @override
  String get connectionErrorWhileSavingCase =>
      'Connection error while saving case.';

  @override
  String get connectionErrorWhileSavingReportCase =>
      'Connection error while saving report case.';

  @override
  String get connectionErrorWhileUploadingAvatar =>
      'Connection error while uploading avatar.';

  @override
  String get connectionErrorWhileFetchingReportCases =>
      'Connection error while fetching report cases.';

  @override
  String get oldPasswordIncorrect => 'Old password is incorrect.';

  @override
  String get invalidLoginCredentials =>
      'Invalid login credentials. Please check your email and password.';

  @override
  String get userNotFound => 'User not found.';

  @override
  String get accountNotFound =>
      'Account not found. Please check your email address.';

  @override
  String get incorrectPassword => 'Incorrect password.';

  @override
  String get accountDisabled =>
      'Your account has been disabled. Please contact support.';

  @override
  String get tooManyFailedAttempts =>
      'Too many failed login attempts. Please try again later.';

  @override
  String get sessionExpired => 'Your session has expired. Please login again.';

  @override
  String get unauthorized => 'You are not authorized to perform this action.';

  @override
  String get forbidden => 'Access forbidden.';

  @override
  String get notFound => 'Resource not found.';

  @override
  String get serverError => 'Server error. Please try again later.';

  @override
  String get badRequest => 'Invalid request. Please check your input.';

  @override
  String get pressBackAgainToExit => 'Press back again to exit';

  @override
  String get exitApp => 'Exit App';

  @override
  String get doYouWantToExitApp => 'Do you want to exit the app?';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get listeningToYourThoughts => 'Listening to your thoughts..';

  @override
  String get paused => 'Paused';

  @override
  String get recording => 'Recording...';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get stop => 'Stop';

  @override
  String get processingAudio => 'Processing audio...';

  @override
  String get startSpeaking => 'Start speaking...';

  @override
  String get yourConversationWillAppearHere =>
      'Your conversation will appear here.';

  @override
  String get record => 'Record.';

  @override
  String get save => 'Save';

  @override
  String get revisitAnytime => 'Revisit anytime';

  @override
  String get tapTheRecordButton =>
      'Tap the record button to let the AI listen and help you understand the patient\'s condition in real time';

  @override
  String get medicalReport => 'Medical Report';

  @override
  String get chiefComplaint => 'Chief Complaint';

  @override
  String get caseDetails => 'Case Details';

  @override
  String get medicalReportTab => 'Medical Report';

  @override
  String get audioTranscript => 'Audio Transcript';

  @override
  String get sceneDetails => 'Scene Details';

  @override
  String get idImage => 'ID Image';

  @override
  String get takePhoto => 'Take Photo';

  @override
  String get noIdImage => 'No ID Image';

  @override
  String get savingCase => 'Saving case...';

  @override
  String get saveCase => 'Save Case';

  @override
  String get noTranscriptsAvailable => 'No transcripts available.';

  @override
  String get severityAndActions => 'Severity & Actions';

  @override
  String get patientInformation => 'Patient Information';

  @override
  String get vitalSigns => 'Vital Signs';

  @override
  String get examFindings => 'Exam Findings';

  @override
  String get interventions => 'Interventions';

  @override
  String get retry => 'Retry';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get deleteAccountConfirmation =>
      'Are you sure you want to delete your account? This action cannot be undone.';

  @override
  String get deleteAccountWarning =>
      'All your data will be permanently deleted.';

  @override
  String get confirmDelete => 'Confirm Delete';

  @override
  String get accountDeletedSuccessfully =>
      'Your account has been deleted successfully';

  @override
  String get failedToDeleteAccount =>
      'Failed to delete account. Please try again.';

  @override
  String get accountCreatedSuccessfully =>
      'Account created successfully. Please sign in.';

  @override
  String get forgotPasswordInstructions =>
      'Enter your email address and we will send you a verification code.';

  @override
  String get passwordResetEmailSent =>
      'Password reset email has been sent. Please check your inbox.';

  @override
  String get confirm => 'Confirm';

  @override
  String get confirmAcceptCase => 'Confirm accepting the case';

  @override
  String get confirmCancelAcceptCase => 'Confirm cancel accepting the case';

  @override
  String get cancelAcceptCaseMessage =>
      'Do you want to cancel accepting the case?';

  @override
  String get draftStatus => 'Draft';

  @override
  String get completedStatus => 'Completed';

  @override
  String get backToLogin => 'Back to Login';

  @override
  String get unableToSendPasswordReset =>
      'Unable to send password reset code. Please try again.';

  @override
  String get sendCode => 'Send Code';

  @override
  String get verificationCode => 'Verification Code';

  @override
  String get enterOtp => 'Enter 6-digit code';

  @override
  String get enterOtpInstructions =>
      'Enter the 6-digit code sent to your email.';

  @override
  String get pleaseEnterOtp => 'Please enter the verification code';

  @override
  String get invalidOtp =>
      'Invalid verification code. Please enter a valid 6-digit code.';

  @override
  String get otpExpired =>
      'Verification code has expired. Please request a new code.';

  @override
  String get verify => 'Verify';

  @override
  String get enterNewPasswordInstructions => 'Enter your new password.';

  @override
  String get resetPassword => 'Reset Password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match.';

  @override
  String get passwordResetSuccessfully =>
      'Password reset successfully. Please login with your new password.';

  @override
  String get unableToResetPassword =>
      'Unable to reset password. Please try again.';

  @override
  String get back => 'Back';

  @override
  String get date => 'Date';

  @override
  String get time => 'Time';

  @override
  String get callerPhone => 'Caller Phone';

  @override
  String get caseCode => 'Case Code';

  @override
  String get mechanism => 'Mechanism';

  @override
  String get severity => 'Severity';

  @override
  String get recommendation => 'Recommendation';

  @override
  String get reasoning => 'Reasoning';

  @override
  String get name => 'Name';

  @override
  String get gender => 'Gender';

  @override
  String get nationality => 'Nationality';

  @override
  String get id => 'ID';

  @override
  String get onset => 'Onset';

  @override
  String get duration => 'Duration';

  @override
  String get associatedSymptoms => 'Associated symptoms';

  @override
  String get allergies => 'Allergies';

  @override
  String get medications => 'Medications';

  @override
  String get pastHistory => 'Past history';

  @override
  String get lastMeal => 'Last meal';

  @override
  String get events => 'Events';

  @override
  String get bloodPressure => 'BP (Sys/Dia)';

  @override
  String get heartRate => 'Heart rate';

  @override
  String get respiratoryRate => 'Respiratory rate';

  @override
  String get spo2 => 'SpO₂';

  @override
  String get temperature => 'Temperature';

  @override
  String get gcs => 'GCS';

  @override
  String get painScore => 'Pain (0-10)';

  @override
  String get generatingReport => 'Generating report...';

  @override
  String get caseSavedSuccessfully => 'Case saved successfully';

  @override
  String get establishingConnection => 'Establishing connection...';

  @override
  String get continueToFields => 'Continue';

  @override
  String get betaVersion => 'Beta version';

  @override
  String get paramedicLanguage => 'Paramedic Language';

  @override
  String get patientLanguage => 'Patient Language';

  @override
  String get selectPatientLanguage => 'Select Patient Language';

  @override
  String get pleaseSelectLanguages => 'Please select both languages';

  @override
  String get autoDetect => 'Auto Detect';

  @override
  String get passwordRequirements =>
      'Password must be at least 6 characters and contain A-Z, a-z, 0-9 and symbols';
}
