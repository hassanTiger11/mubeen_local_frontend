import '../l10n/app_localizations.dart';

/// Translates common error messages from English to Arabic
String translateErrorMessage(String message, AppLocalizations? loc) {
  if (loc == null) return message;
  final lower = message.toLowerCase();
  
  // National ID errors
  if (lower.contains('national id') && (lower.contains('already') || lower.contains('registered'))) {
    return loc.nationalIdAlreadyRegistered;
  }
  
  // Email errors
  if (lower.contains('email') && (lower.contains('already') || lower.contains('in use') || lower.contains('registered'))) {
    return loc.emailAlreadyInUse;
  }
  if (lower.contains('invalid email') || lower.contains('email is invalid')) {
    return loc.invalidEmail;
  }
  
  // Login/Authentication errors
  if (lower.contains('invalid login') || lower.contains('invalid login credentials') || 
      (lower.contains('login') && lower.contains('credentials'))) {
    return loc.invalidLoginCredentials;
  }
  if (lower.contains('user not found') || lower.contains('user does not exist')) {
    return loc.userNotFound;
  }
  if (lower.contains('account not found') || (lower.contains('account') && lower.contains('not found'))) {
    return loc.accountNotFound ?? loc.userNotFound;
  }
  if (lower.contains('incorrect password') || (lower.contains('password') && lower.contains('incorrect'))) {
    return loc.incorrectPassword;
  }
  if (lower.contains('account disabled') || lower.contains('account is disabled')) {
    return loc.accountDisabled;
  }
  if (lower.contains('too many') && (lower.contains('failed') || lower.contains('attempts'))) {
    return loc.tooManyFailedAttempts;
  }
  if (lower.contains('session expired') || lower.contains('session has expired')) {
    return loc.sessionExpired;
  }
  
  // Password errors
  if (lower.contains('invalid password') || lower.contains('password is invalid')) {
    return loc.invalidPassword;
  }
  if (lower.contains('password') && (lower.contains('short') || lower.contains('too short'))) {
    return loc.passwordTooShort;
  }
  if (lower.contains('old password') && lower.contains('incorrect')) {
    return loc.oldPasswordIncorrect ?? 'Old password is incorrect.';
  }
  if (lower.contains('passwords do not match') || (lower.contains('password') && lower.contains('match'))) {
    return loc.passwordsDoNotMatch ?? 'Passwords do not match.';
  }
  
  // OTP/Verification code errors
  if (lower.contains('invalid') && (lower.contains('otp') || lower.contains('verification code') || lower.contains('code'))) {
    return loc.invalidOtp ?? 'Invalid verification code. Please enter a valid 6-digit code.';
  }
  if (lower.contains('otp') || lower.contains('verification code')) {
    if (lower.contains('expired')) {
      return loc.otpExpired ?? 'Verification code has expired. Please request a new code.';
    }
    if (lower.contains('invalid') || lower.contains('incorrect')) {
      return loc.invalidOtp ?? 'Invalid verification code. Please enter a valid 6-digit code.';
    }
  }
  
  // Connection errors
  if (lower.contains('connection error')) {
    if (lower.contains('saving case')) {
      return loc.connectionErrorWhileSavingCase;
    }
    if (lower.contains('saving report case')) {
      return loc.connectionErrorWhileSavingReportCase;
    }
    if (lower.contains('uploading avatar')) {
      return loc.connectionErrorWhileUploadingAvatar;
    }
    if (lower.contains('fetching report cases')) {
      return loc.connectionErrorWhileFetchingReportCases;
    }
    return loc.connectionError;
  }
  
  // Empty response errors
  if (lower.contains('empty response')) {
    if (lower.contains('saving case')) {
      return loc.emptyResponseFromServerWhenSavingCase;
    }
    if (lower.contains('saving report case')) {
      return loc.emptyResponseFromServerWhileSavingReportCase;
    }
    if (lower.contains('updating avatar')) {
      return loc.emptyResponseFromServerWhileUpdatingAvatar;
    }
    if (lower.contains('fetching report cases')) {
      return loc.emptyResponseFromServerWhileFetchingReportCases;
    }
    return loc.emptyResponseFromServer;
  }
  
  // Unexpected response errors
  if (lower.contains('unexpected response')) {
    if (lower.contains('saving case')) {
      return loc.unexpectedResponseWhileSavingCase;
    }
    if (lower.contains('saving report case')) {
      return loc.unexpectedResponseWhileSavingReportCase;
    }
    if (lower.contains('updating avatar')) {
      return loc.unexpectedResponseWhileUpdatingAvatar;
    }
    if (lower.contains('fetching report cases')) {
      return loc.unexpectedResponseWhileFetchingReportCases;
    }
    return loc.unexpectedResponse;
  }
  
  // Other common errors
  if (lower.contains('unable to register')) {
    return loc.unableToRegister;
  }
  if (lower.contains('unable to sign in') || lower.contains('login failed')) {
    return loc.loginFailed;
  }
  if (lower.contains('invalid response format')) {
    return loc.invalidResponseFormat;
  }
  if (lower.contains('unable to fetch profile')) {
    return loc.unableToFetchProfile;
  }
  if (lower.contains('unable to save case')) {
    return loc.unableToSaveCase;
  }
  if (lower.contains('unable to save report case')) {
    return loc.unableToSaveReportCase;
  }
  if (lower.contains('unable to update password')) {
    return loc.unableToUpdatePassword;
  }
  if (lower.contains('unable to update avatar')) {
    return loc.unableToUpdateAvatar;
  }
  if (lower.contains('unable to fetch report cases')) {
    return loc.unableToFetchReportCases;
  }
  
  // HTTP status code errors
  if (lower.contains('unauthorized') || lower.contains('not authorized')) {
    return loc.unauthorized;
  }
  if (lower.contains('forbidden') || lower.contains('access forbidden')) {
    return loc.forbidden;
  }
  if (lower.contains('not found') || lower.contains('resource not found')) {
    return loc.notFound;
  }
  if (lower.contains('server error') || lower.contains('internal server error') || 
      lower.contains('500')) {
    return loc.serverError;
  }
  if (lower.contains('bad request') || lower.contains('invalid request') || 
      lower.contains('400')) {
    return loc.badRequest;
  }
  
  // Return original message if no translation found
  return message;
}

