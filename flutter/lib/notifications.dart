import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'types.dart';

const _androidChannelId = 'shurizi_todo_reminders';
const _androidChannelName = '待办提醒';
const _androidChannelDescription = '待办事件到点提醒通知';

final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
bool _initialized = false;

bool get _isMobileNative =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

int _notificationIdFor(String todoId) => todoId.hashCode & 0x7fffffff;

void _configureLocalTimeZone() {
  tz_data.initializeTimeZones();
  final offset = DateTime.now().timeZoneOffset;
  for (final location in tz.timeZoneDatabase.locations.values) {
    if (location.currentTimeZone.offset == offset) {
      tz.setLocalLocation(location);
      return;
    }
  }
  tz.setLocalLocation(tz.UTC);
}

Future<void> initNotifications() async {
  if (!_isMobileNative || _initialized) return;
  try {
    _configureLocalTimeZone();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );
    await _plugin.initialize(settings: settings);

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      await ios?.requestPermissions(alert: true, badge: true, sound: true);
    }
    _initialized = true;
  } catch (err, stack) {
    debugPrint('初始化本地通知失败: $err\n$stack');
  }
}

NotificationDetails _todoNotificationDetails() {
  return const NotificationDetails(
    android: AndroidNotificationDetails(
      _androidChannelId,
      _androidChannelName,
      channelDescription: _androidChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentBadge: true,
      presentSound: true,
    ),
  );
}

Future<void> scheduleTodoNotification(Todo todo) async {
  if (!_isMobileNative) return;
  if (!_initialized) await initNotifications();
  if (!_initialized) return;

  final id = _notificationIdFor(todo.id);
  final due = todo.dueDate;
  if (todo.done || due == null || !due.isAfter(DateTime.now())) {
    await cancelTodoNotification(todo.id);
    return;
  }

  final scheduled = tz.TZDateTime.from(due, tz.local);
  final details = _todoNotificationDetails();
  try {
    await _plugin.zonedSchedule(
      id: id,
      title: '数日子 · 待办提醒',
      body: todo.text,
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: todo.id,
    );
  } catch (err) {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: '数日子 · 待办提醒',
        body: todo.text,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: todo.id,
      );
    } catch (fallbackErr, stack) {
      debugPrint('调度待办通知失败: $err / $fallbackErr\n$stack');
    }
  }
}

Future<void> cancelTodoNotification(String todoId) async {
  if (!_isMobileNative || !_initialized) return;
  try {
    await _plugin.cancel(id: _notificationIdFor(todoId));
  } catch (err, stack) {
    debugPrint('取消待办通知失败: $err\n$stack');
  }
}

Future<void> syncTodoNotifications(List<Todo> todos) async {
  if (!_isMobileNative) return;
  if (!_initialized) await initNotifications();
  if (!_initialized) return;
  for (final todo in todos) {
    await scheduleTodoNotification(todo);
  }
}
