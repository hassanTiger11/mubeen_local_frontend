import Flutter
import UIKit
// import GoogleMaps  // Commented out - will be initialized lazily when needed

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Log that we reached AppDelegate
    print("🚀 AppDelegate.application called - App is starting")
    
    // Register Flutter plugins with comprehensive error handling
    // This will register all plugins including RecordPlugin
    // If RecordPlugin crashes during registration, the crash log will show it
    print("📦 Registering Flutter plugins via GeneratedPluginRegistrant...")
    
    do {
      GeneratedPluginRegistrant.register(with: self)
      print("✅ All Flutter plugins registered successfully via GeneratedPluginRegistrant")
    } catch {
      print("❌ ERROR: Failed to register Flutter plugins: \(error)")
      print("⚠️ Error details: \(error.localizedDescription)")
      // Continue anyway - some plugins might still work
      // The crash log will show which specific plugin failed
    }
    
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    print("✅ AppDelegate.application returning: \(result)")
    return result
  }
}
