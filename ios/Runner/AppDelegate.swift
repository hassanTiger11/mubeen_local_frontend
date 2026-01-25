import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // TODO: Replace "YOUR_GOOGLE_MAPS_API_KEY" with your actual Google Maps API key
    GMSServices.provideAPIKey("AIzaSyD5RBECsfe9USTZtJd6pPHVRFrp8KtiY4Q")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
