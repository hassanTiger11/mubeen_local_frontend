/**
 * @Screen Purpose:
 *   Initial splash screen that appears when the app launches. Checks for existing authentication
 *   token, validates it with the server, and navigates to either the main screen (if authenticated)
 *   or the login screen (if not authenticated or token is invalid).
 * 
 * @Called by:
 *   - main.dart (app entry point)
 * 
 * @Calls:
 *   - LoginScreen: When user is not authenticated or token validation fails
 *   - MainScreen: When user is authenticated and token is valid
 * 
 * @Important Functionalities:
 *   - Displays app logo with fade-in animation
 *   - Checks SharedPreferences for stored authentication token
 *   - Validates token by calling fetchProfile() API
 *   - Handles token expiration and invalid tokens gracefully
 *   - Clears invalid tokens from storage
 *   - 3-second delay before navigation decision
 */
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/frappe_client.dart';
import 'main_screen.dart';
import 'login_screen.dart';
import '../config/app_config.dart';
const String _kAuthTokenKey = 'musaf_auth_token';
const String _kUserDataKey = 'musaf_user_data';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _showLogo = false;

  @override
  void initState() {
    super.initState();
    _showLogoAfterDelay();
    _decideNext();
  }

  Future<void> _showLogoAfterDelay() async {
    // Wait for the gradient to load first
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      setState(() {
        _showLogo = true;
      });
    }
  }

  Future<void> _decideNext() async {
    await Future.delayed(const Duration(seconds: 3));
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kAuthTokenKey);
    final userJson = prefs.getString(_kUserDataKey);

    if (!mounted) return;

    // If no token, go to login
    if (token == null || token.isEmpty) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    // Verify token validity by trying to fetch user profile
    try {
      final client = FrappeClient(baseUrl: AppConfig.frappeBaseUrl)..setAuthToken(token);
      
      if (userJson != null && userJson.isNotEmpty) {
        try {
          final decoded = jsonDecode(userJson);
          if (decoded is Map<String, dynamic>) {
            client.setCurrentUser(decoded);
          }
        } catch (_) {
          // Ignore JSON decode errors
        }
      }

      // Try to fetch profile to verify token
      await client.fetchProfile();
      
      // Token is valid, proceed to main screen
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    } catch (e) {
      // Token is invalid or expired, clear it and go to login
      await prefs.remove(_kAuthTokenKey);
      await prefs.remove(_kUserDataKey);
      
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: Center(
          child: AnimatedOpacity(
            opacity: _showLogo ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 500),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    height: 120,
                    width: 120,
                    child: Image.asset(
                      'assets/icon.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

