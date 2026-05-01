import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {
  print('Background message: ${message.messageId}');
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Initialize notification service
  static Future<void> initialize() async {
    // Request permission
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Setup background handler
    FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler);

    // Save FCM token
    await saveToken();
  }

  // Save FCM token to Firestore
  static Future<void> saveToken() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final token = await _messaging.getToken();
      if (token == null) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'fcmToken': token});
    } catch (e) {
      print('Error saving token: $e');
    }
  }

  // Send notification to a specific user
  static Future<void> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .add({
        'userId': userId,
        'title': title,
        'body': body,
        'data': data ?? {},
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  // Send notification when application is approved/rejected
  static Future<void> sendApplicationStatusNotification({
    required String volunteerId,
    required String eventTitle,
    required String status,
  }) async {
    final isApproved = status == 'approved';
    await sendNotificationToUser(
      userId: volunteerId,
      title: isApproved
          ? '✅ Application Approved!'
          : '❌ Application Rejected',
      body: isApproved
          ? 'Your application for "$eventTitle" has been approved!'
          : 'Your application for "$eventTitle" was not selected.',
      data: {'type': 'application_status', 'status': status},
    );
  }

  // Send notification when new event is created
  static Future<void> sendNewEventNotification({
    required String eventTitle,
    required String category,
  }) async {
    try {
      final volunteers = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'volunteer')
          .get();

      for (var volunteer in volunteers.docs) {
        await sendNotificationToUser(
          userId: volunteer.id,
          title: '🎉 New Event Available!',
          body:
              'A new $category event "$eventTitle" is now available!',
          data: {'type': 'new_event'},
        );
      }
    } catch (e) {
      print('Error sending new event notification: $e');
    }
  }

  // Mark notification as read
  static Future<void> markAsRead(String notificationId) async {
    await FirebaseFirestore.instance
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  // Mark all notifications as read
  static Future<void> markAllAsRead(String userId) async {
    final unread = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in unread.docs) {
      await doc.reference.update({'isRead': true});
    }
  }
}