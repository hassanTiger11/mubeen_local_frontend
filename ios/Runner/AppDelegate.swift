import Flutter
import UIKit
import AVFoundation
import Foundation

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    print("🚀 AppDelegate.application called - App is starting")
    
    // Pre-initialize UserDefaults to ensure it's ready before plugin registration
    // Note: We've migrated from shared_preferences to get_storage (Pure Dart), so this is no longer needed
    // but kept for any other plugins that might need UserDefaults
    print("🔧 Pre-initializing UserDefaults...")
    _ = UserDefaults.standard
    UserDefaults.standard.synchronize()
    print("✅ UserDefaults initialized")
    
    // Register plugins SYNCHRONOUSLY before Flutter starts
    // This ensures plugins are available when Dart code runs
    print("📦 Registering Flutter plugins via GeneratedPluginRegistrant...")
    GeneratedPluginRegistrant.register(with: self)
    print("✅ All Flutter plugins registered successfully")
    
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}