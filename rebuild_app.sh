#!/bin/bash
# Script to rebuild the Flutter app after adding Google Maps API key

echo "Cleaning Flutter project..."
cd /home/frappe/musaf_flutter_app
flutter clean

echo "Getting dependencies..."
flutter pub get

echo "Building APK..."
flutter build apk

echo "Done! If you want to run the app, use: flutter run"

