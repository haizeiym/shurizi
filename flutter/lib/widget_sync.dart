import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import 'types.dart';

const _androidWidgetQualifiedName = 'com.shurizi.shurizi.ShuriziWidgetProvider';
const _iosAppGroupId = 'group.com.shurizi.app';
const _iosWidgetName = 'ShuriziWidget';

bool get _supportsHomeWidget =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

Future<StreamSubscription<Uri?>?> initHomeWidgetLaunchListener(VoidCallback onAddTodo) async {
  if (!_supportsHomeWidget) return null;
  try {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await HomeWidget.setAppGroupId(_iosAppGroupId);
    }
    final initialUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
    if (initialUri?.host == 'add-todo') {
      Future<void>.delayed(const Duration(milliseconds: 350), onAddTodo);
    }
    return HomeWidget.widgetClicked.listen((uri) {
      if (uri?.host == 'add-todo') {
        onAddTodo();
      }
    });
  } catch (err, stack) {
    debugPrint('初始化桌面小组件监听失败: $err\n$stack');
    return null;
  }
}

Future<void> syncHomeWidget({
  required DayInfo day,
  required List<Todo> todos,
}) async {
  if (!_supportsHomeWidget) return;
  try {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await HomeWidget.setAppGroupId(_iosAppGroupId);
    }
    final pending = sortTodosByTime(todos.where((item) => !item.done));
    final dateText = '${day.month}月${day.day}日 · ${day.lunarTitle}';
    final festivalText = '距 ${day.festival.to} 还有 ${day.festival.days} 天';
    final festivalExtra = day.festival.extra ?? '';

    String formatLine(int idx) {
      if (idx >= pending.length) return '';
      final item = pending[idx];
      final due = item.dueDate;
      final prefix = due == null ? '• ' : '${due.month}/${due.day} ${formatTimeHms(due).substring(0, 5)}  ';
      return '$prefix${item.text}';
    }

    await Future.wait([
      HomeWidget.saveWidgetData<String>('widget_date', dateText),
      HomeWidget.saveWidgetData<String>('widget_festival', festivalText),
      HomeWidget.saveWidgetData<String>('widget_festival_extra', festivalExtra),
      HomeWidget.saveWidgetData<String>('widget_todo_1', formatLine(0)),
      HomeWidget.saveWidgetData<String>('widget_todo_2', formatLine(1)),
      HomeWidget.saveWidgetData<String>('widget_todo_3', formatLine(2)),
    ]);
    await HomeWidget.updateWidget(
      qualifiedAndroidName: _androidWidgetQualifiedName,
      iOSName: _iosWidgetName,
    );
  } catch (err, stack) {
    debugPrint('同步桌面小组件失败: $err\n$stack');
  }
}
