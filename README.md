# Safety System: Emergency Response & Management Platform

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Features](#features)
3. [System Architecture](#system-architecture)
4. [Installation & Setup](#installation--setup)
5. [Firebase Configuration](#firebase-configuration)
6. [Emergency Service System](#emergency-service-system)
7. [User Guide](#user-guide)
8. [Technical Specifications](#technical-specifications)
9. [Troubleshooting](#troubleshooting)
10. [License](#license)

---

## Project Overview

The Safety System is a comprehensive emergency response and safety management platform built with Flutter and Firebase. It provides users with a mobile application to manage emergency contacts, request blood donations, store medical records, and send emergency alerts to police, hospital, and fire station services. The system includes web-based dashboards for emergency service operators to monitor and respond to alerts in real-time.

### Project Information

- **Project Name**: Safety System
- **Platform**: Flutter (Mobile) + Web (Dashboard)
- **Backend**: Firebase (Firestore, Authentication, Cloud Messaging)
- **Language**: Dart
- **Version**: 1.0.0

---

## Features

### Core Features

#### 1. User Authentication
- Secure sign-up and login with Firebase Authentication
- Email/password authentication
- Profile management with photo upload
- Blood group and medical information storage

#### 2. Emergency Contacts Management
- Add and manage emergency contacts
- Contact verification through phone numbers
- Quick access during emergencies

#### 3. Blood Donation System
- Register as a blood donor
- Search for blood donors by blood group and location
- Request blood donations in emergencies
- Real-time blood donation requests and responses

#### 4. Medical Records
- Store personal medical information
- Upload and manage medical reports
- Secure access to medical history
- Blood group tracking

#### 5. Emotional Support
- Connect with emotional support services
- Request emotional assistance
- Real-time support alerts

#### 6. Real-time Chat
- Communicate with emergency contacts
- Chat with support services
- Share location and media

#### 7. Location Sharing
- Real-time GPS location tracking
- Share location during emergencies
- Location history for alerts

### Emergency Service Dashboard System

#### 1. SOS Button
- Send instant alerts to all emergency services (Police, Hospital, Fire Station)
- 10-second countdown with vibration and ringtone
- Cancellation option during countdown
- Alert confirmation modal

#### 2. Targeted Emergency Alerts
- Send alerts to specific emergency services
- Police, Hospital, and Fire Station buttons
- 3-second countdown for targeted alerts
- Service-specific alert routing

#### 3. Web-based Dashboards
- Real-time monitoring dashboards for each emergency service
- Tabbed interface (Police, Hospital, Fire Station)
- Real-time Firestore integration
- Alert status tracking

#### 4. Alert Management
- **Launch Force** button: Change alert status to "In Progress"
- **Resolved** button: Delete alert from server
- Alert cards with user details, location, timestamp, blood group
- Status badges (Received, In Progress, Resolved)

---

## System Architecture

### Project Structure

```
safety_system_step_by_step/
├── lib/
│   ├── main.dart                          # App entry point
│   ├── services/
│   │   ├── auth_service.dart              # Firebase authentication & Firestore
│   │   └── location_service.dart          # Location tracking service
│   ├── screens/
│   │   ├── home_screen.dart               # Main home with SOS & emergency buttons
│   │   ├── my_alerts_screen.dart          # User alert tracking
│   │   ├── police_dashboard.dart          # Police dashboard (Flutter)
│   │   ├── hospital_dashboard.dart        # Hospital dashboard (Flutter)
│   │   ├── fire_station_dashboard.dart    # Fire Station dashboard (Flutter)
│   │   └── ...                            # Other screens
│   └── widgets/                           # Reusable widgets
├── web-dashboards/
│   └── index.html                         # Web-based emergency dashboard
├── firestore.rules                        # Firestore security rules
├── pubspec.yaml                           # Flutter dependencies
└── README.md                              # Project documentation
```

### Technology Stack

#### Mobile Application
- **Framework**: Flutter 3.0+
- **Language**: Dart
- **Authentication**: Firebase Auth
- **Database**: Cloud Firestore
- **Push Notifications**: Firebase Cloud Messaging
- **Location**: Geolocator
- **Vibration**: Vibration package

#### Web Dashboard
- **Technology**: HTML5, CSS3, JavaScript
- **Firebase SDK**: Firebase Web SDK 10.7.1
- **Real-time Database**: Firestore listeners
- **Hosting**: Local HTTP server (Python)

#### Backend Services
- **Authentication**: Firebase Authentication
- **Database**: Cloud Firestore
- **Storage**: Firebase Storage
- **Messaging**: Firebase Cloud Messaging

### Data Flow

1. **Alert Sending Flow**
   - User taps SOS or emergency button
   - App starts countdown with vibration/ringtone
   - App collects user data and location
   - App sends alert to Firestore collections
   - Web dashboard receives real-time updates

2. **Alert Management Flow**
   - Service operator views alert in dashboard
   - Operator clicks "Launch Force" → Status changes to "In Progress"
   - Operator clicks "Resolved" → Alert deleted from server
   - User can track alert status in app

---

## Installation & Setup

### Prerequisites

- Flutter SDK (3.0 or higher)
- Android Studio or Xcode
- Firebase account
- Python 3 (for web dashboard)
- Git (optional)

### Step 1: Clone the Repository

```bash
git clone <repository-url>
cd safety_system_step_by_step
```

### Step 2: Install Flutter Dependencies

```bash
flutter pub get
```

### Step 3: Configure Firebase

See [Firebase Configuration](#firebase-configuration) section.

### Step 4: Run the Mobile App

```bash
flutter run
```

### Step 5: Start the Web Dashboard

```bash
cd web-dashboards
python -m http.server 8000
```

Access dashboard at: `http://localhost:8000`

---

## Firebase Configuration

### 1. Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project"
3. Enter project name: `sers-6c7fb`
4. Follow the setup wizard

### 2. Add Android App

1. In Firebase Console, go to Project Settings
2. Click "Add app" → Android
3. Package name: `com.example.safety_system_step_by_step`
4. Download `google-services.json`
5. Place it in `android/app/` directory

### 3. Enable Services

- **Authentication**: Enable Email/Password sign-in method
- **Firestore Database**: Create Firestore database
- **Cloud Messaging**: Enable FCM (optional for push notifications)

### 4. Deploy Firestore Security Rules

Copy the following rules to Firebase Console → Firestore → Rules → Publish:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return isAuthenticated() && request.auth.uid == userId;
    }
    
    match /users/{userId} {
      allow create: if request.auth != null;
      allow read: if request.auth != null;
      allow update: if request.auth.uid == userId;
      allow list: if true;
      
      match /medicalInformation/{medicalId} {
        allow read, write: if isOwner(userId);
      }
      
      match /medicalReports/{reportId} {
        allow read, write: if isOwner(userId);
      }
      
      match /emergencyContacts/{contactId} {
        allow create: if request.auth != null;
        allow read, write: if isOwner(userId);
      }
    }
    
    match /donors/{donorId} {
      allow read: if isAuthenticated();
      allow write: if isAuthenticated() && request.auth.uid == donorId;
    }
    
    match /alerts/{alertId} {
      allow create: if isAuthenticated();
      allow read: if isAuthenticated();
      allow update: if isAuthenticated() && (request.auth.uid == resource.data.senderUid || request.auth.uid == resource.data.receiverUid);
    }
    
    match /bloodRequests/{requestId} {
      allow create: if isAuthenticated();
      allow read: if isAuthenticated();
      allow update: if isAuthenticated() && request.auth.uid == resource.data.requesterUid;
      allow delete: if isAuthenticated() && request.auth.uid == resource.data.requesterUid;
    }
    
    match /bloodResponses/{responseId} {
      allow create: if isAuthenticated();
      allow read: if isAuthenticated();
      allow update: if isAuthenticated() && (request.auth.uid == resource.data.donorUid || request.auth.uid == resource.data.requesterUid);
    }
    
    match /emotionalSupportAlerts/{alertId} {
      allow create: if isAuthenticated();
      allow read: if isAuthenticated();
      allow update: if isAuthenticated() && (request.auth.uid == resource.data.senderUid || request.auth.uid == resource.data.receiverUid);
    }
    
    match /policeAlerts/{alertId} {
      allow create, update, delete: if true;
      allow read: if true;
    }
    
    match /hospitalAlerts/{alertId} {
      allow create, update, delete: if true;
      allow read: if true;
    }
    
    match /fireStationAlerts/{alertId} {
      allow create, update, delete: if true;
      allow read: if true;
    }
    
    match /chats/{chatId} {
      allow read, write: if isAuthenticated();
    }
    
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

---

## Emergency Service System

### How It Works

#### 1. SOS Button (All Services)

**User Action:**
- Tap the SOS button on the home screen

**System Response:**
- 10-second countdown with vibration and ringtone
- User can cancel during countdown
- After countdown, alert is sent to all 3 services:
  - Police Dashboard
  - Hospital Dashboard
  - Fire Station Dashboard
- Alert appears in all 3 dashboard tabs
- Alert sent confirmation modal displayed

#### 2. Targeted Emergency Buttons (Specific Service)

**User Action:**
- Tap Police, Hospital, or Fire Station button

**System Response:**
- 3-second countdown with vibration and ringtone
- User can cancel during countdown
- After countdown, alert is sent only to selected service
- Alert appears only in the corresponding dashboard tab
- Alert sent confirmation modal displayed

#### 3. Web Dashboard Operations

**Service Operator Actions:**
- View alerts in real-time
- Click "Launch Force" → Status changes to "In Progress"
- Click "Resolved" → Alert deleted from server

**Alert Information Displayed:**
- Sender name and profile image
- Phone number
- Blood group
- Emergency type
- Location (latitude, longitude)
- Timestamp
- Current status

### Firestore Collections

#### Emergency Service Collections

| Collection | Purpose | Access |
|------------|---------|--------|
| `policeAlerts` | Police emergency alerts | Public read/write |
| `hospitalAlerts` | Hospital emergency alerts | Public read/write |
| `fireStationAlerts` | Fire Station emergency alerts | Public read/write |

#### Alert Data Structure

Each alert document contains:

```javascript
{
  senderUid: "user_id",
  senderName: "John Doe",
  senderPhone: "+1234567890",
  senderBloodGroup: "O+",
  senderProfileImage: "base64_string",
  emergencyType: "Police",
  location: {
    latitude: 12.9716,
    longitude: 77.5946
  },
  latitude: 12.9716,
  longitude: 77.5946,
  timestamp: 1234567890,
  status: "Received"
}
```

---

## User Guide

### For Mobile App Users

#### Sending an SOS Alert

1. Open the Safety System app
2. Tap the red SOS button
3. Wait for 10-second countdown (or cancel)
4. Alert is sent to all emergency services
5. Confirmation message displayed

#### Sending a Targeted Alert

1. Open the Safety System app
2. Tap the specific service button (Police, Hospital, or Fire Station)
3. Wait for 3-second countdown (or cancel)
4. Alert is sent to the selected service only
5. Confirmation message displayed

#### Managing Emergency Contacts

1. Go to Emergency Contacts section
2. Tap "Add Contact"
3. Enter contact details
4. Save the contact

#### Requesting Blood Donation

1. Go to Blood Donation section
2. Tap "Request Blood"
3. Enter required blood group and location
4. Submit request
5. Wait for donor responses

### For Emergency Service Operators

#### Starting the Web Dashboard

1. Open terminal/command prompt
2. Navigate to `web-dashboards` directory
3. Run: `python -m http.server 8000`
4. Open browser: `http://localhost:8000`

#### Managing Alerts

1. View alerts in the appropriate tab (Police, Hospital, Fire Station)
2. Review alert details (user info, location, blood group)
3. Click "Launch Force" to mark as "In Progress"
4. Click "Resolved" to delete the alert
5. Alerts update in real-time

---

## Technical Specifications

### Dependencies

#### Flutter Dependencies (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^2.24.2
  firebase_auth: ^4.16.0
  cloud_firestore: ^4.14.0
  firebase_messaging: ^14.7.10
  geolocator: ^10.1.0
  vibration: ^1.8.4
  image_picker: ^1.0.7
  http: ^1.2.0
  intl: ^0.18.1
  shared_preferences: ^2.2.2
```

#### Web Dashboard Dependencies

- Firebase Web SDK 10.7.1 (loaded via CDN)
- No additional dependencies required

### API Endpoints

#### Firebase Services

- **Authentication**: Firebase Auth API
- **Database**: Firestore REST API
- **Messaging**: FCM HTTP v1 API

### Performance Considerations

- Real-time Firestore listeners for dashboard updates
- Location tracking with geolocator
- Image compression for profile photos
- Efficient data fetching with pagination

### Security Features

- Firebase Authentication for user access
- Firestore security rules for data protection
- Encrypted communication with Firebase
- Secure storage of medical information

---

## Troubleshooting

### Common Issues

#### 1. Alerts Not Appearing in Dashboard

**Solution:**
- Verify Firestore rules are deployed
- Check Firebase Console for errors
- Ensure web dashboard server is running
- Refresh the dashboard page

#### 2. Location Not Sharing

**Solution:**
- Check location permissions in app settings
- Ensure GPS is enabled on device
- Verify geolocator permissions

#### 3. Authentication Errors

**Solution:**
- Verify Firebase Auth is enabled
- Check email/password credentials
- Ensure internet connection is stable

#### 4. Web Dashboard Not Loading

**Solution:**
- Verify Python HTTP server is running
- Check port 8000 is not in use
- Ensure Firebase config is correct in index.html

#### 5. Delete Permission Errors

**Solution:**
- Deploy updated Firestore rules with delete permissions
- Verify rules are published in Firebase Console
- Refresh the dashboard page

---

## License

This project is for educational and demonstration purposes.

---

## Contact & Support

For issues, questions, or contributions, please contact the development team.

---

**Document Version**: 1.0.0  
**Last Updated**: June 8, 2026  
**Project Status**: Active Development
