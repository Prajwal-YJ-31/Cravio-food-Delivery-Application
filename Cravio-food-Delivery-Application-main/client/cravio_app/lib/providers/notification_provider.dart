import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/notification_model.dart';

class NotificationProvider with ChangeNotifier {
  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;

  NotificationProvider() {
    _loadNotifications();
  }

  void addNotification(NotificationModel notification) {
    // Check if notification with same ID already exists
    final existingIndex = _notifications.indexWhere((n) => n.id == notification.id);
    if (existingIndex >= 0) {
      // Update existing notification
      _notifications[existingIndex] = notification;
    } else {
      // Add new notification
      _notifications.insert(0, notification);
      if (!notification.isRead) {
        _unreadCount++;
      }
    }

    _saveNotifications();
    notifyListeners();
  }

  void markAsRead(String notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index >= 0 && !_notifications[index].isRead) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      _unreadCount = _unreadCount > 0 ? _unreadCount - 1 : 0;
      _saveNotifications();
      notifyListeners();
    }
  }

  void markAllAsRead() {
    bool hasUnread = _notifications.any((n) => !n.isRead);
    if (hasUnread) {
      _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
      _unreadCount = 0;
      _saveNotifications();
      notifyListeners();
    }
  }

  void deleteNotification(String notificationId) {
    final notification = _notifications.firstWhere((n) => n.id == notificationId);
    _notifications.removeWhere((n) => n.id == notificationId);
    if (!notification.isRead) {
      _unreadCount = _unreadCount > 0 ? _unreadCount - 1 : 0;
    }
    _saveNotifications();
    notifyListeners();
  }

  void clearAllNotifications() {
    _notifications.clear();
    _unreadCount = 0;
    _saveNotifications();
    notifyListeners();
  }

  Future<void> _loadNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final notificationsJson = prefs.getStringList('notifications') ?? [];

      _notifications = notificationsJson
          .map((json) => NotificationModel.fromJson(jsonDecode(json)))
          .toList()
          .where((notification) {
            // Filter out notifications older than 30 days
            final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
            return notification.timestamp.isAfter(thirtyDaysAgo);
          })
          .toList();

      // Sort by timestamp (newest first)
      _notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      // Calculate unread count
      _unreadCount = _notifications.where((n) => !n.isRead).length;

      notifyListeners();
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    }
  }

  Future<void> _saveNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final notificationsJson = _notifications
          .map((notification) => jsonEncode(notification.toJson()))
          .toList();

      await prefs.setStringList('notifications', notificationsJson);
    } catch (e) {
      debugPrint('Error saving notifications: $e');
    }
  }

  // Handle different types of notifications from socket
  void handleSocketNotification(Map<String, dynamic> data) {
    switch (data['type']) {
      case 'review_prompt':
        _handleReviewPromptNotification(data);
        break;
      default:
        _handleGeneralNotification(data);
    }
  }


  void _handleReviewPromptNotification(Map<String, dynamic> data) {
    final notification = NotificationModel(
      id: 'review_prompt_${data['orderId']}_${DateTime.now().millisecondsSinceEpoch}',
      type: 'review_prompt',
      title: 'Review Your Order',
      message: data['message'] ?? 'Please share your experience with your recent order.',
      data: data,
      timestamp: DateTime.now(),
      isRead: false,
    );
    addNotification(notification);
  }

  void _handleGeneralNotification(Map<String, dynamic> data) {
    final notification = NotificationModel(
      id: 'general_${DateTime.now().millisecondsSinceEpoch}',
      type: data['type'] ?? 'general',
      title: data['title'] ?? 'Notification',
      message: data['message'] ?? '',
      data: data,
      timestamp: DateTime.now(),
      isRead: false,
    );
    addNotification(notification);
  }
}