import 'dart:async';
import 'dart:convert';
import 'navigation_service.dart';
import '../../di/service _locator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:test_app/core/services/data/session_service.dart';
import '../../domain/data_sources/firestore/firestore_service.dart';
import 'package:test_app/core/services/domain/i_notification_service.dart';
import 'package:test_app/features/home/presentation/cubits/home_cubit.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:test_app/features/conversation/presentation/screens/conversation_screen.dart';


class NotificationService implements INotificationService {
  // Singleton (نُبقيه للتوافق مع الكود الأصلي).
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // ---- الحقول الأصلية ----
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  StreamSubscription? _messagesSubscription;

  bool _initialized = false;
  static const _dataKey = 'data';
  static const _docIdKey = 'docId';
  late FirestoreService _dataSource;
  late SessionService _sessionService;

  // ==================== العقد العام ====================

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      _initializeDependencies();
      await _setupFirebase();
      await _setupLocalNotifications();
      _setupInteractedMessage();
      await _setupBackgroundMessageHandler();
      _initialized = true;
    } catch (e) {
      debugPrint('Error initializing NotificationService: $e');
      rethrow;
    }
  }

  @override
  Future<void> handleInitialMessage() async {
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      handleNotification(initialMessage.data);
    }
  }

  @override
  Future<void> sendMessage(Map<String, dynamic> data) async {
    try {
      final senderName = data['userName'];
      final title = senderName;
      final body = data['text'] ?? 'You have a new message';

      await _showLocalNotification(
        title: title,
        body: body,
        payload: {_dataKey: data},
      );
    } catch (e) {
      debugPrint('Error sending interaction notification: $e');
    }
  }

  @override
  Future<void> subscribeToTopic(String topic) async {
    await _firebaseMessaging.subscribeToTopic(topic);
  }

  @override
  Future<void> unsubscribeFromTopic(String topic) async {
    await _firebaseMessaging.unsubscribeFromTopic(topic);
  }

  @override
  void handleNotification(Map<String, dynamic> dataMap) {
    try {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (NavigationService.currentState == null) {
          debugPrint('Navigator not ready yet');
          return;
        }
        final data = dataMap[_dataKey];
        final docId = data[_docIdKey];

        NavigationService.currentState?.push(
          MaterialPageRoute(
            builder: (context) {
              final friendsList = HomeCubit.get(context).friendsList;
              final matchingItem =
              friendsList!.where((item) => item.docId == docId);
              return ConversationScreen(
                lastMessageModel: matchingItem.first,
              );
            },
          ),
        );
      });
    } catch (e) {
      NavigationService.currentState?.push(
        MaterialPageRoute(
          builder: (context) => const Scaffold(
            body: Center(
              child: Text('An error occurred opening the conversation'),
            ),
          ),
        ),
      );
      debugPrint('Error handling notification payload: $e');
    }
  }

  // ==================== تفاصيل التنفيذ (خاصة) ====================

  void _initializeDependencies() {
    _dataSource = sl<FirestoreService>();
    _sessionService = sl<SessionService>();
  }

  Future<void> _setupFirebase() async {
    await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    final token = await _firebaseMessaging.getToken();
    debugPrint('FCM Token: $token');

    if (token != null && token.isNotEmpty) {
      await _saveTokenToFirestore(token);
    }

    _firebaseMessaging.onTokenRefresh.listen(_saveTokenToFirestore);
  }

  Future<void> _saveTokenToFirestore(String token) async {
    final uid = _sessionService.currentUid;

    if (uid.isEmpty) {
      debugPrint('⚠️ No logged-in user — deferring FCM token save');
      return;
    }

    try {

      await _dataSource.updateDoc(
          collectionPath: 'users',
          data: {'fcmToken': token},
          docId: _sessionService.currentUid
      );
      debugPrint('FCM token saved successfully');
    } catch (e) {
      debugPrint('Error saving FCM token: $e');
      rethrow;
    }
  }

  Future<void> _setupLocalNotifications() async {
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      final DarwinInitializationSettings initializationSettingsIOS =
      DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        notificationCategories: [
          DarwinNotificationCategory(
            'social_app_category',
            actions: <DarwinNotificationAction>[
              DarwinNotificationAction.plain(
                'id_1',
                'View',
                options: <DarwinNotificationActionOption>{
                  DarwinNotificationActionOption.foreground,
                },
              ),
            ],
          ),
        ],
      );

      final InitializationSettings initializationSettings =
      InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
        macOS: initializationSettingsIOS,
      );

      await _flutterLocalNotificationsPlugin.initialize(settings: initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse details) {
          if (details.payload != null) {
            handleNotification(jsonDecode(details.payload!));
          }
        },
      );
    } catch (e) {
      debugPrint('Error setting up local notifications: $e');
      rethrow;
    }
  }

  void _setupInteractedMessage() {
    _messagesSubscription =
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          debugPrint('Got a message whilst in the foreground!');
          debugPrint('Message data: ${message.data}');

          if (message.notification != null) {
            debugPrint(
                'Message also contained a notification: ${message
                    .notification}');
            _showNotification(message);
          }
        });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('Message opened from background: ${message.data}');
      handleNotification(message.data);
    });
  }

  Future<void> _setupBackgroundMessageHandler() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  Future<void> _showNotification(RemoteMessage message) async {
    try {
      const androidPlatformChannelSpecifics = AndroidNotificationDetails(
        'social_app_channel',
        'Social App Notifications',
        channelDescription: 'Channel for social app notifications',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        playSound: true,
      );

      const darwinNotificationDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        iOS: darwinNotificationDetails,
      );

      await _flutterLocalNotificationsPlugin.show(
        id: message.hashCode,
        title: message.notification?.title ?? 'New Notification',
        body: message.notification?.body ?? 'You have a new notification',
        notificationDetails: notificationDetails,
        payload: jsonEncode(message.data),
      );
    } catch (e) {
      debugPrint('Error showing notification: $e');
    }
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    required Map<String, dynamic> payload,
  }) async {
    try {
      final processedPayload = processPayload(payload);

      const androidPlatformChannelSpecifics = AndroidNotificationDetails(
        'social_app_channel',
        'Social App Notifications',
        channelDescription: 'Channel for social app notifications',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        playSound: true,
      );

      const darwinNotificationDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        iOS: darwinNotificationDetails,
      );

      await _flutterLocalNotificationsPlugin.show(
        id: DateTime
            .now()
            .millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: jsonEncode(processedPayload),
      );
    } catch (e) {
      debugPrint('Error showing local notification: $e');
      debugPrint('Stack trace: ${e.toString()}');
    }
  }

  @visibleForTesting
  Map<String, dynamic> processPayload(Map<String, dynamic> payload) {
    final processed = <String, dynamic>{};
    payload.forEach((key, value) {
      if (value is DateTime) {
        processed[key] = value.toIso8601String();
      } else if (value is Timestamp) {
        processed[key] = value.toDate().toIso8601String();
      } else if (value is Map<String, dynamic>) {
        processed[key] = processPayload(value);
      } else if (value is List) {
        processed[key] = value.map((item) {
          if (item is Map<String, dynamic>) {
            return processPayload(item);
          } else if (item is Timestamp) {
            return item.toDate().toIso8601String();
          } else if (item is DateTime) {
            return item.toIso8601String();
          }
          return item;
        }).toList();
      } else {
        processed[key] = value;
      }
    });
    return processed;
  }

  @override
  Future<void> handleBackgroundNotification(RemoteMessage message) async {
    await _setupBackgroundIsolate();
    handleNotification(message.data);
  }

  static Future<void> _setupBackgroundIsolate() async {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp();

    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
    DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings initializationSettings =
    InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await FlutterLocalNotificationsPlugin().initialize(settings: initializationSettings);
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("Handling a background message: ${message.messageId}");
  await NotificationService().handleBackgroundNotification(message);
}