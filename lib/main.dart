import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/app_localizations.dart';
import 'screens/splash_screen.dart';

const String _kLanguageKey = 'app_language';

final GlobalKey<_MyAppState> _appStateKey = GlobalKey<_MyAppState>();

void main() {
  runApp(MyApp(key: _appStateKey));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale _locale = const Locale('en');

  _MyAppState() : super();

  @override
  void initState() {
    super.initState();
    _loadLanguage();
}

  Future<void> _loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString(_kLanguageKey) ?? 'en';
      if (mounted) {
        setState(() {
          _locale = Locale(languageCode);
        });
      }
    } catch (e) {
      // Fallback to default locale on error
      if (mounted) {
        setState(() {
          _locale = const Locale('en');
        });
      }
    }
  }

  Future<void> changeLanguage(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLanguageKey, locale.languageCode);
    setState(() {
      _locale = locale;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mubeen',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      builder: (context, child) {
        // إظهار شريط يوضح أن النسخة تجريبية في أعلى التطبيق
        final appChild = child ?? const SizedBox.shrink();
        // Safely get localization, with fallback if not available
        String bannerMessage = 'Beta version';
        try {
          final loc = AppLocalizations.of(context);
          if (loc != null) {
            bannerMessage = loc.betaVersion;
          }
        } catch (e) {
          // Localizations not available yet, use default
        }
        return Banner(
          message: bannerMessage,
          location: BannerLocation.topStart,
          color: Colors.redAccent,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 10,
          ),
          child: appChild,
        );
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        colorScheme: ColorScheme.light(
          primary: Colors.black,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: Colors.black,
          background: Colors.white,
          onBackground: Colors.black,
          secondary: Colors.black87,
          onSecondary: Colors.white,
        ),
        useMaterial3: true,
        //fontFamily: 'Roboto',
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(color: Colors.black),
          displayMedium: TextStyle(color: Colors.black),
          displaySmall: TextStyle(color: Colors.black),
          headlineLarge: TextStyle(color: Colors.black),
          headlineMedium: TextStyle(color: Colors.black),
          headlineSmall: TextStyle(color: Colors.black),
          titleLarge: TextStyle(color: Colors.black),
          titleMedium: TextStyle(color: Colors.black),
          titleSmall: TextStyle(color: Colors.black),
          bodyLarge: TextStyle(color: Colors.black),
          bodyMedium: TextStyle(color: Colors.black),
          bodySmall: TextStyle(color: Colors.black),
          labelLarge: TextStyle(color: Colors.black),
          labelMedium: TextStyle(color: Colors.black),
          labelSmall: TextStyle(color: Colors.black),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

Future<void> changeAppLanguage(Locale locale) async {
  final appState = _appStateKey.currentState;
  if (appState != null) {
    await appState.changeLanguage(locale);
  }
}
