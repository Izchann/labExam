# Cloudinary Integration Setup Guide

## Overview
This guide walks you through setting up Cloudinary for your Flutter app to handle profile pictures and media gallery uploads.

---

## Step 1: Create Cloudinary Account
1. Go to [Cloudinary.com](https://cloudinary.com)
2. Sign up for a free account (for development)
3. After confirmation, you'll be on the Dashboard

---

## Step 2: Get Your Cloudinary Credentials

### From Your Dashboard:
1. **Cloud Name** - It appears prominently on your Dashboard (looks like `dxxxxxx`)
2. On the left sidebar, click **Settings** > **API Keys**
3. You'll see:
   - **API Key** - Copy this
   - **API Secret** - Copy this (keep this private in production!)

---

## Step 3: Create an Upload Preset (IMPORTANT)

**This allows your Flutter app to upload files without exposing API secrets:**

1. Go to **Settings** > **Upload**
2. Scroll down to **Upload presets**
3. Click **Add upload preset**
4. Configure:
   - **Name:** `flutter_app` (or any name)
   - **Unsigned:** Toggle to **ON** (this allows client-side uploads safely)
   - **Folder:** Set a default folder (optional, e.g., `flutter_uploads`)
   - Click **Save**

**After creation, copy the preset name!**

---

## Step 4: Update CloudinaryService.dart

Open `lib/services/cloudinary_service.dart` and replace the placeholder values:

```dart
// IMPORTANT: Replace these with your actual Cloudinary credentials
static const String cloudName = 'YOUR_CLOUD_NAME'; // e.g., 'dxxxxxx'
static const String uploadPreset = 'YOUR_UPLOAD_PRESET'; // e.g., 'flutter_app'
static const String apiKey = 'YOUR_API_KEY'; // Keep private in production
static const String apiSecret = 'YOUR_API_SECRET'; // Never expose in app code
```

**Example:**
```dart
static const String cloudName = 'my_cloud_name';
static const String uploadPreset = 'flutter_app';
static const String apiKey = 'abc123...';
static const String apiSecret = 'xyz789...';
```

---

## Step 5: Configure Platform Permissions

### For Android:

1. Open `android/app/src/main/AndroidManifest.xml`
2. Add these permissions inside the `<manifest>` tag (before `<application>`):

```xml
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
<uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
```

### For iOS:

1. Open `ios/Runner/Info.plist`
2. Add these key-value pairs:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>We need to access your photos to set profile picture and upload to gallery</string>
<key>NSPhotoLibraryAddOnlyUsageDescription</key>
<string>We need to save media to your library</string>
<key>NSCameraUsageDescription</key>
<string>We need access to your camera</string>
```

### For Web:

No additional permissions needed for web uploads.

---

## Step 6: Firestore Database Schema

Your app uses Firestore with this structure:

### Users Collection:
```
/users/{userId}
├── email: string
├── fullName: string
├── bio: string
├── profilePictureUrl: string (Cloudinary URL)
├── profilePictureUpdatedAt: timestamp
└── gallery/ (subcollection)
    └── {mediaId}
        ├── mediaUrl: string (Cloudinary URL)
        ├── mediaType: string ('image' or 'video')
        ├── caption: string
        └── uploadedAt: timestamp
```

---

## Step 7: Test the Features

### Profile Picture Upload:
1. Run the app: `flutter run`
2. Go to **My Profile**
3. Tap the profile picture circle
4. Select an image from your gallery
5. Tap **Upload Picture**
6. Wait for upload completion

### Gallery Upload:
1. From **My Profile**, tap **My Gallery**
2. Tap the **+** button
3. Choose **Upload Image** or **Upload Video**
4. Select media from your device
5. Wait for upload to complete

---

## Important Security Notes

### For Production:
1. **Never expose API Secret** in your app code
2. Use signed uploads via backend for production (more secure)
3. Implement backend endpoint for sensitive operations like deletion
4. Set Storage Limits in Cloudinary Dashboard > Settings > Storage

### Backend Upload (Recommended for Production):

Instead of uploading directly from the app, create a Firebase Cloud Function:

```javascript
// Example Firebase Cloud Function
exports.uploadToCloudinary = functions.https.onCall(async (data, context) => {
  const cloudinary = require('cloudinary').v2;
  
  // Response from client contains signed request token
  const result = await cloudinary.uploader.upload(data.file, {
    folder: data.folder,
    resource_type: 'auto',
  });
  
  return { secure_url: result.secure_url };
});
```

Then call from Flutter instead of uploading directly.

---

## Troubleshooting

### Upload Returns NULL
- ✅ Verify Cloud Name is correct
- ✅ Check Upload Preset exists and is **Unsigned**
- ✅ Ensure file exists and is readable
- ✅ Check network connection

### Permission Denied (Android/iOS)
- ✅ Verify manifest/Info.plist permissions are added
- ✅ Run `flutter clean` and rebuild
- ✅ Check app permissions in device settings

### Images Not Showing After Upload
- ✅ Verify URL is `https://` (secure_url)
- ✅ Check if URL is in Cloudinary dashboard (Settings > Delivery > HTTPS)
- ✅ Verify Firestore has correct URL saved

### Rate Limiting
- Free plan: 100 upload requests/hour
- Upgrade plan for more uploads

---

## Useful Cloudinary Links

- [Dashboard](https://cloudinary.com/console)
- [API Documentation](https://cloudinary.com/documentation/image_upload_api_reference)
- [Upload Widget](https://cloudinary.com/documentation/upload_widget)
- [Pricing](https://cloudinary.com/pricing)

---

## Summary of Changes Made

### New Files Created:
- `lib/services/cloudinary_service.dart` - Cloudinary API integration
- `lib/screens/gallery_screen.dart` - Media gallery UI
- `lib/screens/profile_edit_screen.dart` - Profile editing interface

### Modified Files:
- `pubspec.yaml` - Added dependencies
- `lib/services/firebase_service.dart` - Added gallery & profile picture methods
- `lib/screens/profile_screen.dart` - Updated with picture upload UI

### Dependencies Added:
```yaml
image_picker: ^1.0.0        # Select images/videos
http: ^1.1.0                # HTTP requests
intl: ^0.19.0               # Date formatting
cached_network_image: ^3.3.0 # Cache remote images
dio: ^5.3.0                 # HTTP client for uploads
```

---

## Next Steps

1. ✅ Complete Cloudinary setup above
2. ✅ Update `cloudinary_service.dart` with your credentials
3. ✅ Add platform permissions (Android/iOS/Web)
4. ✅ Test profile picture upload
5. ✅ Test gallery media upload
6. 🔐 Plan for production security (backend uploads)

---

**Good luck with your app! 🚀**
