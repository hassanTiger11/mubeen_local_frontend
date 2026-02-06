import Flutter
import UIKit
// import GoogleMaps  // Commented out - will be initialized lazily when needed

// Import iOS plugin modules individually for manual registration
import geolocator_apple
import shared_preferences_foundation
import url_launcher_ios
import wakelock_plus
import package_info_plus
import image_picker_ios
import permission_handler_apple
import google_maps_flutter_ios
import record_darwin  // This is the suspected culprit - we'll register it to confirm

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Log that we reached AppDelegate
    print("🚀 AppDelegate.application called - App is starting")
    
    // Manual plugin registration - register each plugin individually
    // This allows us to identify which plugin is causing the crash
    print("📦 Starting manual plugin registration...")
    
    // Register plugins one by one with error handling
    // This helps identify which plugin crashes during registration
    // Note: self (AppDelegate) implements FlutterPluginRegistry, so we use self.registrar(forPlugin:)
    
    // 1. GeolocatorPlugin
    do {
      print("  → Registering GeolocatorPlugin...")
      GeolocatorPlugin.register(with: self.registrar(forPlugin: "GeolocatorPlugin"))
      print("  ✅ GeolocatorPlugin registered successfully")
    } catch {
      print("  ❌ ERROR registering GeolocatorPlugin: \(error)")
    }
    
    // 2. SharedPreferencesPlugin
    do {
      print("  → Registering SharedPreferencesPlugin...")
      SharedPreferencesPlugin.register(with: self.registrar(forPlugin: "SharedPreferencesPlugin"))
      print("  ✅ SharedPreferencesPlugin registered successfully")
    } catch {
      print("  ❌ ERROR registering SharedPreferencesPlugin: \(error)")
    }
    
    // 3. UrlLauncherPlugin
    do {
      print("  → Registering UrlLauncherPlugin...")
      UrlLauncherPlugin.register(with: self.registrar(forPlugin: "UrlLauncherPlugin"))
      print("  ✅ UrlLauncherPlugin registered successfully")
    } catch {
      print("  ❌ ERROR registering UrlLauncherPlugin: \(error)")
    }
    
    // 4. WakelockPlusPlugin
    do {
      print("  → Registering WakelockPlusPlugin...")
      WakelockPlusPlugin.register(with: self.registrar(forPlugin: "WakelockPlusPlugin"))
      print("  ✅ WakelockPlusPlugin registered successfully")
    } catch {
      print("  ❌ ERROR registering WakelockPlusPlugin: \(error)")
    }
    
    // 5. FPPPackageInfoPlusPlugin
    do {
      print("  → Registering FPPPackageInfoPlusPlugin...")
      FPPPackageInfoPlusPlugin.register(with: self.registrar(forPlugin: "FPPPackageInfoPlusPlugin"))
      print("  ✅ FPPPackageInfoPlusPlugin registered successfully")
    } catch {
      print("  ❌ ERROR registering FPPPackageInfoPlusPlugin: \(error)")
    }
    
    // 6. ImagePickerPlugin
    do {
      print("  → Registering ImagePickerPlugin...")
      ImagePickerPlugin.register(with: self.registrar(forPlugin: "ImagePickerPlugin"))
      print("  ✅ ImagePickerPlugin registered successfully")
    } catch {
      print("  ❌ ERROR registering ImagePickerPlugin: \(error)")
    }
    
    // 7. PermissionHandlerPlugin
    do {
      print("  → Registering PermissionHandlerPlugin...")
      PermissionHandlerPlugin.register(with: self.registrar(forPlugin: "PermissionHandlerPlugin"))
      print("  ✅ PermissionHandlerPlugin registered successfully")
    } catch {
      print("  ❌ ERROR registering PermissionHandlerPlugin: \(error)")
    }
    
    // 8. GoogleMapsPlugin
    do {
      print("  → Registering GoogleMapsPlugin...")
      GoogleMapsPlugin.register(with: self.registrar(forPlugin: "GoogleMapsPlugin"))
      print("  ✅ GoogleMapsPlugin registered successfully")
    } catch {
      print("  ❌ ERROR registering GoogleMapsPlugin: \(error)")
    }
    
    // 9. RecordPlugin - SUSPECTED CULPRIT
    // We're registering this to confirm it's the problem
    do {
      print("  → Registering RecordPlugin (SUSPECTED CULPRIT)...")
      RecordPlugin.register(with: self.registrar(forPlugin: "RecordPlugin"))
      print("  ✅ RecordPlugin registered successfully")
    } catch {
      print("  ❌ ERROR registering RecordPlugin: \(error)")
      print("  ⚠️ RecordPlugin registration failed - this confirms it's the problem!")
    }
    
    print("📦 Manual plugin registration completed")
    
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    print("✅ AppDelegate.application returning: \(result)")
    return result
  }
}
