// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مبين';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get userName => 'اسم المستخدم';

  @override
  String get nationalId => 'الهوية الوطنية';

  @override
  String get phoneNumber => 'رقم الهاتف';

  @override
  String get rememberMe => 'تذكرني';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get forgotPasswordTitle => 'نسيت كلمة المرور';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signUp => 'إنشاء حساب';

  @override
  String alreadyHaveAccount(String signIn) {
    return 'لديك حساب بالفعل؟ $signIn';
  }

  @override
  String dontHaveAccount(String signUp) {
    return 'ليس لديك حساب؟ $signUp';
  }

  @override
  String get pleaseEnterEmail => 'يرجى إدخال بريدك الإلكتروني';

  @override
  String get pleaseEnterPassword => 'يرجى إدخال كلمة المرور';

  @override
  String get pleaseEnterUserName => 'يرجى إدخال اسم المستخدم';

  @override
  String get pleaseEnterFullName => 'يرجى إدخال الاسم الكامل';

  @override
  String get pleaseEnterId => 'يرجى إدخال الهوية';

  @override
  String welcome(String name) {
    return 'مرحباً $name';
  }

  @override
  String get settings => 'الإعدادات';

  @override
  String get chooseFromGallery => 'اختر من المعرض';

  @override
  String get takeAPhoto => 'التقاط صورة';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get personalInformation => 'المعلومات الشخصية';

  @override
  String get securityPreferences => 'تفضيلات الأمان';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get age => 'العمر';

  @override
  String get medicalId => 'الرقم الطبي';

  @override
  String get language => 'اللغة';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get cancel => 'إلغاء';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get oldPassword => 'كلمة المرور القديمة';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get confirmNewPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get passwordUpdatedSuccessfully => 'تم تحديث كلمة المرور بنجاح.';

  @override
  String get youAreNotLoggedIn => 'لم يتم تسجيل الدخول.';

  @override
  String get failedToLoadProfile => 'فشل تحميل الملف الشخصي.';

  @override
  String get failedToSaveChanges => 'فشل حفظ التغييرات.';

  @override
  String get failedToUpdatePassword => 'فشل تحديث كلمة المرور.';

  @override
  String get failedToUpdateAvatar => 'فشل تحديث الصورة الشخصية.';

  @override
  String get reportCase => 'الإبلاغ عن حالة';

  @override
  String get reportCaseWithoutLogin => 'الإبلاغ عن حالة بدون تسجيل دخول';

  @override
  String get addLocation => 'إضافة موقع';

  @override
  String get supportOthersWithCaseLocation => 'ساعد الآخرين بموقع الحالة';

  @override
  String get floor => 'الطابق';

  @override
  String get enterFloor => 'أدخل رقم الطابق';

  @override
  String get caseType => 'نوع الحالة';

  @override
  String get selectCaseType => 'اختر نوع الحالة';

  @override
  String get caseSeverity => 'شدة الحالة';

  @override
  String get selectCaseSeverity => 'اختر شدة الحالة';

  @override
  String get reporterName => 'اسم المبلغ';

  @override
  String get reporterPhoneNumber => 'رقم هاتف المبلغ';

  @override
  String get pleaseEnterReporterName => 'يرجى إدخال اسم المبلغ';

  @override
  String get pleaseEnterReporterPhone => 'يرجى إدخال رقم هاتف المبلغ';

  @override
  String get description => 'الوصف';

  @override
  String get describeTheSituation => 'اوصف الموقف';

  @override
  String get report => 'إبلاغ';

  @override
  String get location => 'الموقع';

  @override
  String get currentLocation => 'موقعي الحالي';

  @override
  String get pinOnMap => 'تحديد موقع على الخريطة';

  @override
  String get history => 'السجل';

  @override
  String get searchCase => 'البحث عن حالة';

  @override
  String get registeredCases => 'حالتي المسجلة';

  @override
  String get reportedCases => 'حالتي المبلغ عنها';

  @override
  String get justNow => 'الآن';

  @override
  String minutesAgo(int count) {
    return 'منذ $count دقيقة';
  }

  @override
  String hoursAgo(int count) {
    return 'منذ $count ساعة';
  }

  @override
  String daysAgo(int count) {
    return 'منذ $count يوم';
  }

  @override
  String get failedToLoadCases => 'فشل تحميل الحالات.';

  @override
  String get registerCase => 'تسجيل حالة';

  @override
  String get reportSentSuccessfully => 'تم الإرسال بنجاح';

  @override
  String get home => 'الرئيسية';

  @override
  String get search => 'بحث';

  @override
  String get cases => 'سجلي';

  @override
  String get pleaseEnterPhoneNumber => 'يرجى إدخال رقم الهاتف';

  @override
  String get accountType => 'نوع الحساب';

  @override
  String get pleaseSelectAccountType => 'يرجى اختيار نوع الحساب';

  @override
  String get rapidCare => 'رعاية سريعة';

  @override
  String get paramedic => 'مسعف';

  @override
  String get rapidAlertsForTeamResponse => 'تنبيهات سريعة لاستجابة الفريق';

  @override
  String get recordAndTrackCase => 'تسجيل وتتبع الحالات المبلغ عنها';

  @override
  String get noCasesFound => 'لم يتم العثور على حالات';

  @override
  String get minute => 'دقيقة';

  @override
  String get minutes => 'دقائق';

  @override
  String get hour => 'ساعة';

  @override
  String get hours => 'ساعات';

  @override
  String get day => 'يوم';

  @override
  String get days => 'أيام';

  @override
  String get ago => 'منذ';

  @override
  String get pleaseEnterDescription => 'يرجى إدخال الوصف.';

  @override
  String get pleaseEnterLocation => 'يرجى اختيار الموقع.';

  @override
  String get pleaseEnterFloor => 'يرجى إدخال رقم الطابق.';

  @override
  String get failedToSaveReportCase =>
      'فشل حفظ تقرير الحالة. يرجى المحاولة مرة أخرى.';

  @override
  String get locationServicesDisabled => 'خدمات الموقع معطلة.';

  @override
  String get locationPermissionsDenied => 'تم رفض أذونات الموقع.';

  @override
  String get locationPermissionsPermanentlyDenied =>
      'تم رفض أذونات الموقع بشكل دائم.';

  @override
  String get errorGettingLocation => 'خطأ في الحصول على الموقع';

  @override
  String get clientNotInitialized => 'لم يتم تهيئة العميل.';

  @override
  String get failedToLoadCasesCheckConnection =>
      'فشل تحميل الحالات. يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى.';

  @override
  String get couldNotOpenGoogleMaps => 'تعذر فتح خرائط Google';

  @override
  String get connectionError =>
      'خطأ في الاتصال. يرجى التحقق من اتصالك بالإنترنت.';

  @override
  String get unableToUpdateProfile => 'تعذر تحديث الملف الشخصي.';

  @override
  String get emptyResponseFromServer => 'استجابة فارغة من الخادم.';

  @override
  String get unexpectedResponse => 'استجابة غير متوقعة من الخادم.';

  @override
  String get locationNotAvailable => 'الموقع غير متاح';

  @override
  String get useYourCurrentGpsLocation => 'استخدم موقع GPS الحالي';

  @override
  String get tapOnMapToSelectLocation => 'اضغط على الخريطة لتحديد موقع';

  @override
  String get nationalIdAlreadyRegistered => 'هذه الهوية الوطنية مسجلة بالفعل.';

  @override
  String get emailAlreadyRegistered => 'هذا البريد الإلكتروني مسجل بالفعل.';

  @override
  String get emailAlreadyInUse => 'هذا البريد الإلكتروني مستخدم بالفعل.';

  @override
  String get invalidEmail => 'عنوان بريد إلكتروني غير صحيح.';

  @override
  String get invalidPhoneNumber => 'رقم الجوال يجب أن يكون 9 أرقام.';

  @override
  String get invalidReporterPhoneNumber =>
      'رقم جوال المبلغ يجب أن يكون 10 أرقام.';

  @override
  String get invalidPassword => 'كلمة مرور غير صحيحة.';

  @override
  String get passwordTooShort => 'كلمة المرور قصيرة جداً.';

  @override
  String get unableToRegister => 'تعذر التسجيل. يرجى المحاولة مرة أخرى.';

  @override
  String get unableToSignIn => 'تعذر تسجيل الدخول. يرجى المحاولة مرة أخرى.';

  @override
  String get invalidResponseFormat => 'تنسيق استجابة غير صحيح من الخادم.';

  @override
  String get loginFailed => 'فشل تسجيل الدخول. يرجى المحاولة مرة أخرى.';

  @override
  String get unableToFetchProfile => 'تعذر جلب الملف الشخصي.';

  @override
  String get unableToSaveCase => 'تعذر حفظ الحالة.';

  @override
  String get unableToSaveReportCase => 'تعذر حفظ تقرير الحالة.';

  @override
  String get unableToUpdatePassword => 'تعذر تحديث كلمة المرور.';

  @override
  String get unableToUpdateAvatar => 'تعذر تحديث الصورة الشخصية.';

  @override
  String get unableToFetchReportCases => 'تعذر جلب تقارير الحالات.';

  @override
  String get emptyResponseFromServerWhenSavingCase =>
      'استجابة فارغة من الخادم عند حفظ الحالة.';

  @override
  String get emptyResponseFromServerWhileSavingReportCase =>
      'استجابة فارغة من الخادم عند حفظ تقرير الحالة.';

  @override
  String get emptyResponseFromServerWhileUpdatingAvatar =>
      'استجابة فارغة من الخادم عند تحديث الصورة الشخصية.';

  @override
  String get emptyResponseFromServerWhileFetchingReportCases =>
      'استجابة فارغة من الخادم عند جلب تقارير الحالات.';

  @override
  String get unexpectedResponseWhileSavingCase =>
      'استجابة غير متوقعة عند حفظ الحالة.';

  @override
  String get unexpectedResponseWhileSavingReportCase =>
      'استجابة غير متوقعة عند حفظ تقرير الحالة.';

  @override
  String get unexpectedResponseWhileUpdatingAvatar =>
      'استجابة غير متوقعة عند تحديث الصورة الشخصية.';

  @override
  String get unexpectedResponseWhileFetchingReportCases =>
      'استجابة غير متوقعة عند جلب تقارير الحالات.';

  @override
  String get connectionErrorWhileSavingCase => 'خطأ في الاتصال عند حفظ الحالة.';

  @override
  String get connectionErrorWhileSavingReportCase =>
      'خطأ في الاتصال عند حفظ تقرير الحالة.';

  @override
  String get connectionErrorWhileUploadingAvatar =>
      'خطأ في الاتصال عند رفع الصورة الشخصية.';

  @override
  String get connectionErrorWhileFetchingReportCases =>
      'خطأ في الاتصال عند جلب تقارير الحالات.';

  @override
  String get oldPasswordIncorrect => 'كلمة المرور القديمة غير صحيحة.';

  @override
  String get invalidLoginCredentials =>
      'بيانات تسجيل الدخول غير صحيحة. يرجى التحقق من بريدك الإلكتروني وكلمة المرور.';

  @override
  String get userNotFound => 'المستخدم غير موجود.';

  @override
  String get accountNotFound =>
      'الحساب غير موجود. يرجى التحقق من عنوان بريدك الإلكتروني.';

  @override
  String get incorrectPassword => 'كلمة المرور غير صحيحة.';

  @override
  String get accountDisabled => 'تم تعطيل حسابك. يرجى الاتصال بالدعم.';

  @override
  String get tooManyFailedAttempts =>
      'عدد كبير جداً من محاولات تسجيل الدخول الفاشلة. يرجى المحاولة لاحقاً.';

  @override
  String get sessionExpired =>
      'انتهت صلاحية جلستك. يرجى تسجيل الدخول مرة أخرى.';

  @override
  String get unauthorized => 'غير مصرح لك بتنفيذ هذا الإجراء.';

  @override
  String get forbidden => 'الوصول ممنوع.';

  @override
  String get notFound => 'المورد غير موجود.';

  @override
  String get serverError => 'خطأ في الخادم. يرجى المحاولة لاحقاً.';

  @override
  String get badRequest => 'طلب غير صحيح. يرجى التحقق من المدخلات.';

  @override
  String get pressBackAgainToExit => 'اضغط مرة أخرى للخروج';

  @override
  String get exitApp => 'خروج من التطبيق';

  @override
  String get doYouWantToExitApp => 'هل تريد الخروج من التطبيق؟';

  @override
  String get yes => 'نعم';

  @override
  String get no => 'لا';

  @override
  String get listeningToYourThoughts => 'نستمع لأفكارك..';

  @override
  String get paused => 'متوقف';

  @override
  String get recording => 'جاري التسجيل...';

  @override
  String get pause => 'إيقاف مؤقت';

  @override
  String get resume => 'استئناف';

  @override
  String get stop => 'إيقاف';

  @override
  String get processingAudio => 'جاري معالجة الصوت...';

  @override
  String get startSpeaking => 'ابدأ بالحديث...';

  @override
  String get yourConversationWillAppearHere => 'ستظهر محادثتك هنا.';

  @override
  String get record => 'سجل.';

  @override
  String get save => 'احفظ';

  @override
  String get revisitAnytime => 'ارجع في أي وقت';

  @override
  String get tapTheRecordButton =>
      'اضغط على زر التسجيل للسماح للذكاء الاصطناعي بالاستماع ومساعدتك على فهم حالة المريض في الوقت الفعلي';

  @override
  String get medicalReport => 'التقرير الطبي';

  @override
  String get chiefComplaint => 'الشكوى الرئيسية';

  @override
  String get caseDetails => 'تفاصيل الحالة';

  @override
  String get medicalReportTab => 'التقرير الطبي';

  @override
  String get audioTranscript => 'نسخة المحادثة الصوتية';

  @override
  String get sceneDetails => 'تفاصيل المشهد';

  @override
  String get idImage => 'صورة الهوية';

  @override
  String get takePhoto => 'التقاط صورة';

  @override
  String get noIdImage => 'لا توجد صورة هوية';

  @override
  String get savingCase => 'جاري الحفظ...';

  @override
  String get saveCase => 'حفظ الحالة';

  @override
  String get noTranscriptsAvailable => 'لا توجد نسخ محادثة متاحة.';

  @override
  String get severityAndActions => 'الشدة والإجراءات';

  @override
  String get patientInformation => 'معلومات المريض';

  @override
  String get vitalSigns => 'العلامات الحيوية';

  @override
  String get examFindings => 'نتائج الفحص';

  @override
  String get interventions => 'التدخلات';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountConfirmation =>
      'هل أنت متأكد من حذف حسابك؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get deleteAccountWarning => 'سيتم حذف جميع بياناتك بشكل دائم.';

  @override
  String get confirmDelete => 'تأكيد الحذف';

  @override
  String get accountDeletedSuccessfully => 'تم حذف حسابك بنجاح';

  @override
  String get failedToDeleteAccount => 'فشل حذف الحساب. يرجى المحاولة مرة أخرى.';

  @override
  String get accountCreatedSuccessfully =>
      'تم إنشاء الحساب بنجاح. يرجى تسجيل الدخول.';

  @override
  String get forgotPasswordInstructions =>
      'أدخل عنوان بريدك الإلكتروني وسنرسل لك رمز التحقق.';

  @override
  String get passwordResetEmailSent =>
      'تم إرسال بريد إعادة تعيين كلمة المرور. يرجى التحقق من صندوق الوارد.';

  @override
  String get confirm => 'تأكيد';

  @override
  String get confirmAcceptCase => 'تأكيد قبول الحالة';

  @override
  String get confirmCancelAcceptCase => 'تأكيد إلغاء قبول الحالة';

  @override
  String get cancelAcceptCaseMessage => 'هل تريد إلغاء قبول الحالة؟';

  @override
  String get draftStatus => 'مسودة';

  @override
  String get completedStatus => 'مكتملة';

  @override
  String get backToLogin => 'العودة لتسجيل الدخول';

  @override
  String get unableToSendPasswordReset =>
      'تعذر إرسال رمز إعادة تعيين كلمة المرور. يرجى المحاولة مرة أخرى.';

  @override
  String get sendCode => 'إرسال الرمز';

  @override
  String get verificationCode => 'رمز التحقق';

  @override
  String get enterOtp => 'أدخل الرمز المكون من 6 أرقام';

  @override
  String get enterOtpInstructions =>
      'أدخل الرمز المكون من 6 أرقام المرسل إلى بريدك الإلكتروني.';

  @override
  String get pleaseEnterOtp => 'يرجى إدخال رمز التحقق';

  @override
  String get invalidOtp =>
      'رمز التحقق غير صحيح. يرجى إدخال رمز صحيح مكون من 6 أرقام.';

  @override
  String get otpExpired => 'انتهت صلاحية رمز التحقق. يرجى طلب رمز جديد.';

  @override
  String get verify => 'التحقق';

  @override
  String get enterNewPasswordInstructions => 'أدخل كلمة المرور الجديدة.';

  @override
  String get resetPassword => 'إعادة تعيين كلمة المرور';

  @override
  String get passwordsDoNotMatch => 'كلمات المرور غير متطابقة.';

  @override
  String get passwordResetSuccessfully =>
      'تم إعادة تعيين كلمة المرور بنجاح. يرجى تسجيل الدخول بكلمة المرور الجديدة.';

  @override
  String get unableToResetPassword =>
      'تعذر إعادة تعيين كلمة المرور. يرجى المحاولة مرة أخرى.';

  @override
  String get back => 'رجوع';

  @override
  String get date => 'التاريخ';

  @override
  String get time => 'الوقت';

  @override
  String get callerPhone => 'رقم المتصل';

  @override
  String get caseCode => 'رقم الحالة';

  @override
  String get mechanism => 'آلية الإصابة';

  @override
  String get severity => 'شدة الحالة';

  @override
  String get recommendation => 'التوصية';

  @override
  String get reasoning => 'المبررات';

  @override
  String get name => 'الاسم';

  @override
  String get gender => 'الجنس';

  @override
  String get nationality => 'الجنسية';

  @override
  String get id => 'الهوية';

  @override
  String get onset => 'بداية الشكوى';

  @override
  String get duration => 'المدة';

  @override
  String get associatedSymptoms => 'الأعراض المصاحبة';

  @override
  String get allergies => 'الحساسية';

  @override
  String get medications => 'الأدوية';

  @override
  String get pastHistory => 'التاريخ المرضي';

  @override
  String get lastMeal => 'آخر وجبة';

  @override
  String get events => 'الأحداث';

  @override
  String get bloodPressure => 'ضغط الدم (انقباضي/انبساطي)';

  @override
  String get heartRate => 'معدل النبض';

  @override
  String get respiratoryRate => 'معدل التنفس';

  @override
  String get spo2 => 'نسبة الأكسجين';

  @override
  String get temperature => 'درجة الحرارة';

  @override
  String get gcs => 'مقياس غلاسكو (GCS)';

  @override
  String get painScore => 'شدة الألم (0-10)';

  @override
  String get generatingReport => 'جاري إنشاء التقرير...';

  @override
  String get caseSavedSuccessfully => 'تم حفظ الحالة بنجاح';

  @override
  String get establishingConnection => 'جاري إنشاء الاتصال...';

  @override
  String get continueToFields => 'متابعة';

  @override
  String get betaVersion => 'نسخة تجريبية';

  @override
  String get paramedicLanguage => 'لغة المسعف';

  @override
  String get patientLanguage => 'لغة المصاب';

  @override
  String get selectPatientLanguage => 'اختر لغة المصاب';

  @override
  String get pleaseSelectLanguages => 'يرجى اختيار اللغتين';

  @override
  String get autoDetect => 'كشف تلقائي';

  @override
  String get passwordRequirements =>
      'يجب أن تكون كلمة المرور 6 أحرف على الأقل وتحتوي على A-Z, a-z, 0-9 ورموز';
}
