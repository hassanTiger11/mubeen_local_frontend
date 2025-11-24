import 'dart:ui';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'register_case_recording_screen.dart';
// No longer need to import home_screen
import 'history_screen.dart';
import 'settings_screen.dart';

class RegisterCaseStartScreen extends StatefulWidget {
  final String? description;
  final String? reportCase;
  
  const RegisterCaseStartScreen({super.key, this.description, this.reportCase});

  @override
  State<RegisterCaseStartScreen> createState() => _RegisterCaseStartScreenState();
}

class _RegisterCaseStartScreenState extends State<RegisterCaseStartScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFF8EC9E4)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Title
              Padding(
                padding: const EdgeInsets.only(top: 78, left: 24, right: 24),
                child: Center(
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                      ),
                      children: [
                        TextSpan(
                          text: '${loc?.record ?? 'Record.'} ',
                          style: const TextStyle(color: Colors.black87),
                        ),
                        TextSpan(
                          text: '${loc?.save ?? 'Save'} ',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        TextSpan(
                          text: loc?.revisitAnytime ?? 'Revisit anytime',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Description
              if (widget.description != null && widget.description!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 32, left: 24, right: 24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Text(
                      widget.description!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 40),
              // Recording Card
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(17),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 34.4, sigmaY: 34.4),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(40),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withOpacity(0.6),
                                Colors.white.withOpacity(0.0),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Microphone Button
                          GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => RegisterCaseRecordingScreen(
                                    reportCase: widget.reportCase,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: const Color(0xFF8EC9E4),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF8EC9E4).withOpacity(0.3),
                                    blurRadius: 20,
                                    spreadRadius: 5,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.mic,
                                color: Colors.white,
                                size: 60,
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Instruction Text
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Text(
                              loc?.tapTheRecordButton ?? 'Tap the record button to let the AI listen and help you understand the patient\'s condition in real time',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black87,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

