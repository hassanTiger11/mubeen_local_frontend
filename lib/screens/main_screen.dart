/**
 * @Screen Purpose:
 *   Main navigation hub of the application with bottom navigation bar. Manages three primary tabs:
 *   Home, Cases (History), and Settings. Handles back button behavior with double-tap to exit.
 * 
 * @Called by:
 *   - SplashScreen: After successful authentication
 *   - LoginScreen: After successful login
 * 
 * @Calls:
 *   - HomeContentScreen: Default tab (index 0) - displays home content with action cards
 *   - HistoryScreenContent: Cases tab (index 1) - displays case history
 *   - SettingsScreenContent: Settings tab (index 2) - displays user settings
 * 
 * @Important Functionalities:
 *   - Bottom navigation bar with three tabs (Home, Cases, Settings)
 *   - Double-tap back button to exit app confirmation
 *   - Tab state management
 *   - Safe area handling for different device sizes
 *   - Extend body to allow content behind navigation bar
 */
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import 'home_content_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  DateTime? _lastBackPressTime;

  Future<bool> _onWillPop() async {
    final now = DateTime.now();
    final loc = AppLocalizations.of(context);
    
    if (_lastBackPressTime == null || 
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc?.pressBackAgainToExit ?? 'Press back again to exit'),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.grey[700],
        ),
      );
      return false;
    }
    
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(loc?.exitApp ?? 'Exit App'),
          content: Text(loc?.doYouWantToExitApp ?? 'Do you want to exit the app?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(loc?.no ?? 'No'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(loc?.yes ?? 'Yes'),
            ),
          ],
        );
      },
    );
    
    if (shouldExit == true) {
      SystemNavigator.pop();
      return true;
    }
    
    return false;
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _getCurrentScreen() {
    switch (_selectedIndex) {
      case 0:
        return const HomeContentScreen();
      case 1:
        return const HistoryScreenContent();
      case 2:
        return const SettingsScreenContent();
      default:
        return const HomeContentScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (!didPop) {
          await _onWillPop();
        }
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
          ),
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: _getCurrentScreen(),
                ),
                // Fixed Bottom Navigation Bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 20,
                        offset: const Offset(0, -5),
                        spreadRadius: 0,
                      ),
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.only(bottom: 8, top: 8),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildNavItem(Icons.home, loc?.home ?? 'Home', 0),
                        _buildNavItem(Icons.list_alt, loc?.cases ?? 'Cases', 1),
                        _buildNavItem(Icons.settings, loc?.settings ?? 'Settings', 2),
                      ],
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

  Widget _buildNavItem(IconData icon, String label, int index) {
    final bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? Colors.black : Colors.grey[600],
            size: isSelected ? 26 : 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.black : Colors.grey[600],
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

