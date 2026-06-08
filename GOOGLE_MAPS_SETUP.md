# Google Maps API Key Setup Instructions

## IMPORTANT: The Location Page requires a Google Maps API key to function

The map is currently showing blank because the Google Maps API key has not been configured. Follow these steps to set it up:

## Step 1: Get a Google Maps API Key

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select an existing one
3. Navigate to: APIs & Services > Library
4. Search for and enable the following APIs:
   - **Maps SDK for Android**
   - **Maps SDK for iOS**
   - **Directions API** (required for road routes)
   - **Places API** (optional, for better nearby places search)
5. Go to: APIs & Services > Credentials
6. Click "Create Credentials" > "API Key"
7. Copy your API key

## Step 2: Configure Android API Key

1. Open: `android/app/src/main/AndroidManifest.xml`
2. Find the line:
   ```xml
   <meta-data
       android:name="com.google.android.geo.API_KEY"
       android:value="YOUR_GOOGLE_MAPS_API_KEY_HERE" />
   ```
3. Replace `YOUR_GOOGLE_MAPS_API_KEY_HERE` with your actual API key
4. Also update: `lib/screens/navigation_screen.dart`
5. Find the line:
   ```dart
   final String apiKey = 'YOUR_GOOGLE_MAPS_API_KEY_HERE';
   ```
6. Replace `YOUR_GOOGLE_MAPS_API_KEY_HERE` with your actual API key

## Step 3: Configure iOS API Key

1. Open: `ios/Runner/AppDelegate.swift`
2. Add the following code before `return super.application(...)`:
   ```swift
   GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY_HERE")
   ```
3. Replace `YOUR_GOOGLE_MAPS_API_KEY_HERE` with your actual API key

## Step 4: Restrict Your API Key (Recommended)

1. Go to Google Cloud Console > APIs & Services > Credentials
2. Click on your API key
3. Under "Application restrictions", select:
   - **Android apps**: Add your app's package name and SHA-1 fingerprint
   - **iOS apps**: Add your app's bundle ID
4. Under "API restrictions", select "Restrict key" and select:
   - Maps SDK for Android
   - Maps SDK for iOS
   - Directions API
   - Places API (if enabled)

## Step 5: Install Dependencies

Run the following command to install the new http package:
```bash
flutter pub get
```

## Step 6: Test the App

1. Run `flutter clean`
2. Run `flutter pub get`
3. Run the app on a physical device or emulator
4. Navigate to the Location page
5. Grant location permissions when prompted
6. The map should now load and show your current location

## Troubleshooting

### Map still shows blank
- Verify your API key is correct
- Check that you've enabled the required APIs
- Ensure you have an active billing account on Google Cloud
- Check the debug logs for error messages

### Location permission denied
- Make sure you've added location permissions to AndroidManifest.xml and Info.plist
- On Android, check that permissions are granted in app settings
- On iOS, check that location permissions are granted in Settings > Privacy > Location

### Nearby locations not updating
- The app currently uses mock data with fixed coordinates
- In production, you would integrate with the Google Places API to get real nearby locations
- The current implementation calculates distances from your actual GPS location to the mock locations

## Debug Logs

The app now includes debug logging. Check your console for:
- 📍 Getting current location...
- ✅ Current location: [latitude], [longitude]
- 🔄 Location updated: [latitude], [longitude]
- 🧭 Showing route to destination: [latitude], [longitude]
- 📏 Distance to destination: [distance]
- ✅ Google Map created successfully
- ❌ Error messages for any failures

## Notes

- The map will only work on physical devices or emulators with Google Play Services
- iOS simulators may have limited map functionality
- The Directions API is now integrated for real road routes
- If the Directions API is not configured or fails, the app will fall back to a straight line
- The route will show actual road paths when the Directions API is working correctly
