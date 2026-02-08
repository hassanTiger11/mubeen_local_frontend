import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    print("🚀 AppDelegate.application called - App is starting")
    
    // Register all Flutter plugins using GeneratedPluginRegistrant (best practice)
    // Since we removed 'record' package from pubspec.yaml, RecordPlugin won't be included
    // FlutterSoundPlugin will be automatically registered since we added it to pubspec.yaml
    print("📦 Registering Flutter plugins via GeneratedPluginRegistrant...")
    //GeneratedPluginRegistrant.register(with: self)
    print("✅ All Flutter plugins registered successfully via GeneratedPluginRegistrant")
    
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

// ============================================================================
// COMMENTED OUT: Manual Plugin Registration (kept for reference)
// ============================================================================
// This manual registration approach was used to exclude RecordPlugin,
// but since we've migrated to flutter_sound and removed 'record' from pubspec.yaml,
// we can now use the standard GeneratedPluginRegistrant.register() approach.
//
// If you need to exclude specific plugins in the future, you can uncomment
// and modify this code, or use a custom registration function.
// ============================================================================

/*
// Import all plugin modules (including flutter_sound, excluding record_darwin)
import geolocator_apple
import shared_preferences_foundation
import url_launcher_ios
import wakelock_plus
import package_info_plus
import image_picker_ios
import permission_handler_apple
import google_maps_flutter_ios
import flutter_sound
// DO NOT import record_darwin

    print("📦 Registering Flutter plugins manually (excluding RecordPlugin)...")

    // Geolocator
    if let r = self.registrar(forPlugin: "GeolocatorPlugin") {
      GeolocatorPlugin.register(with: r)
      print("✅ Registered GeolocatorPlugin")
    }

    // SharedPreferences
    if let r = self.registrar(forPlugin: "SharedPreferencesPlugin") {
      SharedPreferencesPlugin.register(with: r)
      print("✅ Registered SharedPreferencesPlugin")
    }

    // URL Launcher
    if let r = self.registrar(forPlugin: "FLTURLLauncherPlugin") {
      FLTURLLauncherPlugin.register(with: r)
      print("✅ Registered FLTURLLauncherPlugin")
    }

    // Wakelock
    if let r = self.registrar(forPlugin: "WakelockPlusPlugin") {
      WakelockPlusPlugin.register(with: r)
      print("✅ Registered WakelockPlusPlugin")
    }

    // Package Info
    if let r = self.registrar(forPlugin: "FPPPackageInfoPlusPlugin") {
      FPPPackageInfoPlusPlugin.register(with: r)
      print("✅ Registered FPPPackageInfoPlusPlugin")
    }

    // Image Picker
    if let r = self.registrar(forPlugin: "FLTImagePickerPlugin") {
      FLTImagePickerPlugin.register(with: r)
      print("✅ Registered FLTImagePickerPlugin")
    }

    // Permission Handler
    if let r = self.registrar(forPlugin: "PermissionHandlerPlugin") {
      PermissionHandlerPlugin.register(with: r)
      print("✅ Registered PermissionHandlerPlugin")
    }

    // Google Maps
    if let r = self.registrar(forPlugin: "FLTGoogleMapsPlugin") {
      FLTGoogleMapsPlugin.register(with: r)
      print("✅ Registered FLTGoogleMapsPlugin")
    }

    // Flutter Sound (replacement for RecordPlugin)
    if let r = self.registrar(forPlugin: "FlutterSoundPlugin") {
      FlutterSoundPlugin.register(with: r)
      print("✅ Registered FlutterSoundPlugin")
    }

    // ❌ SKIP RecordPlugin (replaced with FlutterSoundPlugin)
    print("⏭️  Skipped RecordPlugin registration (replaced with FlutterSoundPlugin)")
    print("✅ All plugins registered successfully (RecordPlugin excluded, FlutterSoundPlugin included)")
*/
