import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'dart:async';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  IO.Socket? _socket;
  FlutterLocalNotificationsPlugin? _localNotifications;
  String? _userId;
  String? _accessToken;
  Function(String orderId)? onReviewPrompt;
  Function(Map<String, dynamic>)? onNotificationReceived;

  Future<void> initialize(String userId, String accessToken) async {
    _userId = userId;
    _accessToken = accessToken;

    // Initialize local notifications
    _localNotifications = FlutterLocalNotificationsPlugin();
    
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications!.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        // Handle notification tap
        if (response.payload != null) {
          final orderId = response.payload;
          if (orderId != null && onReviewPrompt != null) {
            onReviewPrompt!(orderId);
          }
        }
      },
    );

    // Request permissions
    await _requestPermissions();

    // Connect to socket
    _connectSocket();
  }

  Future<void> _requestPermissions() async {
    if (_localNotifications != null) {
      final androidPlugin = _localNotifications!.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
      }

      // iOS permissions are handled by DarwinInitializationSettings
    }
  }

  void _connectSocket() {
    if (_userId == null) return;

    try {
      // Get server URL - extract from API base URL (remove /api)
      // This should match your backend server URL
      const apiBaseUrl = 'https://cravio-xy2a.onrender.com/api';
      final serverUrl = apiBaseUrl.replaceAll('/api', '');
      
      _socket = IO.io(
        serverUrl,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .setExtraHeaders({
              'Authorization': 'Bearer $_accessToken',
            })
            .enableAutoConnect()
            .build(),
      );

      _socket!.onConnect((_) {
        print('[Socket] Connected');
        // Authenticate with user ID
        _socket!.emit('authenticate', {'userId': _userId});
      });

      _socket!.onDisconnect((_) {
        print('[Socket] Disconnected');
      });

      _socket!.onConnectError((error) {
        print('[Socket] Connection error: $error');
      });

      // Listen for review prompt notifications
      _socket!.on('review_prompt', (data) {
        print('[Socket] Received review prompt: $data');
        _handleReviewPrompt(data);
      });

      // Listen for general notifications
      _socket!.on('notification', (data) {
        print('[Socket] Received notification: $data');
        _handleGeneralNotification(data);
      });
    } catch (e) {
      print('[Socket] Error connecting: $e');
    }
  }

  Future<void> _handleReviewPrompt(Map<String, dynamic> data) async {
    final orderId = data['orderId'] as String?;
    final restaurantName = data['restaurantName'] as String? ?? 'Restaurant';
    final message = data['message'] as String? ?? 'Please review your order';

    if (orderId == null) return;

    // Show local notification
    await _showNotification(
      title: 'Review Your Order',
      body: message,
      payload: orderId,
    );

    // Trigger callback if set
    if (onReviewPrompt != null) {
      onReviewPrompt!(orderId);
    }

    // Pass to notification provider
    if (onNotificationReceived != null) {
      onNotificationReceived!(data);
    }
  }


  Future<void> _handleGeneralNotification(Map<String, dynamic> data) async {
    final title = data['title'] as String? ?? 'Notification';
    final message = data['message'] as String? ?? '';

    // Show local notification
    await _showNotification(
      title: title,
      body: message,
      payload: null,
    );

    // Pass to notification provider
    if (onNotificationReceived != null) {
      onNotificationReceived!(data);
    }
  }

  Future<void> _showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (_localNotifications == null) return;

    const androidDetails = AndroidNotificationDetails(
      'review_channel',
      'Review Notifications',
      channelDescription: 'Notifications for order review prompts',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications!.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  void setReviewPromptCallback(Function(String orderId) callback) {
    onReviewPrompt = callback;
  }

  void setNotificationCallback(Function(Map<String, dynamic>) callback) {
    onNotificationReceived = callback;
  }
}
























