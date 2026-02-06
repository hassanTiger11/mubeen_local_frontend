import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Initialize Google Maps API Key with error handling
    // This must be done before Flutter starts, but can crash if key is invalid
    let apiKey = "AIzaSyD5RBECsfe9USTZtJd6pPHVRFrp8KtiY4Q"
    
    // Validate API key format before using it
    if apiKey.isEmpty {
      print("⚠️ ERROR: Google Maps API key is empty. Maps will not work.")
    } else if apiKey.count < 20 {
      print("⚠️ ERROR: Google Maps API key appears invalid (too short). Maps will not work.")
    } else {
      // Initialize Google Maps SDK
      // Note: provideAPIKey doesn't throw exceptions, but invalid keys can cause runtime crashes
      // If this crashes, verify the API key in Google Cloud Console:
      // 1. Check that iOS platform is enabled
      // 2. Verify bundle ID matches: com.neoqalam.mubeen
      // 3. Ensure Maps SDK for iOS is enabled
      // 4. Check for any IP or referrer restrictions
      GMSServices.provideAPIKey(apiKey)
      print("✅ Google Maps API key initialized successfully")
    }
    
    // Register Flutter plugins
    GeneratedPluginRegistrant.register(with: self)
    
    // Continue with normal app launch
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
