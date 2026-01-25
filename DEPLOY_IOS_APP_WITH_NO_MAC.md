# Deploy iOS App with No Mac Access - Complete Guide

This guide will walk you through deploying your Flutter iOS app to your iPhone using Codemagic CI/CD, **without requiring any Mac access whatsoever**.

## 📋 Prerequisites

Before starting, ensure you have:

- ✅ **Apple Developer Account** ($99/year) - [Sign up here](https://developer.apple.com/programs/)
- ✅ **GitHub/GitLab/Bitbucket account** (to host your code)
- ✅ **Codemagic account** (free tier: 500 build minutes/month)
- ✅ **iPhone** (for testing)
- ✅ **Windows PC** (for development)

**Total Cost:** $99/year (Apple Developer) + $0 (Codemagic free tier)

---

## 🚀 Step 1: Prepare Your Apple Developer Account

### 1.1 Sign Up for Apple Developer Program

1. Go to https://developer.apple.com/programs/
2. Click **Enroll**
3. Sign in with your Apple ID (or create one)
4. Complete enrollment ($99/year)
5. Wait for approval (usually instant, but can take 24-48 hours)

### 1.2 Create App-Specific Password

You'll need this for Codemagic to access App Store Connect:

1. Go to https://appleid.apple.com
2. Sign in with your Apple ID
3. Go to **Security** section
4. Under **App-Specific Passwords**, click **Generate Password**
5. Name it "Codemagic" or similar
6. **Copy and save this password** - you'll need it in Step 4
codemagic passwrod: "uvqq-eits-vjxg-vghd"

---

## 📱 Step 2: Prepare Your iOS App Configuration

### 2.1 Add Required Permissions to Info.plist

Your app needs permission descriptions for iOS. Open `ios/Runner/Info.plist` and add these keys inside the `<dict>` tag (before `</dict>`):

```xml
<key>NSMicrophoneUsageDescription</key>
<string>This app needs microphone access to record audio for medical case documentation.</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>This app needs location access to record the location of medical emergencies.</string>
<key>NSCameraUsageDescription</key>
<string>This app needs camera access to capture patient identification documents.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>This app needs location access to record the location of medical emergencies.</string>
```

**Current Bundle ID:** `com.example.musafFlutterApp` (from your iOS project)

**Note:** You may want to change this to something more unique like `com.mubeen.app` or `com.yourcompany.mubeen`. This can be done later in Xcode or via Codemagic.

### 2.2 Verify Your App Configuration

Check these files:

- ✅ `pubspec.yaml` - App name and version
- ✅ `ios/Runner/Info.plist` - Bundle identifier and permissions
- ✅ `lib/config/app_config.dart` - Backend URL is set correctly

---

## 🔧 Step 3: Set Up Codemagic

### 3.1 Create Codemagic Account

1. Go to https://codemagic.io
2. Click **Sign up** (use GitHub, GitLab, or Bitbucket)
3. Authorize Codemagic to access your repositories
4. You'll get **500 free build minutes per month**

### 3.2 Connect Your Repository

1. In Codemagic dashboard, click **Add application**
2. Select your Git provider (GitHub/GitLab/Bitbucket)
3. Find and select your repository: `Mubeen-Flutter-App`
4. Click **Finish**

---

## 📝 Step 4: Configure Code Signing in Codemagic

### 4.1 Add Apple ID Credentials

1. In Codemagic, go to your app settings
2. Navigate to **Code signing identities**
3. Click **Add credentials**
4. Enter:
   - **Apple ID**: Your Apple Developer email
   - **Password**: The app-specific password you created in Step 1.2
   - **Bundle ID**: `com.example.musafFlutterApp` (or your custom one)
5. Click **Save**

### 4.2 Set Up Automatic Code Signing

1. In your app settings, go to **Code signing**
2. Select **Automatic code signing**
3. Codemagic will automatically:
   - Generate certificates
   - Create provisioning profiles
   - Handle all code signing

**This eliminates the need for manual certificate management!**

---

## ⚙️ Step 5: Create Codemagic Configuration File

Create a file called `codemagic.yaml` in your project root directory:

```yaml
workflows:
  ios-workflow:
    name: iOS Workflow
    max_build_duration: 120
    instance_type: mac_mini_m1
    environment:
      groups:
        - app_store_credentials # This will be created in Codemagic UI
      vars:
        APP_ID: "com.example.musafFlutterApp" # Your bundle ID
        XCODE_WORKSPACE: "ios/Runner.xcworkspace"
        XCODE_SCHEME: "Runner"
        FLUTTER_BUILD_MODE: "release"
      flutter: stable
      xcode: latest
      cocoapods: default
    scripts:
      - name: Get Flutter dependencies
        script: |
          flutter pub get
      - name: Install CocoaPods dependencies
        script: |
          cd ios && pod install
      - name: Set up code signing settings on Xcode project
        script: |
          xcode-project use-profiles
      - name: Build ipa for distribution
        script: |
          flutter build ipa --release \
            --build-name=1.0.0 \
            --build-number=$(($(app-store-connect get-latest-build-number "$APP_ID") + 1))
    artifacts:
      - build/ios/ipa/*.ipa
    publishing:
      email:
        recipients:
          - your-email@example.com # Replace with your email
        notify:
          success: true
          failure: true
      app_store_connect:
        auth: integration
        
        # Optional: Auto-upload to TestFlight
        submit_to_testflight: false  # Set to true to auto-upload
        beta_groups:                  # TestFlight beta groups
          - group name 1
          - group name 2
```

### 5.1 Customize the Configuration

1. Replace `your-email@example.com` with your actual email
2. Update `APP_ID` if you changed your bundle identifier
3. Adjust `build-name` and `build-number` as needed

### 5.2 Commit and Push the Configuration

```bash
# Add the configuration file
git add codemagic.yaml
git commit -m "Add Codemagic CI/CD configuration for iOS"
git push origin main  # or master, depending on your branch
```

---

## 🏗️ Step 6: Create App in App Store Connect (Browser-Based)

**This is the ONLY step that might require some setup, but it's all done in a web browser - no Mac needed!**

### 6.1 Access App Store Connect

1. Go to https://appstoreconnect.apple.com
2. Sign in with your Apple Developer account
3. Click **My Apps**

### 6.2 Create New App

1. Click the **+** button → **New App**
2. Fill in the details:
   - **Platform**: iOS
   - **Name**: Mubeen (or your app name)
   - **Primary Language**: English (or your preference)
   - **Bundle ID**: Select `com.example.musafFlutterApp` (or create a new one)
   - **SKU**: A unique identifier (e.g., `mubeen-001`)
   - **User Access**: Full Access
3. Click **Create**

### 6.3 Set Up TestFlight (Optional but Recommended)

1. In your app, go to **TestFlight** tab
2. You'll see instructions to upload your first build
3. **Don't worry** - Codemagic will handle the upload automatically!

---

## 🚀 Step 7: Configure App Store Connect Integration in Codemagic

### 7.1 Add App Store Connect API Key (Recommended)

This allows Codemagic to upload builds automatically:

1. In App Store Connect, go to **Users and Access** → **Keys** → **App Store Connect API**
2. Click **Generate API Key**
3. Name it "Codemagic"
4. Select **App Manager** role
5. Download the `.p8` key file
6. Note the **Key ID** and **Issuer ID**

### 7.2 Add API Key to Codemagic

1. In Codemagic app settings, go to **Code signing**
2. Under **App Store Connect API**, click **Add key**
3. Upload the `.p8` file
4. Enter **Key ID** and **Issuer ID**
5. Click **Save**

**Alternative:** If you don't want to use API keys, Codemagic can use your Apple ID credentials, but API keys are more secure.

---

## 🔨 Step 8: Start Your First Build

### 8.1 Trigger Build in Codemagic

1. In Codemagic dashboard, select your app
2. Click **Start new build**
3. Select:
   - **Workflow**: `ios-workflow` (or the one from your `codemagic.yaml`)
   - **Branch**: `main` (or your default branch)
4. Click **Start new build**

### 8.2 Monitor Build Progress

- Build will take **15-30 minutes** (first build is slower)
- You can watch the build logs in real-time
- Codemagic will send you an email when done

### 8.3 Download the .ipa File

Once build completes:

1. Go to the build page
2. Scroll to **Artifacts** section
3. Download the `.ipa` file

**Congratulations! You've built an iOS app without a Mac!** 🎉

---

## 📲 Step 9: Install on Your iPhone

You have **three options** to install the app on your iPhone:

### Option A: TestFlight (Recommended - Easiest)

**Prerequisites:** App must be uploaded to App Store Connect

#### 9A.1 Upload to App Store Connect

If you configured automatic upload in `codemagic.yaml`:
- Build will automatically upload to TestFlight
- Skip to step 9A.3

If not, upload manually:
1. In App Store Connect, go to your app → **TestFlight** tab
2. Click **+** to add a new build
3. Use **Transporter app** (requires Mac) OR
4. Use Codemagic's manual upload feature

**Actually, let's use Codemagic's automatic upload!**

Update your `codemagic.yaml`:

```yaml
publishing:
  app_store_connect:
    auth: integration
    submit_to_testflight: true  # Enable auto-upload
```

Then rebuild - Codemagic will upload automatically!

#### 9A.2 Install TestFlight on iPhone

1. Open App Store on your iPhone
2. Search for **TestFlight**
3. Install TestFlight app

#### 9A.3 Accept TestFlight Invitation

1. You'll receive an email invitation (if you added testers)
2. Or, if you're the developer, the app appears automatically in TestFlight
3. Open TestFlight app on iPhone
4. Find your app and tap **Install**

**Done! No Mac needed!** ✅

### Option B: AltStore (Sideloading - Free)

**Note:** App expires after 7 days with free Apple ID, needs re-signing

#### 9B.1 Install AltStore

1. On your **Windows PC**, go to https://altstore.io
2. Download AltServer for Windows
3. Install AltServer
4. Connect iPhone via USB
5. Open AltServer and install AltStore on iPhone

#### 9B.2 Install .ipa via AltStore

1. Open AltStore on iPhone
2. Go to **My Apps** tab
3. Tap **+** button
4. Select the `.ipa` file (transfer via email/cloud)
5. Tap **Install**

**Limitation:** App expires after 7 days, needs re-signing weekly.

### Option C: Direct Installation (Requires Mac)

This option requires Mac access, so we'll skip it for this guide.

---

## 🔄 Step 10: Set Up Automatic Builds (Optional)

### 10.1 Enable Automatic Builds on Push

1. In Codemagic app settings, go to **Build triggers**
2. Enable **Build on push**
3. Select branch (usually `main`)
4. Now, every time you push code, Codemagic builds automatically!

### 10.2 Automatic TestFlight Updates

With automatic builds + TestFlight upload enabled:
- Push code → Codemagic builds → Uploads to TestFlight → You get notification → Install update

**Fully automated, no Mac needed!**

---

## 📊 Step 11: Monitor and Manage Builds

### 11.1 View Build History

- All builds appear in Codemagic dashboard
- Click any build to see logs, artifacts, and status

### 11.2 Download Previous Builds

- Go to any completed build
- Download `.ipa` from Artifacts section

### 11.3 View Build Logs

- Useful for debugging build issues
- Full Flutter and Xcode build logs available

---

## 🐛 Troubleshooting

### Build Fails: Code Signing Error

**Solution:**
1. Check Apple ID credentials in Codemagic
2. Verify bundle ID matches App Store Connect
3. Ensure automatic code signing is enabled
4. Check that certificates are valid in Codemagic

### Build Fails: Missing Permissions

**Solution:**
1. Verify all permission descriptions are in `Info.plist`
2. Check build logs for specific missing permissions
3. Add missing permissions to `Info.plist`

### Build Fails: CocoaPods Error

**Solution:**
1. Check `ios/Podfile` exists
2. Verify `pod install` runs successfully in build logs
3. May need to update CocoaPods version in `codemagic.yaml`

### TestFlight Upload Fails

**Solution:**
1. Verify App Store Connect API key is configured
2. Check that app exists in App Store Connect
3. Ensure bundle ID matches exactly
4. Verify API key has correct permissions

### App Won't Install on iPhone

**Solution:**
- **TestFlight**: Ensure you accepted invitation and app is approved
- **AltStore**: Check that AltStore is running and iPhone is trusted
- Verify iOS version compatibility (app requires iOS 13.0+)

---

## 📝 Quick Reference Commands

```bash
# Commit and push configuration
git add codemagic.yaml
git commit -m "Add Codemagic iOS configuration"
git push origin main

# Check build status (via Codemagic dashboard)
# Or use Codemagic CLI (if installed)
codemagic-cli builds list
```

---

## ✅ Checklist

Use this checklist to ensure everything is set up:

### Prerequisites
- [ ] Apple Developer account created ($99/year)
- [ ] App-specific password generated
- [ ] Codemagic account created
- [ ] Repository pushed to GitHub/GitLab/Bitbucket

### App Configuration
- [ ] Permissions added to `ios/Runner/Info.plist`
- [ ] Bundle ID verified (`com.example.musafFlutterApp`)
- [ ] `codemagic.yaml` created and customized
- [ ] Configuration committed and pushed

### Codemagic Setup
- [ ] Repository connected in Codemagic
- [ ] Apple ID credentials added
- [ ] Automatic code signing enabled
- [ ] App Store Connect API key added (optional but recommended)

### App Store Connect
- [ ] App created in App Store Connect
- [ ] Bundle ID matches Codemagic configuration
- [ ] TestFlight enabled (optional)

### First Build
- [ ] Build triggered in Codemagic
- [ ] Build completed successfully
- [ ] `.ipa` file downloaded
- [ ] App installed on iPhone via TestFlight/AltStore

---

## 🎉 Success!

You've successfully deployed your iOS app without a Mac! 

**What you can do now:**
- ✅ Build iOS apps automatically on every code push
- ✅ Install updates via TestFlight
- ✅ Test on real iPhone
- ✅ No Mac required for ongoing development

**Cost Summary:**
- Codemagic: **Free** (500 min/month)
- Apple Developer: **$99/year**
- Mac Access: **$0** (not needed!)

---

## 📚 Additional Resources

- [Codemagic Documentation](https://docs.codemagic.io/)
- [Flutter iOS Deployment Guide](https://docs.flutter.dev/deployment/ios)
- [App Store Connect Help](https://help.apple.com/app-store-connect/)
- [TestFlight Documentation](https://developer.apple.com/testflight/)

---

## 💡 Tips

1. **Save build minutes**: Use `--release` builds only when needed, use `--debug` for testing
2. **Monitor usage**: Check Codemagic dashboard for build minute usage
3. **Optimize builds**: Use build caching to speed up subsequent builds
4. **TestFlight groups**: Create beta tester groups for organized testing
5. **Version management**: Let Codemagic auto-increment build numbers

---

**Last Updated:** 2024
**App Name:** Mubeen Flutter App
**Bundle ID:** com.example.musafFlutterApp

---

*This guide assumes you have no Mac access. All steps can be completed from Windows PC and iPhone only.*
