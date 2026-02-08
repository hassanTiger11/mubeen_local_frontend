import Flutter
import UIKit
import AVFoundation

// Import all plugin modules (except record_darwin)
import geolocator_apple
import shared_preferences_foundation
import url_launcher_ios
import wakelock_plus
import package_info_plus
import image_picker_ios
import permission_handler_apple
import google_maps_flutter_ios
// DO NOT import record_darwin

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    print("🚀 AppDelegate.application called - App is starting")
    
    // Register plugins manually, EXCLUDING RecordPlugin
    print("📦 Registering Flutter plugins manually (excluding RecordPlugin)...")
    
    // Register each plugin individually (EXCEPT RecordPlugin)
    // Using the correct plugin class names as of February 2026
    do {
      // Geolocator
      if let geoRegistrar = self.registrar(forPlugin: "GeolocatorPlugin") {
        GeolocatorPlugin.register(with: geoRegistrar)
        print("✅ Registered GeolocatorPlugin")
      }
      
      // SharedPreferences
      if let prefsRegistrar = self.registrar(forPlugin: "SharedPreferencesPlugin") {
        SharedPreferencesPlugin.register(with: prefsRegistrar)
        print("✅ Registered SharedPreferencesPlugin")
      }
      
      // URL Launcher
      if let urlRegistrar = self.registrar(forPlugin: "UrlLauncherPlugin") {
        UrlLauncherPlugin.register(with: urlRegistrar)
        print("✅ Registered UrlLauncherPlugin")
      }
      
      // Wakelock
      if let wakeRegistrar = self.registrar(forPlugin: "WakelockPlusPlugin") {
        WakelockPlusPlugin.register(with: wakeRegistrar)
        print("✅ Registered WakelockPlusPlugin")
      }
      
      // Package Info
      if let pkgRegistrar = self.registrar(forPlugin: "FPPPackageInfoPlusPlugin") {
        FPPPackageInfoPlusPlugin.register(with: pkgRegistrar)
        print("✅ Registered FPPPackageInfoPlusPlugin")
      }
      
      // Image Picker
      if let imgRegistrar = self.registrar(forPlugin: "ImagePickerPlugin") {
        ImagePickerPlugin.register(with: imgRegistrar)
        print("✅ Registered ImagePickerPlugin")
      }
      
      // Permission Handler (you have this in your code but didn't mention it in your list)
      if let permRegistrar = self.registrar(forPlugin: "PermissionHandlerPlugin") {
        PermissionHandlerPlugin.register(with: permRegistrar)
        print("✅ Registered PermissionHandlerPlugin")
      }
      
      // Google Maps
      if let mapsRegistrar = self.registrar(forPlugin: "FLTGoogleMapsPlugin") {
        FLTGoogleMapsPlugin.register(with: mapsRegistrar)
        print("✅ Registered FLTGoogleMapsPlugin")
      }
      
      // ❌ SKIP RecordPlugin - This is the one causing the crash
      print("⏭️  Skipped RecordPlugin registration (disabled to prevent crash)")
      
      print("✅ All plugins registered successfully (RecordPlugin excluded)")
    } catch {
      print("❌ ERROR registering plugins: \(error)")
    }
    
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    return result
  }
}