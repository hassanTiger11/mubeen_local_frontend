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
    
    // Register Flutter plugins with error handling
    // Note: This provides defense in depth. The primary fix is lazy initialization
    // of AudioRecorder in Dart code, which prevents the plugin from accessing
    // audio resources during registration.
    do {
      print("📦 Registering Flutter plugins...")
      GeneratedPluginRegistrant.register(with: self)
      print("✅ Flutter plugins registered successfully")
    } catch {
      print("❌ ERROR registering Flutter plugins: \(error)")
      print("⚠️ Continuing app launch - some plugins may not work")
      // Continue anyway - some plugins might still work
      // This prevents a single plugin failure from crashing the entire app
    }
    
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    print("✅ AppDelegate.application returning: \(result)")
    return result
  }
}
