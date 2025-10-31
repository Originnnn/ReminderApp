import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'dart:async';
import 'dart:html' as html;
import 'package:flutter/foundation.dart';

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: ReminderApp(),
    );
  }
}

class ReminderApp extends StatefulWidget {
  @override
  _ReminderAppState createState() => _ReminderAppState();
}

class _ReminderAppState extends State<ReminderApp> {
  // Plugin để quản lý thông báo cục bộ
  FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  // Controller để quản lý text input
  TextEditingController _reminderController = TextEditingController();

  // Biến lưu thời gian đã chọn
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    // Khởi tạo thông báo khi ứng dụng bắt đầu
    _initializeNotifications();
  }

  // Hàm khởi tạo flutter_local_notifications
  void _initializeNotifications() async {
    tz.initializeTimeZones(); // Khởi tạo timezone
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // Request permissions
    if (kIsWeb) {
      await html.Notification.requestPermission();
    }
  }

  // Hàm chọn thời gian sử dụng TimePicker
  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  // Hàm đặt nhắc nhở và lập lịch thông báo
  void _scheduleReminder() async {
    // Kiểm tra nếu chưa nhập nội dung hoặc chưa chọn thời gian
    if (_reminderController.text.isEmpty || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Vui lòng nhập nội dung và chọn thời gian')),
      );
      return;
    }

    // Tạo thời gian lập lịch dựa trên ngày hiện tại và thời gian đã chọn
    DateTime now = DateTime.now();
    DateTime scheduledTime = DateTime(
        now.year, now.month, now.day, _selectedTime!.hour, _selectedTime!.minute);

    // Nếu thời gian đã chọn đã qua, đặt cho ngày mai
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(Duration(days: 1));
    }

    Duration delay = scheduledTime.difference(now);

    // Cấu hình chi tiết thông báo
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'reminder_channel', // ID kênh
      'Reminders', // Tên kênh
      channelDescription: 'Channel for reminder notifications',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    if (!kIsWeb) {
      // Lập lịch thông báo sử dụng zonedSchedule trên mobile
      await flutterLocalNotificationsPlugin.zonedSchedule(
        0, // ID thông báo
        'Nhắc nhở', // Tiêu đề
        _reminderController.text, // Nội dung
        tz.TZDateTime.from(scheduledTime, tz.local), // Thời gian
        platformChannelSpecifics,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } else {
      // Trên Web, dùng Timer để simulate
      Timer(delay, () async {
        print('Timer triggered, showing notification');
        await flutterLocalNotificationsPlugin.show(
          0,
          'Nhắc nhở',
          _reminderController.text,
          platformChannelSpecifics,
        );
        // Hiển thị snackbar để confirm
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Thông báo đã hiển thị!')),
        );
      });
    }

    // Hiển thị snackbar xác nhận
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Nhắc nhở đã được đặt thành công!')),
    );

    // Xóa nội dung sau khi đặt nhắc nhở
    _reminderController.clear();
    setState(() {
      _selectedTime = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Ứng dụng Nhắc nhở'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // TextField để nhập nội dung nhắc nhở
            TextField(
              controller: _reminderController,
              decoration: InputDecoration(
                labelText: 'Nội dung nhắc nhở',
              ),
            ),
            SizedBox(height: 16),
            // Nút chọn thời gian
            ElevatedButton(
              onPressed: () => _selectTime(context),
              child: Text(_selectedTime == null
                  ? 'Chọn thời gian'
                  : 'Thời gian: ${_selectedTime!.format(context)}'),
            ),
            SizedBox(height: 16),
            // Nút đặt nhắc nhở
            ElevatedButton(
              onPressed: _scheduleReminder,
              child: Text('Đặt nhắc nhở'),
            ),
          ],
        ),
      ),
    );
  }
}