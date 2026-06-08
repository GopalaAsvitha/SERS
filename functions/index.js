const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

// Cloud Function to send FCM notification to a specific user
exports.sendEmergencyNotification = functions.https.onCall(async (data, context) => {
  // Check if user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated to send notifications.'
    );
  }

  const { receiverUid, alertId, senderName, emergencyType } = data;

  // Validate required fields
  if (!receiverUid || !alertId || !senderName || !emergencyType) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Missing required fields: receiverUid, alertId, senderName, emergencyType'
    );
  }

  try {
    console.log(`[FCM] Sending notification to user: ${receiverUid}`);
    console.log(`[FCM] Alert ID: ${alertId}`);
    console.log(`[FCM] Sender: ${senderName}`);
    console.log(`[FCM] Emergency Type: ${emergencyType}`);

    // Get the user's FCM token from Firestore
    const userDoc = await admin.firestore().collection('users').doc(receiverUid).get();
    
    if (!userDoc.exists) {
      console.error(`[FCM] User ${receiverUid} does not exist`);
      throw new functions.https.HttpsError(
        'not-found',
        'Recipient user not found'
      );
    }

    const fcmToken = userDoc.data().fcmToken;
    
    if (!fcmToken || fcmToken === '') {
      console.error(`[FCM] No FCM token found for user ${receiverUid}`);
      throw new functions.https.HttpsError(
        'not-found',
        'Recipient has no FCM token'
      );
    }

    console.log(`[FCM] FCM token found: ${fcmToken.substring(0, 20)}...`);

    // Send FCM notification
    const message = {
      token: fcmToken,
      notification: {
        title: '🚨 Emergency Alert',
        body: `${senderName} needs help! ${emergencyType}`,
      },
      data: {
        type: 'emergency_alert',
        alertId: alertId,
        senderName: senderName,
        emergencyType: emergencyType,
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'emergency_channel',
          sound: 'emergency',
        },
      },
    };

    const response = await admin.messaging().send(message);
    console.log(`[FCM] Notification sent successfully: ${response}`);
    
    return { success: true, messageId: response };
  } catch (error) {
    console.error(`[FCM] Error sending notification: ${error}`);
    throw new functions.https.HttpsError(
      'internal',
      error.message
    );
  }
});
