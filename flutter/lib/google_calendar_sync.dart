import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'types.dart';

const _channel = MethodChannel('com.shurizi.app/google_calendar');

bool get _supportsNativeCalendar =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

class CalendarSyncStatus {
  const CalendarSyncStatus({
    required this.supported,
    required this.granted,
    required this.calendarName,
    required this.isGoogle,
  });

  final bool supported;
  final bool granted;
  final String calendarName;
  final bool isGoogle;
}

Future<bool> requestGoogleCalendarPermission() async {
  if (!_supportsNativeCalendar) return false;
  try {
    final ok = await _channel.invokeMethod<bool>('requestPermission');
    return ok == true;
  } catch (err, stack) {
    debugPrint('申请日历权限失败: $err\n$stack');
    return false;
  }
}

Future<CalendarSyncStatus> getGoogleCalendarStatus() async {
  if (!_supportsNativeCalendar) {
    return const CalendarSyncStatus(supported: false, granted: false, calendarName: '', isGoogle: false);
  }
  try {
    final raw = await _channel.invokeMethod<Map<Object?, Object?>>('getStatus');
    return CalendarSyncStatus(
      supported: true,
      granted: raw?['granted'] == true,
      calendarName: raw?['calendarName'] is String ? raw!['calendarName'] as String : '',
      isGoogle: raw?['isGoogle'] == true,
    );
  } catch (err, stack) {
    debugPrint('读取日历状态失败: $err\n$stack');
    return const CalendarSyncStatus(supported: true, granted: false, calendarName: '', isGoogle: false);
  }
}

Future<String?> syncAddTodoToGoogleCalendar(Todo todo) async {
  if (!_supportsNativeCalendar || todo.dueDate == null) return null;
  try {
    var status = await getGoogleCalendarStatus();
    if (!status.granted) {
      final ok = await requestGoogleCalendarPermission();
      if (!ok) return null;
    }
    final start = todo.dueDate!;
    final end = start.add(const Duration(minutes: 15));
    return await _channel.invokeMethod<String>('addEvent', {
      'title': '数日子 · ${todo.text}',
      'startMillis': start.millisecondsSinceEpoch,
      'endMillis': end.millisecondsSinceEpoch,
      'description': '来自「数日子」待办同步',
    });
  } catch (err, stack) {
    debugPrint('同步添加至 Google 日历失败: $err\n$stack');
    return null;
  }
}

Future<bool> syncDeleteTodoFromGoogleCalendar(Todo todo) async {
  final eventId = todo.calendarEventId;
  if (!_supportsNativeCalendar || eventId == null || eventId.isEmpty) return false;
  try {
    final ok = await _channel.invokeMethod<bool>('deleteEvent', {'eventId': eventId});
    return ok == true;
  } catch (err, stack) {
    debugPrint('同步删除 Google 日历事件失败: $err\n$stack');
    return false;
  }
}
