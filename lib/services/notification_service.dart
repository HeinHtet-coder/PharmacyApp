import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  static NotificationService get instance => _instance;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  NotificationService._();

  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    // v21: initialize() now takes a named `settings` parameter
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidSettings),
    );

    // Request permission on Android 13+
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> showLowStockWarning(String productName, int remainingStock) async {
    const androidDetails = AndroidNotificationDetails(
      'low_stock_channel',
      'Low Stock Alerts',
      channelDescription: 'Notifications when products run out of stock',
      importance: Importance.max,
      priority: Priority.high,
    );

    // v21: show() now takes named parameters
    await _plugin.show(
      id: productName.hashCode.abs() % 2147483647,
      title: 'Low Stock Alert',
      body: '$productName has only $remainingStock units left.',
      notificationDetails: const NotificationDetails(android: androidDetails),
    );
  }
}
