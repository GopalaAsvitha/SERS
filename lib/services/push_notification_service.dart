import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:vibration/vibration.dart';
import '../services/emergency_audio_service.dart';

class PushNotificationService {
  static final PushNotificationService _instance = PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final EmergencyAudioService _audioService = EmergencyAudioService();
  
  // Callbacks for handling incoming messages
  Function(Map<String, dynamic>)? onAlertReceived;
  Function(Map<String, dynamic>)? onBloodRequestReceived;
  Function(Map<String, dynamic>)? onDonorAcceptedReceived;
  Function(Map<String, dynamic>)? onEmotionalSupportReceived;

  Future<void> initialize() async {
    print('🔔 [FCM] Initializing Push Notification Service...');
    
    // Request notification permissions
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: true,
      provisional: false,
      sound: true,
    );

    print('🔔 [FCM] Notification permission status: ${settings.authorizationStatus}');
    print('🔔 [FCM] Alert permission: ${settings.alert}');
    print('🔔 [FCM] Sound permission: ${settings.sound}');
    print('🔔 [FCM] Badge permission: ${settings.badge}');

    // Get FCM token
    String? token = await _messaging.getToken();
    print('🔔 [FCM] FCM Token generated: $token');
    print('🔔 [FCM] Token length: ${token?.length ?? 0}');

    if (token == null || token.isEmpty) {
      print('❌ [FCM] ERROR: FCM token is null or empty!');
    } else {
      print('✅ [FCM] FCM token generated successfully');
    }

    // Configure foreground message handling
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    print('🔔 [FCM] Foreground message handler configured');

    // Configure background message handling
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
    print('🔔 [FCM] Background message handler configured');

    // Configure background message handler (must be top-level function)
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    print('🔔 [FCM] Background message handler (terminated) configured');
    
    print('✅ [FCM] Push Notification Service initialized');
  }

  void _handleForegroundMessage(RemoteMessage message) {
    print('🔔 [FCM] Received foreground message: ${message.messageId}');
    print('🔔 [FCM] Notification title: ${message.notification?.title}');
    print('🔔 [FCM] Notification body: ${message.notification?.body}');
    print('🔔 [FCM] Data payload: ${message.data}');

    // Extract data from message
    if (message.data.isNotEmpty) {
      final data = Map<String, dynamic>.from(message.data);
      final type = data['type'] as String?;
      print('🔔 [FCM] Message type: $type');
      
      if (type == 'emergency_alert') {
        print('🔔 [FCM] Processing emergency alert...');
        // Start emergency alert (ringtone + vibration)
        _startEmergencyAlert();
        
        // Notify app to show alert screen
        if (onAlertReceived != null) {
          print('🔔 [FCM] Calling onAlertReceived callback');
          onAlertReceived!(data);
        } else {
          print('❌ [FCM] ERROR: onAlertReceived callback is null!');
        }
      } else if (type == 'blood_request') {
        print('🔔 [FCM] Processing blood request...');
        // Start emergency alert for blood request
        _startEmergencyAlert();
        
        // Notify app to show blood request alert screen
        if (onBloodRequestReceived != null) {
          print('🔔 [FCM] Calling onBloodRequestReceived callback');
          onBloodRequestReceived!(data);
        } else {
          print('❌ [FCM] ERROR: onBloodRequestReceived callback is null!');
        }
      } else if (type == 'donor_accepted') {
        print('🔔 [FCM] Processing donor accepted...');
        // Notify app to show donor accepted screen
        if (onDonorAcceptedReceived != null) {
          print('🔔 [FCM] Calling onDonorAcceptedReceived callback');
          onDonorAcceptedReceived!(data);
        } else {
          print('❌ [FCM] ERROR: onDonorAcceptedReceived callback is null!');
        }
      } else if (type == 'emotional_support') {
        print('🔔 [FCM] Processing emotional support alert...');
        // Start emergency alert for emotional support
        _startEmergencyAlert();
        
        // Notify app to show emotional support alert screen
        if (onEmotionalSupportReceived != null) {
          print('🔔 [FCM] Calling onEmotionalSupportReceived callback');
          onEmotionalSupportReceived!(data);
        } else {
          print('❌ [FCM] ERROR: onEmotionalSupportReceived callback is null!');
        }
      } else {
        print('⚠️ [FCM] Unknown message type: $type');
      }
    } else {
      print('⚠️ [FCM] Message data is empty');
    }
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    print('🔔 [FCM] Message opened from background: ${message.messageId}');
    print('🔔 [FCM] Notification title: ${message.notification?.title}');
    print('🔔 [FCM] Notification body: ${message.notification?.body}');
    print('🔔 [FCM] Data payload: ${message.data}');
    
    if (message.data.isNotEmpty) {
      final data = Map<String, dynamic>.from(message.data);
      final type = data['type'] as String?;
      print('🔔 [FCM] Message type: $type');
      
      if (type == 'emergency_alert' && onAlertReceived != null) {
        print('🔔 [FCM] Calling onAlertReceived callback');
        onAlertReceived!(data);
      } else if (type == 'blood_request' && onBloodRequestReceived != null) {
        print('🔔 [FCM] Calling onBloodRequestReceived callback');
        onBloodRequestReceived!(data);
      } else if (type == 'donor_accepted' && onDonorAcceptedReceived != null) {
        print('🔔 [FCM] Calling onDonorAcceptedReceived callback');
        onDonorAcceptedReceived!(data);
      } else if (type == 'emotional_support' && onEmotionalSupportReceived != null) {
        print('🔔 [FCM] Calling onEmotionalSupportReceived callback');
        onEmotionalSupportReceived!(data);
      }
    }
  }

  void _startEmergencyAlert() {
    // Start continuous vibration
    Vibration.vibrate(duration: 200);
    
    // Play emergency ringtone
    _audioService.startEmergencyAlert();
    
    // Repeat vibration
    Future.delayed(const Duration(milliseconds: 500), () {
      Vibration.vibrate(duration: 200);
    });
  }

  void stopEmergencyAlert() {
    Vibration.cancel();
    _audioService.stopEmergencyAlert();
  }

  Future<String?> getFCMToken() async {
    return await _messaging.getToken();
  }

  Future<void> subscribeToTopic(String topic) async {
    await _messaging.subscribeToTopic(topic);
    print('Subscribed to topic: $topic');
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    await _messaging.unsubscribeFromTopic(topic);
    print('Unsubscribed from topic: $topic');
  }
}

// Top-level background message handler (required by FCM)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('🔔 [FCM] Background message received (app terminated): ${message.messageId}');
  print('🔔 [FCM] Notification title: ${message.notification?.title}');
  print('🔔 [FCM] Notification body: ${message.notification?.body}');
  print('🔔 [FCM] Data payload: ${message.data}');
  
  // Note: Background message execution is limited
  // For full emergency alert functionality, the app needs to be in foreground
  // or use high-priority notifications with sound/vibration
  print('🔔 [FCM] Background message processed');
}
