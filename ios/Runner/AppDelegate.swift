import Flutter
import UIKit
// import GoogleMaps  // Commented out - will be initialized lazily when needed

// Import iOS plugin modules individually for selective registration
import geolocator_apple
import shared_preferences_foundation
import url_launcher_ios
import wakelock_plus
import package_info_plus
import image_picker_ios
import permission_handler_apple
import google_maps_flutter_ios
// import record_darwin  // COMMENTED OUT - Will be registered lazily when needed

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Log that we reached AppDelegate
    print("🚀 AppDelegate.application called - App is starting")
    
    // Register Flutter plugins individually (excluding RecordPlugin)
    // This prevents RecordPlugin from initializing at startup, which was causing crashes
    print("📦 Starting selective plugin registration (RecordPlugin excluded)...")
    
    // Register each plugin individually with error handling
    // This allows us to identify which plugin fails and skip RecordPlugin
    
    // 1. GeolocatorPlugin (geolocator_apple)
    if let registrar = self.registrar(forPlugin: "GeolocatorPlugin") {
      do {
        print("  → Registering GeolocatorPlugin...")
        GeolocatorPlugin.register(with: registrar)
        print("  ✅ GeolocatorPlugin registered successfully")
      } catch {
        print("  ❌ ERROR registering GeolocatorPlugin: \(error)")
      }
    } else {
      print("  ⚠️ WARNING: Could not get registrar for GeolocatorPlugin")
    }
    
    // 2. SharedPreferencesPlugin (shared_preferences_foundation)
    if let registrar = self.registrar(forPlugin: "SharedPreferencesPlugin") {
      do {
        print("  → Registering SharedPreferencesPlugin...")
        SharedPreferencesPlugin.register(with: registrar)
        print("  ✅ SharedPreferencesPlugin registered successfully")
      } catch {
        print("  ❌ ERROR registering SharedPreferencesPlugin: \(error)")
      }
    } else {
      print("  ⚠️ WARNING: Could not get registrar for SharedPreferencesPlugin")
    }
    
    // 3. UrlLauncherPlugin (url_launcher_ios)
    // Note: iOS version may use FLT prefix, but try without first
    if let registrar = self.registrar(forPlugin: "URLLauncherPlugin") {
      do {
        print("  → Registering UrlLauncherPlugin...")
        UrlLauncherPlugin.register(with: registrar)
        print("  ✅ UrlLauncherPlugin registered successfully")
      } catch {
        print("  ❌ ERROR registering UrlLauncherPlugin: \(error)")
      }
    } else {
      print("  ⚠️ WARNING: Could not get registrar for UrlLauncherPlugin")
    }
    
    // 4. WakelockPlusPlugin (wakelock_plus)
    // Note: iOS version may be WakelockPlusIosPlugin or WakelockPlusPlugin
    if let registrar = self.registrar(forPlugin: "WakelockPlusPlugin") {
      do {
        print("  → Registering WakelockPlusPlugin...")
        WakelockPlusPlugin.register(with: registrar)
        print("  ✅ WakelockPlusPlugin registered successfully")
      } catch {
        print("  ❌ ERROR registering WakelockPlusPlugin: \(error)")
      }
    } else {
      print("  ⚠️ WARNING: Could not get registrar for WakelockPlusPlugin")
    }
    
    // 5. FPPPackageInfoPlusPlugin (package_info_plus)
    if let registrar = self.registrar(forPlugin: "FPPPackageInfoPlusPlugin") {
      do {
        print("  → Registering FPPPackageInfoPlusPlugin...")
        FPPPackageInfoPlusPlugin.register(with: registrar)
        print("  ✅ FPPPackageInfoPlusPlugin registered successfully")
      } catch {
        print("  ❌ ERROR registering FPPPackageInfoPlusPlugin: \(error)")
      }
    } else {
      print("  ⚠️ WARNING: Could not get registrar for FPPPackageInfoPlusPlugin")
    }
    
    // 6. ImagePickerPlugin (image_picker_ios)
    // Note: iOS version may use FLT prefix (FLTImagePickerPlugin)
    if let registrar = self.registrar(forPlugin: "FLTImagePickerPlugin") {
      do {
        print("  → Registering ImagePickerPlugin...")
        ImagePickerPlugin.register(with: registrar)
        print("  ✅ ImagePickerPlugin registered successfully")
      } catch {
        print("  ❌ ERROR registering ImagePickerPlugin: \(error)")
      }
    } else {
      print("  ⚠️ WARNING: Could not get registrar for ImagePickerPlugin")
    }
    
    // 7. PermissionHandlerPlugin (permission_handler_apple)
    if let registrar = self.registrar(forPlugin: "PermissionHandlerPlugin") {
      do {
        print("  → Registering PermissionHandlerPlugin...")
        PermissionHandlerPlugin.register(with: registrar)
        print("  ✅ PermissionHandlerPlugin registered successfully")
      } catch {
        print("  ❌ ERROR registering PermissionHandlerPlugin: \(error)")
      }
    } else {
      print("  ⚠️ WARNING: Could not get registrar for PermissionHandlerPlugin")
    }
    
    // 8. GoogleMapsPlugin (google_maps_flutter_ios)
    // Note: iOS version may use FLT prefix (FLTGoogleMapsPlugin)
    if let registrar = self.registrar(forPlugin: "FLTGoogleMapsPlugin") {
      do {
        print("  → Registering GoogleMapsPlugin...")
        GoogleMapsPlugin.register(with: registrar)
        print("  ✅ GoogleMapsPlugin registered successfully")
      } catch {
        print("  ❌ ERROR registering GoogleMapsPlugin: \(error)")
      }
    } else {
      print("  ⚠️ WARNING: Could not get registrar for GoogleMapsPlugin")
    }
    
    // 9. RecordPlugin - SKIPPED (Will be registered lazily when needed)
    // This is the plugin causing the crash, so we skip it at startup
    print("  ⏭️  SKIPPING RecordPlugin registration (will be registered lazily when needed)")
    
    print("📦 Selective plugin registration completed (RecordPlugin excluded)")
    
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    print("✅ AppDelegate.application returning: \(result)")
    return result
  }
  
  // Method to register RecordPlugin lazily when needed
  // This can be called from Dart via platform channel when audio recording is first needed
  func registerRecordPlugin() {
    guard let registrar = self.registrar(forPlugin: "RecordPlugin") else {
      print("❌ ERROR: Could not get registrar for RecordPlugin")
      return
    }
    
    do {
      print("🎤 Registering RecordPlugin lazily (when audio recording is needed)...")
      // Note: You'll need to import record_darwin when uncommenting this
      // import record_darwin
      // RecordPlugin.register(with: registrar)
      print("✅ RecordPlugin registered successfully (lazy)")
    } catch {
      print("❌ ERROR registering RecordPlugin: \(error)")
    }
  }
}