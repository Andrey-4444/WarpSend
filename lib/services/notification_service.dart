import 'package:flutter_local_notifications/flutter_local_notifications.dart';


class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const WindowsInitializationSettings initializationSettingsWindows =
        WindowsInitializationSettings(
          appName: 'Warp Send',
          appUserModelId: 'com.example.warp_send_second_attempt',
          guid: '12345678-1234-1234-1234-123456789012',
        );
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      windows: initializationSettingsWindows,
    );
    await _flutterLocalNotificationsPlugin.initialize(settings: initializationSettings);
    // Create default channel for Android 8.0+
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'file_channel', // id
      'File Transfer', // name
      description: 'Notifications for received files',
      importance: Importance.high,
    );
    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  Future<void> showFileReceived(String fileName, String filePath) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'file_channel',
      'File Transfer',
      channelDescription: 'Notifications for received files',
      importance: Importance.high,
      priority: Priority.high,
    );
    const WindowsNotificationDetails windowsPlatformChannelSpecifics =
        WindowsNotificationDetails();
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      windows: windowsPlatformChannelSpecifics,
    );
    
    await _flutterLocalNotificationsPlugin.show(
      id: 0,
      title: 'Файл получен',
      body: '"$fileName" сохранён в $filePath',
      notificationDetails: platformChannelSpecifics,
      payload: filePath,
    );
  }
}
