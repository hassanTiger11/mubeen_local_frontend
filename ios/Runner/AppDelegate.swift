import Flutter
import UIKit
import AVFoundation  // For AVAudioSession configuration
// import GoogleMaps  // Commented out - will be initialized lazily when needed

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Log that we reached AppDelegate
    print("🚀 AppDelegate.application called - App is starting")
    
    // Pre-configure AVAudioSession BEFORE plugin registration
    // This ensures audio resources are available when RecordPlugin registers
    // This is critical to prevent the RecordPlugin crash during registration
    print("🎵 Pre-configuring AVAudioSession before plugin registration...")
    do {
      let audioSession = AVAudioSession.sharedInstance()
      try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
      try audioSession.setActive(true)
      print("✅ AVAudioSession configured successfully")
    } catch {
      print("⚠️ WARNING: Failed to configure AVAudioSession: \(error)")
      print("⚠️ Continuing anyway - RecordPlugin might still crash")
    }
    
    // Register Flutter plugins using GeneratedPluginRegistrant
    // With AVAudioSession pre-configured, RecordPlugin should be able to register safely
    print("📦 Registering Flutter plugins via GeneratedPluginRegistrant...")
    do {
      GeneratedPluginRegistrant.register(with: self)
      print("✅ All Flutter plugins registered successfully via GeneratedPluginRegistrant")
    } catch {
      print("❌ ERROR: Failed to register Flutter plugins: \(error)")
      print("⚠️ Error details: \(error.localizedDescription)")
      // Continue anyway - some plugins might still work
    }
    
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    print("✅ AppDelegate.application returning: \(result)")
    return result
  }
}
