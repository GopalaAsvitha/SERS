import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Stream of auth changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Login with email or username
  Future<String> login(String emailOrUsername, String password) async {
    try {
      // First, try to login with email directly
      try {
        await _auth.signInWithEmailAndPassword(
          email: emailOrUsername,
          password: password,
        );
        return 'success';
      } catch (e) {
        // If email login fails, try to find user by username
        final querySnapshot = await _firestore
            .collection('users')
            .where('username', isEqualTo: emailOrUsername.toLowerCase())
            .limit(1)
            .get();

        if (querySnapshot.docs.isEmpty) {
          return 'Invalid username/email or password';
        }

        final userData = querySnapshot.docs.first.data();
        final email = userData['email'] as String?;

        if (email == null) {
          return 'Invalid username/email or password';
        }

        await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        return 'success';
      }
    } catch (e) {
      return 'Invalid username/email or password';
    }
  }

  // Convert image to base64 string for Firestore storage
  Future<String?> imageToBase64(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64String = base64Encode(bytes);
      print('Image size: ${bytes.length} bytes, Base64 size: ${base64String.length} characters');
      // Firestore has a 1MB document size limit
      if (base64String.length > 1000000) {
        print('Image too large for Firestore');
        return null;
      }
      return base64String;
    } catch (e) {
      print('Error converting image to base64: $e');
      return null;
    }
  }

  // Register new user
  Future<String> register({
    required String email,
    required String password,
    required String username,
    required String firstName,
    required String lastName,
    required String bloodGroup,
    File? profileImage,
    String? emergencyContact,
    String? fatherName,
    String? phone,
    String? gender,
    String? dateOfBirth,
  }) async {
    try {
      // Check if username already exists
      final usernameCheck = await _firestore
          .collection('users')
          .where('username', isEqualTo: username.toLowerCase())
          .limit(1)
          .get();

      if (usernameCheck.docs.isNotEmpty) {
        return 'Username already exists';
      }

      // Create user with email and password
      final UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Convert profile image to base64 if provided
      String? profileImageBase64;
      if (profileImage != null) {
        profileImageBase64 = await imageToBase64(profileImage);
        print('Profile image base64: ${profileImageBase64 != null ? "converted successfully" : "conversion failed or too large"}');
      }

      // Save user data to Firestore
      print('Saving user data to Firestore...');
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'email': email,
        'username': username.toLowerCase(),
        'firstName': firstName,
        'lastName': lastName,
        'fatherName': fatherName ?? '',
        'phone': phone ?? '',
        'gender': gender ?? '',
        'dateOfBirth': dateOfBirth ?? '',
        'bloodGroup': bloodGroup,
        'createdAt': FieldValue.serverTimestamp(),
        'profileImage': profileImageBase64 ?? '',
        'fcmToken': '', // Will be updated when FCM token is available
      });
      print('User data saved successfully');

      // Add emergency contact to emergency contacts subcollection if provided
      if (emergencyContact != null && emergencyContact.isNotEmpty) {
        print('Adding emergency contact...');
        await _firestore
            .collection('users')
            .doc(userCredential.user!.uid)
            .collection('emergencyContacts')
            .add({
          'name': 'Emergency Contact',
          'phone': emergencyContact,
          'isPrimary': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
        print('Emergency contact added successfully');
      }

      return 'success';
    } on FirebaseAuthException catch (e) {
      print('Firebase Auth Error: ${e.code} - ${e.message}');
      if (e.code == 'email-already-in-use') {
        return 'Email already exists';
      } else if (e.code == 'weak-password') {
        return 'Password is too weak';
      } else if (e.code == 'invalid-email') {
        return 'Invalid email format';
      }
      return 'Registration failed: ${e.message}';
    } catch (e) {
      print('Registration Error: $e');
      return 'Registration failed: $e';
    }
  }

  // Logout
  Future<void> logout() async {
    // Firebase Auth automatically clears the session
    await _auth.signOut();
    // Clear SharedPreferences as backup
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    // Firebase Auth automatically persists the session
    return _auth.currentUser != null;
  }

  // Save login session
  Future<void> saveLoginSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
  }

  // Clear login session
  Future<void> clearLoginSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Get user data
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Update user data
  Future<void> updateUserData(String uid, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(uid).update(data);
  }

  // Create emergency alert
  Future<String> createEmergencyAlert({
    required String senderUid,
    required String senderName,
    required String senderPhone,
    required String senderBloodGroup,
    required String senderProfileImage,
    required String emergencyType,
    required Map<String, dynamic> location,
    required List<String> receiverUids,
  }) async {
    try {
      final alertRef = await _firestore.collection('alerts').add({
        'senderUid': senderUid,
        'senderName': senderName,
        'senderPhone': senderPhone,
        'senderBloodGroup': senderBloodGroup,
        'senderProfileImage': senderProfileImage,
        'emergencyType': emergencyType,
        'location': location,
        'timestamp': FieldValue.serverTimestamp(),
        'receivedStatus': false,
        'receiverUids': receiverUids,
      });
      
      // Send FCM notifications to all receiver UIDs
      for (final receiverUid in receiverUids) {
        await _sendFCMNotificationToUser(
          receiverUid: receiverUid,
          alertId: alertRef.id,
          senderName: senderName,
          emergencyType: emergencyType,
        );
      }
      
      return alertRef.id;
    } catch (e) {
      print('Error creating emergency alert: $e');
      throw e;
    }
  }

  // Create emergency service alert (Police, Hospital, Fire Station)
  Future<String> createEmergencyServiceAlert({
    required String senderUid,
    required String senderName,
    required String senderPhone,
    required String senderBloodGroup,
    required String senderProfileImage,
    required String emergencyType, // 'Police', 'Hospital', 'Fire Station'
    required Map<String, dynamic> location,
    required double latitude,
    required double longitude,
  }) async {
    try {
      // Determine collection based on emergency type
      String collectionName;
      if (emergencyType == 'Police') {
        collectionName = 'policeAlerts';
      } else if (emergencyType == 'Hospital') {
        collectionName = 'hospitalAlerts';
      } else if (emergencyType == 'Fire Station') {
        collectionName = 'fireStationAlerts';
      } else {
        throw Exception('Invalid emergency type: $emergencyType');
      }

      final alertRef = await _firestore.collection(collectionName).add({
        'senderUid': senderUid,
        'senderName': senderName,
        'senderPhone': senderPhone,
        'senderBloodGroup': senderBloodGroup,
        'senderProfileImage': senderProfileImage,
        'emergencyType': emergencyType,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'Pending', // Pending, Received, In Progress, Resolved
      });
      
      return alertRef.id;
    } catch (e) {
      print('Error creating emergency service alert: $e');
      throw e;
    }
  }

  // Update emergency service alert status
  Future<void> updateEmergencyServiceAlertStatus({
    required String collectionName,
    required String alertId,
    required String status,
  }) async {
    try {
      await _firestore.collection(collectionName).doc(alertId).update({
        'status': status,
      });
    } catch (e) {
      print('Error updating alert status: $e');
      throw e;
    }
  }

  // Update FCM token for current user
  Future<void> updateFCMToken(String token) async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        print('🔔 [FCM] Saving FCM token to Firestore for user ${user.uid}...');
        await _firestore.collection('users').doc(user.uid).update({
          'fcmToken': token,
        });
        print('✅ [FCM] FCM token saved successfully for user ${user.uid}');
      } catch (e) {
        print('❌ [FCM] Error saving FCM token: $e');
      }
    } else {
      print('❌ [FCM] No user logged in, cannot save FCM token');
    }
  }

  // Send FCM notification to a specific user using HTTP API
  Future<void> _sendFCMNotificationToUser({
    required String receiverUid,
    required String alertId,
    required String senderName,
    required String emergencyType,
  }) async {
    try {
      print('🔔 [FCM] Sending notification to user $receiverUid...');
      print('🔔 [FCM] Firestore path: users/$receiverUid');
      
      // Get the user's FCM token
      print('🔔 [FCM] Reading recipient user document...');
      final userDoc = await _firestore.collection('users').doc(receiverUid).get();
      
      print('🔔 [FCM] Document exists: ${userDoc.exists}');
      
      if (!userDoc.exists) {
        print('❌ [FCM] User $receiverUid does not exist in Firestore');
        return;
      }
      
      print('🔔 [FCM] Document data keys: ${userDoc.data()?.keys.toList()}');
      
      final fcmToken = userDoc.data()?['fcmToken'] as String?;
      
      print('🔔 [FCM] Recipient FCM token: $fcmToken');
      
      if (fcmToken == null || fcmToken.isEmpty) {
        print('❌ [FCM] Recipient has no FCM token saved');
        return;
      }
      
      print('✅ [FCM] Recipient token found: ${fcmToken.substring(0, 20)}...');
      
      // Send FCM notification using HTTP API
      // Using modern FCM HTTP v1 API endpoint
      final serverKey = 'BIYxoJ3AF07UZfws8VluPeYARV_d18q6F0KOzi5cgD0ByN6Bxp94Q7fYSc_lyOw2uNROOJVGvN4bG7lZABwPiWE';
      final url = Uri.parse('https://fcm.googleapis.com/v1/projects/sers-6c7fb/messages:send?key=$serverKey');
      
      final headers = {
        'Content-Type': 'application/json',
      };
      
      final body = {
        'message': {
          'token': fcmToken,
          'notification': {
            'title': '🚨 Emergency Alert',
            'body': '$senderName needs help! $emergencyType',
          },
          'data': {
            'type': 'emergency_alert',
            'alertId': alertId,
            'senderName': senderName,
            'emergencyType': emergencyType,
          },
          'android': {
            'priority': 'high',
            'notification': {
              'channel_id': 'emergency_channel',
              'sound': 'emergency',
            },
          },
        },
      };
      
      print('🔔 [FCM] FCM send started');
      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(body),
      );
      
      print('🔔 [FCM] FCM response status: ${response.statusCode}');
      print('🔔 [FCM] FCM response body: ${response.body}');
      
      if (response.statusCode == 200) {
        print('✅ [FCM] FCM send success');
      } else {
        print('❌ [FCM] FCM send failed: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('❌ [FCM] Error sending FCM notification: $e');
    }
  }

  // Get user's emergency contacts
  Future<List<Map<String, dynamic>>> getEmergencyContacts(String uid) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('emergencyContacts')
          .get();
      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      print('Error getting emergency contacts: $e');
      return [];
    }
  }

  // Get user by phone number
  Future<Map<String, dynamic>?> getUserByPhone(String phone) async {
    try {
      // Normalize phone number by removing spaces, dashes, and special characters
      // Keep only digits and + sign
      final normalizedPhone = phone.replaceAll(RegExp(r'[\s\-()]'), '');
      
      print('🔍 [LOOKUP] Looking up user with phone: $phone (normalized: $normalizedPhone)');
      
      // Try exact match first
      final querySnapshot = await _firestore
          .collection('users')
          .where('phone', isEqualTo: normalizedPhone)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final userData = querySnapshot.docs.first.data();
        userData['uid'] = querySnapshot.docs.first.id;
        print('✅ [LOOKUP] Found user with exact match: ${userData['uid']}');
        return userData;
      }
      
      // Try without country code (remove +91)
      if (normalizedPhone.startsWith('+91')) {
        final phoneWithoutCountry = normalizedPhone.substring(3);
        print('🔍 [LOOKUP] Trying without country code: $phoneWithoutCountry');
        
        final querySnapshot2 = await _firestore
            .collection('users')
            .where('phone', isEqualTo: phoneWithoutCountry)
            .limit(1)
            .get();

        if (querySnapshot2.docs.isNotEmpty) {
          final userData = querySnapshot2.docs.first.data();
          userData['uid'] = querySnapshot2.docs.first.id;
          print('✅ [LOOKUP] Found user without country code: ${userData['uid']}');
          return userData;
        }
      }
      
      // Try with country code if not present
      if (!normalizedPhone.startsWith('+91') && normalizedPhone.length == 10) {
        final phoneWithCountry = '+91$normalizedPhone';
        print('🔍 [LOOKUP] Trying with country code: $phoneWithCountry');
        
        final querySnapshot3 = await _firestore
            .collection('users')
            .where('phone', isEqualTo: phoneWithCountry)
            .limit(1)
            .get();

        if (querySnapshot3.docs.isNotEmpty) {
          final userData = querySnapshot3.docs.first.data();
          userData['uid'] = querySnapshot3.docs.first.id;
          print('✅ [LOOKUP] Found user with country code: ${userData['uid']}');
          return userData;
        }
      }
      
      print('❌ [LOOKUP] No user found for phone: $normalizedPhone');
      return null;
    } catch (e) {
      print('❌ [LOOKUP] Error getting user by phone: $e');
      return null;
    }
  }

  // Mark alert as received
  Future<void> markAlertAsReceived(String alertId) async {
    try {
      await _firestore.collection('alerts').doc(alertId).update({
        'receivedStatus': true,
        'receivedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error marking alert as received: $e');
      throw e;
    }
  }

  // Get alerts for current user
  Future<List<Map<String, dynamic>>> getUserAlerts(String uid) async {
    try {
      final snapshot = await _firestore
          .collection('alerts')
          .where('receiverUids', arrayContains: uid)
          .orderBy('timestamp', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting user alerts: $e');
      return [];
    }
  }

  // Create blood request
  Future<String> createBloodRequest({
    required String requesterUid,
    required String requesterName,
    required String requesterPhone,
    required String patientName,
    required String bloodGroup,
    required String hospitalAddress,
  }) async {
    try {
      final requestRef = await _firestore.collection('bloodRequests').add({
        'requesterUid': requesterUid,
        'requesterName': requesterName,
        'requesterPhone': requesterPhone,
        'patientName': patientName,
        'bloodGroup': bloodGroup,
        'hospitalAddress': hospitalAddress,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'active',
      });
      return requestRef.id;
    } catch (e) {
      print('Error creating blood request: $e');
      throw e;
    }
  }

  // Get donors by blood group
  Future<List<Map<String, dynamic>>> getDonorsByBloodGroup(String bloodGroup) async {
    try {
      final snapshot = await _firestore
          .collection('donors')
          .where('bloodGroup', isEqualTo: bloodGroup)
          .get();
      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      print('Error getting donors by blood group: $e');
      return [];
    }
  }

  // Accept blood request
  Future<String> acceptBloodRequest({
    required String requestId,
    required String donorUid,
    required String donorName,
    required String donorPhone,
    required String bloodGroup,
    required String requesterUid,
  }) async {
    try {
      final responseRef = await _firestore.collection('bloodResponses').add({
        'requestId': requestId,
        'donorUid': donorUid,
        'donorName': donorName,
        'donorPhone': donorPhone,
        'bloodGroup': bloodGroup,
        'requesterUid': requesterUid,
        'acceptedAt': FieldValue.serverTimestamp(),
        'status': 'accepted',
      });
      return responseRef.id;
    } catch (e) {
      print('Error accepting blood request: $e');
      throw e;
    }
  }

  // Cancel blood request
  Future<void> cancelBloodRequest(String requestId) async {
    try {
      await _firestore.collection('bloodRequests').doc(requestId).update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error cancelling blood request: $e');
      throw e;
    }
  }

  // Get blood requests for current user
  Future<List<Map<String, dynamic>>> getUserBloodRequests(String uid) async {
    try {
      final snapshot = await _firestore
          .collection('bloodRequests')
          .where('requesterUid', isEqualTo: uid)
          .orderBy('timestamp', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting user blood requests: $e');
      return [];
    }
  }

  // Get blood responses for a request
  Future<List<Map<String, dynamic>>> getBloodResponses(String requestId) async {
    try {
      final snapshot = await _firestore
          .collection('bloodResponses')
          .where('requestId', isEqualTo: requestId)
          .orderBy('acceptedAt', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting blood responses: $e');
      return [];
    }
  }

  // Get blood requests for donor by blood group
  Future<List<Map<String, dynamic>>> getBloodRequestsForDonor(String bloodGroup) async {
    try {
      final snapshot = await _firestore
          .collection('bloodRequests')
          .where('bloodGroup', isEqualTo: bloodGroup)
          .where('status', isEqualTo: 'active')
          .orderBy('timestamp', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting blood requests for donor: $e');
      return [];
    }
  }

  // Create emotional support alert
  Future<String> createEmotionalSupportAlert({
    required String senderUid,
    required String senderName,
    required String senderPhone,
    required String senderBloodGroup,
    String? senderProfileImage,
    required String supportMessage,
    Map<String, dynamic>? location,
  }) async {
    try {
      // Get emergency contacts
      final emergencyContacts = await getEmergencyContacts(senderUid);
      final receiverUids = emergencyContacts.map((c) => c['uid'] as String).toList();

      final alertRef = await _firestore.collection('emotionalSupportAlerts').add({
        'senderUid': senderUid,
        'senderName': senderName,
        'senderPhone': senderPhone,
        'senderBloodGroup': senderBloodGroup,
        'senderProfileImage': senderProfileImage,
        'supportMessage': supportMessage,
        'location': location,
        'receiverUids': receiverUids,
        'timestamp': FieldValue.serverTimestamp(),
        'receivedStatus': false,
      });
      return alertRef.id;
    } catch (e) {
      print('Error creating emotional support alert: $e');
      throw e;
    }
  }

  // Get emotional support alerts for current user
  Future<List<Map<String, dynamic>>> getEmotionalSupportAlerts(String uid) async {
    try {
      final snapshot = await _firestore
          .collection('emotionalSupportAlerts')
          .where('receiverUids', arrayContains: uid)
          .orderBy('timestamp', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting emotional support alerts: $e');
      return [];
    }
  }

  // Mark emotional support alert as received
  Future<void> markEmotionalSupportAlertAsReceived(String alertId) async {
    try {
      await _firestore.collection('emotionalSupportAlerts').doc(alertId).update({
        'receivedStatus': true,
        'receivedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error marking emotional support alert as received: $e');
      throw e;
    }
  }
}
