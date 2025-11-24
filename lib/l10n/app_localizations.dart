import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Mubeen'**
  String get appTitle;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @userName.
  ///
  /// In en, this message translates to:
  /// **'User Name'**
  String get userName;

  /// No description provided for @nationalId.
  ///
  /// In en, this message translates to:
  /// **'National ID'**
  String get nationalId;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneNumber;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMe;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password ?'**
  String get forgotPassword;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? {signIn}'**
  String alreadyHaveAccount(String signIn);

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? {signUp}'**
  String dontHaveAccount(String signUp);

  /// No description provided for @pleaseEnterEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get pleaseEnterEmail;

  /// No description provided for @pleaseEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password'**
  String get pleaseEnterPassword;

  /// No description provided for @pleaseEnterUserName.
  ///
  /// In en, this message translates to:
  /// **'Please enter your user name'**
  String get pleaseEnterUserName;

  /// No description provided for @pleaseEnterFullName.
  ///
  /// In en, this message translates to:
  /// **'Please enter your full name'**
  String get pleaseEnterFullName;

  /// No description provided for @pleaseEnterId.
  ///
  /// In en, this message translates to:
  /// **'Please enter your ID'**
  String get pleaseEnterId;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome {name}'**
  String welcome(String name);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get chooseFromGallery;

  /// No description provided for @takeAPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a Photo'**
  String get takeAPhoto;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @personalInformation.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInformation;

  /// No description provided for @securityPreferences.
  ///
  /// In en, this message translates to:
  /// **'Security Preferences'**
  String get securityPreferences;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get age;

  /// No description provided for @medicalId.
  ///
  /// In en, this message translates to:
  /// **'Medical ID'**
  String get medicalId;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @oldPassword.
  ///
  /// In en, this message translates to:
  /// **'Old Password'**
  String get oldPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirmNewPassword;

  /// No description provided for @passwordUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully.'**
  String get passwordUpdatedSuccessfully;

  /// No description provided for @youAreNotLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'You are not logged in.'**
  String get youAreNotLoggedIn;

  /// No description provided for @failedToLoadProfile.
  ///
  /// In en, this message translates to:
  /// **'Failed to load profile.'**
  String get failedToLoadProfile;

  /// No description provided for @failedToSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Failed to save changes.'**
  String get failedToSaveChanges;

  /// No description provided for @failedToUpdatePassword.
  ///
  /// In en, this message translates to:
  /// **'Failed to update password.'**
  String get failedToUpdatePassword;

  /// No description provided for @failedToUpdateAvatar.
  ///
  /// In en, this message translates to:
  /// **'Failed to update avatar.'**
  String get failedToUpdateAvatar;

  /// No description provided for @reportCase.
  ///
  /// In en, this message translates to:
  /// **'Report Case'**
  String get reportCase;

  /// No description provided for @addLocation.
  ///
  /// In en, this message translates to:
  /// **'Add Location'**
  String get addLocation;

  /// No description provided for @supportOthersWithCaseLocation.
  ///
  /// In en, this message translates to:
  /// **'Support others with the case location'**
  String get supportOthersWithCaseLocation;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @describeTheSituation.
  ///
  /// In en, this message translates to:
  /// **'Describe the situation'**
  String get describeTheSituation;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get report;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @currentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current Location'**
  String get currentLocation;

  /// No description provided for @pinOnMap.
  ///
  /// In en, this message translates to:
  /// **'Pin on Map'**
  String get pinOnMap;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @searchCase.
  ///
  /// In en, this message translates to:
  /// **'Search Case'**
  String get searchCase;

  /// No description provided for @registeredCases.
  ///
  /// In en, this message translates to:
  /// **'Registered Cases'**
  String get registeredCases;

  /// No description provided for @reportedCases.
  ///
  /// In en, this message translates to:
  /// **'Reported Cases'**
  String get reportedCases;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} minutes ago'**
  String minutesAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} hour ago'**
  String hoursAgo(int count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} day ago'**
  String daysAgo(int count);

  /// No description provided for @failedToLoadCases.
  ///
  /// In en, this message translates to:
  /// **'Failed to load cases.'**
  String get failedToLoadCases;

  /// No description provided for @registerCase.
  ///
  /// In en, this message translates to:
  /// **'Register Case'**
  String get registerCase;

  /// No description provided for @reportSentSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Report sent successfully'**
  String get reportSentSuccessfully;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @cases.
  ///
  /// In en, this message translates to:
  /// **'Cases'**
  String get cases;

  /// No description provided for @pleaseEnterPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Please enter your phone number'**
  String get pleaseEnterPhoneNumber;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Account Type'**
  String get accountType;

  /// No description provided for @pleaseSelectAccountType.
  ///
  /// In en, this message translates to:
  /// **'Please select account type'**
  String get pleaseSelectAccountType;

  /// No description provided for @rapidCare.
  ///
  /// In en, this message translates to:
  /// **'RapidCare'**
  String get rapidCare;

  /// No description provided for @paramedic.
  ///
  /// In en, this message translates to:
  /// **'Paramedic'**
  String get paramedic;

  /// No description provided for @rapidAlertsForTeamResponse.
  ///
  /// In en, this message translates to:
  /// **'Rapid alerts for team response'**
  String get rapidAlertsForTeamResponse;

  /// No description provided for @recordAndTrackCase.
  ///
  /// In en, this message translates to:
  /// **'Record and track a case'**
  String get recordAndTrackCase;

  /// No description provided for @noCasesFound.
  ///
  /// In en, this message translates to:
  /// **'No cases found'**
  String get noCasesFound;

  /// No description provided for @minute.
  ///
  /// In en, this message translates to:
  /// **'minute'**
  String get minute;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutes;

  /// No description provided for @hour.
  ///
  /// In en, this message translates to:
  /// **'hour'**
  String get hour;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get hours;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get day;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get days;

  /// No description provided for @ago.
  ///
  /// In en, this message translates to:
  /// **'ago'**
  String get ago;

  /// No description provided for @pleaseEnterDescription.
  ///
  /// In en, this message translates to:
  /// **'Please enter a description.'**
  String get pleaseEnterDescription;

  /// No description provided for @failedToSaveReportCase.
  ///
  /// In en, this message translates to:
  /// **'Failed to save report case. Please try again.'**
  String get failedToSaveReportCase;

  /// No description provided for @locationServicesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are disabled.'**
  String get locationServicesDisabled;

  /// No description provided for @locationPermissionsDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permissions are denied.'**
  String get locationPermissionsDenied;

  /// No description provided for @locationPermissionsPermanentlyDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permissions are permanently denied.'**
  String get locationPermissionsPermanentlyDenied;

  /// No description provided for @errorGettingLocation.
  ///
  /// In en, this message translates to:
  /// **'Error getting location'**
  String get errorGettingLocation;

  /// No description provided for @clientNotInitialized.
  ///
  /// In en, this message translates to:
  /// **'Client not initialized.'**
  String get clientNotInitialized;

  /// No description provided for @failedToLoadCasesCheckConnection.
  ///
  /// In en, this message translates to:
  /// **'Failed to load cases. Please check your internet connection and try again.'**
  String get failedToLoadCasesCheckConnection;

  /// No description provided for @couldNotOpenGoogleMaps.
  ///
  /// In en, this message translates to:
  /// **'Could not open Google Maps'**
  String get couldNotOpenGoogleMaps;

  /// No description provided for @connectionError.
  ///
  /// In en, this message translates to:
  /// **'Connection error. Please check your internet connection.'**
  String get connectionError;

  /// No description provided for @unableToUpdateProfile.
  ///
  /// In en, this message translates to:
  /// **'Unable to update profile.'**
  String get unableToUpdateProfile;

  /// No description provided for @emptyResponseFromServer.
  ///
  /// In en, this message translates to:
  /// **'Empty response from server.'**
  String get emptyResponseFromServer;

  /// No description provided for @unexpectedResponse.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response from server.'**
  String get unexpectedResponse;

  /// No description provided for @locationNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Location not available'**
  String get locationNotAvailable;

  /// No description provided for @useYourCurrentGpsLocation.
  ///
  /// In en, this message translates to:
  /// **'Use your current GPS location'**
  String get useYourCurrentGpsLocation;

  /// No description provided for @tapOnMapToSelectLocation.
  ///
  /// In en, this message translates to:
  /// **'Tap on the map to select a location'**
  String get tapOnMapToSelectLocation;

  /// No description provided for @nationalIdAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This national ID is already registered.'**
  String get nationalIdAlreadyRegistered;

  /// No description provided for @emailAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered.'**
  String get emailAlreadyRegistered;

  /// No description provided for @emailAlreadyInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already in use.'**
  String get emailAlreadyInUse;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid email address.'**
  String get invalidEmail;

  /// No description provided for @invalidPassword.
  ///
  /// In en, this message translates to:
  /// **'Invalid password.'**
  String get invalidPassword;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password is too short.'**
  String get passwordTooShort;

  /// No description provided for @unableToRegister.
  ///
  /// In en, this message translates to:
  /// **'Unable to register. Please try again.'**
  String get unableToRegister;

  /// No description provided for @unableToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Unable to sign in. Please try again.'**
  String get unableToSignIn;

  /// No description provided for @invalidResponseFormat.
  ///
  /// In en, this message translates to:
  /// **'Invalid response format from server.'**
  String get invalidResponseFormat;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed. Please try again.'**
  String get loginFailed;

  /// No description provided for @unableToFetchProfile.
  ///
  /// In en, this message translates to:
  /// **'Unable to fetch profile.'**
  String get unableToFetchProfile;

  /// No description provided for @unableToSaveCase.
  ///
  /// In en, this message translates to:
  /// **'Unable to save case.'**
  String get unableToSaveCase;

  /// No description provided for @unableToSaveReportCase.
  ///
  /// In en, this message translates to:
  /// **'Unable to save report case.'**
  String get unableToSaveReportCase;

  /// No description provided for @unableToUpdatePassword.
  ///
  /// In en, this message translates to:
  /// **'Unable to update password.'**
  String get unableToUpdatePassword;

  /// No description provided for @unableToUpdateAvatar.
  ///
  /// In en, this message translates to:
  /// **'Unable to update avatar.'**
  String get unableToUpdateAvatar;

  /// No description provided for @unableToFetchReportCases.
  ///
  /// In en, this message translates to:
  /// **'Unable to fetch report cases.'**
  String get unableToFetchReportCases;

  /// No description provided for @emptyResponseFromServerWhenSavingCase.
  ///
  /// In en, this message translates to:
  /// **'Empty response from server when saving case.'**
  String get emptyResponseFromServerWhenSavingCase;

  /// No description provided for @emptyResponseFromServerWhileSavingReportCase.
  ///
  /// In en, this message translates to:
  /// **'Empty response from server while saving report case.'**
  String get emptyResponseFromServerWhileSavingReportCase;

  /// No description provided for @emptyResponseFromServerWhileUpdatingAvatar.
  ///
  /// In en, this message translates to:
  /// **'Empty response from server while updating avatar.'**
  String get emptyResponseFromServerWhileUpdatingAvatar;

  /// No description provided for @emptyResponseFromServerWhileFetchingReportCases.
  ///
  /// In en, this message translates to:
  /// **'Empty response from server while fetching report cases.'**
  String get emptyResponseFromServerWhileFetchingReportCases;

  /// No description provided for @unexpectedResponseWhileSavingCase.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response while saving case.'**
  String get unexpectedResponseWhileSavingCase;

  /// No description provided for @unexpectedResponseWhileSavingReportCase.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response while saving report case.'**
  String get unexpectedResponseWhileSavingReportCase;

  /// No description provided for @unexpectedResponseWhileUpdatingAvatar.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response while updating avatar.'**
  String get unexpectedResponseWhileUpdatingAvatar;

  /// No description provided for @unexpectedResponseWhileFetchingReportCases.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response while fetching report cases.'**
  String get unexpectedResponseWhileFetchingReportCases;

  /// No description provided for @connectionErrorWhileSavingCase.
  ///
  /// In en, this message translates to:
  /// **'Connection error while saving case.'**
  String get connectionErrorWhileSavingCase;

  /// No description provided for @connectionErrorWhileSavingReportCase.
  ///
  /// In en, this message translates to:
  /// **'Connection error while saving report case.'**
  String get connectionErrorWhileSavingReportCase;

  /// No description provided for @connectionErrorWhileUploadingAvatar.
  ///
  /// In en, this message translates to:
  /// **'Connection error while uploading avatar.'**
  String get connectionErrorWhileUploadingAvatar;

  /// No description provided for @connectionErrorWhileFetchingReportCases.
  ///
  /// In en, this message translates to:
  /// **'Connection error while fetching report cases.'**
  String get connectionErrorWhileFetchingReportCases;

  /// No description provided for @oldPasswordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Old password is incorrect.'**
  String get oldPasswordIncorrect;

  /// No description provided for @invalidLoginCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid login credentials. Please check your email and password.'**
  String get invalidLoginCredentials;

  /// No description provided for @userNotFound.
  ///
  /// In en, this message translates to:
  /// **'User not found.'**
  String get userNotFound;

  /// No description provided for @incorrectPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password.'**
  String get incorrectPassword;

  /// No description provided for @accountDisabled.
  ///
  /// In en, this message translates to:
  /// **'Your account has been disabled. Please contact support.'**
  String get accountDisabled;

  /// No description provided for @tooManyFailedAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many failed login attempts. Please try again later.'**
  String get tooManyFailedAttempts;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please login again.'**
  String get sessionExpired;

  /// No description provided for @unauthorized.
  ///
  /// In en, this message translates to:
  /// **'You are not authorized to perform this action.'**
  String get unauthorized;

  /// No description provided for @forbidden.
  ///
  /// In en, this message translates to:
  /// **'Access forbidden.'**
  String get forbidden;

  /// No description provided for @notFound.
  ///
  /// In en, this message translates to:
  /// **'Resource not found.'**
  String get notFound;

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'Server error. Please try again later.'**
  String get serverError;

  /// No description provided for @badRequest.
  ///
  /// In en, this message translates to:
  /// **'Invalid request. Please check your input.'**
  String get badRequest;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackAgainToExit;

  /// No description provided for @exitApp.
  ///
  /// In en, this message translates to:
  /// **'Exit App'**
  String get exitApp;

  /// No description provided for @doYouWantToExitApp.
  ///
  /// In en, this message translates to:
  /// **'Do you want to exit the app?'**
  String get doYouWantToExitApp;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @listeningToYourThoughts.
  ///
  /// In en, this message translates to:
  /// **'Listening to your thoughts..'**
  String get listeningToYourThoughts;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @recording.
  ///
  /// In en, this message translates to:
  /// **'Recording...'**
  String get recording;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @processingAudio.
  ///
  /// In en, this message translates to:
  /// **'Processing audio...'**
  String get processingAudio;

  /// No description provided for @startSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Start speaking...'**
  String get startSpeaking;

  /// No description provided for @yourConversationWillAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Your conversation will appear here.'**
  String get yourConversationWillAppearHere;

  /// No description provided for @record.
  ///
  /// In en, this message translates to:
  /// **'Record.'**
  String get record;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @revisitAnytime.
  ///
  /// In en, this message translates to:
  /// **'Revisit anytime'**
  String get revisitAnytime;

  /// No description provided for @tapTheRecordButton.
  ///
  /// In en, this message translates to:
  /// **'Tap the record button to let the AI listen and help you understand the patient\'s condition in real time'**
  String get tapTheRecordButton;

  /// No description provided for @medicalReport.
  ///
  /// In en, this message translates to:
  /// **'Medical Report'**
  String get medicalReport;

  /// No description provided for @chiefComplaint.
  ///
  /// In en, this message translates to:
  /// **'Chief Complaint'**
  String get chiefComplaint;

  /// No description provided for @caseDetails.
  ///
  /// In en, this message translates to:
  /// **'Case Details'**
  String get caseDetails;

  /// No description provided for @medicalReportTab.
  ///
  /// In en, this message translates to:
  /// **'Medical Report'**
  String get medicalReportTab;

  /// No description provided for @audioTranscript.
  ///
  /// In en, this message translates to:
  /// **'Audio Transcript'**
  String get audioTranscript;

  /// No description provided for @sceneDetails.
  ///
  /// In en, this message translates to:
  /// **'Scene Details'**
  String get sceneDetails;

  /// No description provided for @idImage.
  ///
  /// In en, this message translates to:
  /// **'ID Image'**
  String get idImage;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// No description provided for @noIdImage.
  ///
  /// In en, this message translates to:
  /// **'No ID Image'**
  String get noIdImage;

  /// No description provided for @savingCase.
  ///
  /// In en, this message translates to:
  /// **'Saving case...'**
  String get savingCase;

  /// No description provided for @saveCase.
  ///
  /// In en, this message translates to:
  /// **'Save Case'**
  String get saveCase;

  /// No description provided for @noTranscriptsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No transcripts available.'**
  String get noTranscriptsAvailable;

  /// No description provided for @severityAndActions.
  ///
  /// In en, this message translates to:
  /// **'Severity & Actions'**
  String get severityAndActions;

  /// No description provided for @patientInformation.
  ///
  /// In en, this message translates to:
  /// **'Patient Information'**
  String get patientInformation;

  /// No description provided for @vitalSigns.
  ///
  /// In en, this message translates to:
  /// **'Vital Signs'**
  String get vitalSigns;

  /// No description provided for @examFindings.
  ///
  /// In en, this message translates to:
  /// **'Exam Findings'**
  String get examFindings;

  /// No description provided for @interventions.
  ///
  /// In en, this message translates to:
  /// **'Interventions'**
  String get interventions;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
