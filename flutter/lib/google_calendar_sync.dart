import 'dart:async';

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

class CalendarSyncResult {
  const CalendarSyncResult({
    required this.ok,
    required this.message,
    this.eventId,
    this.skipped = false,
  });

  final bool ok;
  final String message;
  final String? eventId;
  final bool skipped;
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

Future<CalendarSyncResult> syncAddTodoToGoogleCalendar(Todo todo) async {
  if (!_supportsNativeCalendar || todo.dueDate == null) {
    return const CalendarSyncResult(ok: false, message: '', skipped: true);
  }
  try {
    final status = await getGoogleCalendarStatus();
    if (!status.granted) {
      final ok = await requestGoogleCalendarPermission();
      if (!ok) {
        return const CalendarSyncResult(ok: false, message: 'Google 日历同步失败：未授予日历权限');
      }
    }
    final start = todo.dueDate!;
    final end = start.add(const Duration(minutes: 15));
    final raw = await _channel.invokeMethod<Map<Object?, Object?>>('addEvent', {
      'title': '数日子 · ${todo.text}',
      'startMillis': start.millisecondsSinceEpoch,
      'endMillis': end.millisecondsSinceEpoch,
      'description': '来自「数日子」待办同步',
    });
    final ok = raw?['ok'] == true;
    final eventId = raw?['eventId'] is String ? raw!['eventId'] as String : null;
    if (ok && eventId != null && eventId.isNotEmpty) {
      final calName = raw?['calendarName'] is String ? raw!['calendarName'] as String : '';
      final isGoogle = raw?['isGoogle'] == true;
      final prefix = isGoogle ? 'Google 日历' : '系统日历';
      final suffix = calName.isEmpty ? '' : '（$calName）';
      return CalendarSyncResult(
        ok: true,
        eventId: eventId,
        message: '已同步至$prefix$suffix',
      );
    }
    final errMsg = raw?['error'] is String && (raw!['error'] as String).isNotEmpty
        ? raw['error'] as String
        : '未知错误';
    return CalendarSyncResult(ok: false, message: 'Google 日历同步失败：$errMsg');
  } catch (err, stack) {
    debugPrint('同步添加至 Google 日历失败: $err\n$stack');
    return const CalendarSyncResult(ok: false, message: 'Google 日历同步失败，请检查日历权限与账户');
  }
}

Future<CalendarSyncResult> syncDeleteTodoFromGoogleCalendar(Todo todo) async {
  final eventId = todo.calendarEventId;
  if (!_supportsNativeCalendar || eventId == null || eventId.isEmpty) {
    return const CalendarSyncResult(ok: false, message: '', skipped: true);
  }
  try {
    final raw = await _channel.invokeMethod<Map<Object?, Object?>>('deleteEvent', {'eventId': eventId});
    final ok = raw?['ok'] == true;
    if (ok) {
      return const CalendarSyncResult(ok: true, message: '已同步从日历移除');
    }
    final errMsg = raw?['error'] is String && (raw!['error'] as String).isNotEmpty
        ? raw['error'] as String
        : '未找到对应日程';
    return CalendarSyncResult(ok: false, message: '日历移除失败：$errMsg');
  } catch (err, stack) {
    debugPrint('同步删除 Google 日历事件失败: $err\n$stack');
    return const CalendarSyncResult(ok: false, message: '日历移除失败，请检查日历权限');
  }
}

class BatchCalendarSyncResult {
  const BatchCalendarSyncResult({
    required this.ok,
    required this.message,
    required this.todos,
    required this.remainingDeleteIds,
  });

  final bool ok;
  final String message;
  final List<Todo> todos;
  final List<String> remainingDeleteIds;
}

Future<BatchCalendarSyncResult> syncAllTodosWithGoogleCalendar({
  required List<Todo> todos,
  required List<String> pendingDeleteEventIds,
  Duration timeout = const Duration(seconds: 15),
}) async {
  if (!_supportsNativeCalendar) {
    return BatchCalendarSyncResult(
      ok: false,
      message: '当前平台不支持 Google 日历同步（请在 Android / iOS 设备上使用）',
      todos: todos,
      remainingDeleteIds: pendingDeleteEventIds,
    );
  }

  Future<BatchCalendarSyncResult> run() async {
    final status = await getGoogleCalendarStatus();
    if (!status.granted) {
      final granted = await requestGoogleCalendarPermission();
      if (!granted) {
        return BatchCalendarSyncResult(
          ok: false,
          message: '同步失败：未授予日历权限',
          todos: todos,
          remainingDeleteIds: pendingDeleteEventIds,
        );
      }
    }

    var addedCount = 0;
    var removedCount = 0;
    String? firstError;

    // 1. 清理离线/关闭自动同步期间已删除待办对应的日历事件
    final remainingDeletes = <String>[];
    for (final eventId in pendingDeleteEventIds) {
      final res = await syncDeleteTodoFromGoogleCalendar(
        Todo(id: '', text: '', done: true, calendarEventId: eventId),
      );
      if (res.ok) {
        removedCount += 1;
      } else {
        remainingDeletes.add(eventId);
        firstError ??= res.message;
      }
    }

    // 2. 同步当前所有待办（未完成写入，已完成移除）
    final nextTodos = <Todo>[];
    for (final item in todos) {
      if (!item.done && item.dueDate != null && (item.calendarEventId == null || item.calendarEventId!.isEmpty)) {
        final res = await syncAddTodoToGoogleCalendar(item);
        if (res.ok && res.eventId != null) {
          addedCount += 1;
          nextTodos.add(item.copyWith(calendarEventId: res.eventId));
        } else {
          firstError ??= res.message;
          nextTodos.add(item);
        }
      } else if (item.done && item.calendarEventId != null && item.calendarEventId!.isNotEmpty) {
        final res = await syncDeleteTodoFromGoogleCalendar(item);
        if (res.ok) {
          removedCount += 1;
          nextTodos.add(item.copyWith(clearCalendarEventId: true));
        } else {
          firstError ??= res.message;
          nextTodos.add(item);
        }
      } else {
        nextTodos.add(item);
      }
    }

    if (firstError != null) {
      return BatchCalendarSyncResult(
        ok: false,
        message: firstError,
        todos: nextTodos,
        remainingDeleteIds: remainingDeletes,
      );
    }

    final summary = (addedCount == 0 && removedCount == 0)
        ? '同步成功，日历已是最新状态'
        : '同步成功：新增 $addedCount 项，移除 $removedCount 项';
    return BatchCalendarSyncResult(
      ok: true,
      message: summary,
      todos: nextTodos,
      remainingDeleteIds: remainingDeletes,
    );
  }

  try {
    return await run().timeout(timeout);
  } on TimeoutException {
    return BatchCalendarSyncResult(
      ok: false,
      message: '同步超时（超过 ${timeout.inSeconds} 秒），请稍后重试',
      todos: todos,
      remainingDeleteIds: pendingDeleteEventIds,
    );
  } catch (err, stack) {
    debugPrint('手动同步 Google 日历异常: $err\n$stack');
    return BatchCalendarSyncResult(
      ok: false,
      message: '同步失败，请检查日历权限与网络状态',
      todos: todos,
      remainingDeleteIds: pendingDeleteEventIds,
    );
  }
}
