class Todo {
  const Todo({
    required this.id,
    required this.text,
    required this.done,
    this.dueDate,
    this.calendarEventId,
  });

  final String id;
  final String text;
  final bool done;
  final DateTime? dueDate;
  final String? calendarEventId;

  Todo copyWith({
    bool? done,
    String? calendarEventId,
    bool clearCalendarEventId = false,
  }) =>
      Todo(
        id: id,
        text: text,
        done: done ?? this.done,
        dueDate: dueDate,
        calendarEventId: clearCalendarEventId ? null : (calendarEventId ?? this.calendarEventId),
      );

  Map<String, Object> toJson() => {
        'id': id,
        'text': text,
        'done': done,
        if (dueDate != null) 'dueDate': _ymdhms(dueDate!),
        'calendarEventId': ?calendarEventId,
      };

  static Todo? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final text = raw['text'];
    if (id is! String || text is! String) return null;
    return Todo(
      id: id,
      text: text,
      done: raw['done'] == true,
      dueDate: _parseDueDate(raw['dueDate']),
      calendarEventId: raw['calendarEventId'] is String ? raw['calendarEventId'] as String : null,
    );
  }
}

String _pad2(int value) => value.toString().padLeft(2, '0');

String _ymdhms(DateTime date) {
  return '${date.year}-${_pad2(date.month)}-${_pad2(date.day)} '
      '${_pad2(date.hour)}:${_pad2(date.minute)}:${_pad2(date.second)}';
}

DateTime? _parseDueDate(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  final segments = raw.trim().split(RegExp(r'[ T]'));
  final dateParts = segments[0].split('-');
  if (dateParts.length != 3) return null;
  final year = int.tryParse(dateParts[0]);
  final month = int.tryParse(dateParts[1]);
  final day = int.tryParse(dateParts[2]);
  if (year == null || month == null || day == null) return null;
  if (segments.length < 2) return DateTime(year, month, day);
  final timeParts = segments[1].split(':');
  final hour = timeParts.isNotEmpty ? int.tryParse(timeParts[0]) ?? 0 : 0;
  final minute = timeParts.length > 1 ? int.tryParse(timeParts[1]) ?? 0 : 0;
  final second = timeParts.length > 2 ? int.tryParse(timeParts[2]) ?? 0 : 0;
  return DateTime(year, month, day, hour, minute, second);
}

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

DateTime minAllowedDueDate([DateTime? now]) {
  final target = (now ?? DateTime.now()).add(const Duration(minutes: 5));
  return DateTime(target.year, target.month, target.day, target.hour, target.minute, target.second);
}

DateTime defaultDueDate([DateTime? now]) {
  final target = (now ?? DateTime.now()).add(const Duration(minutes: 10));
  return DateTime(target.year, target.month, target.day, target.hour, target.minute, target.second);
}

String formatDateOnly(DateTime date) => '${date.year}年${date.month}月${date.day}日';

String formatTimeHms(DateTime date) => '${_pad2(date.hour)}:${_pad2(date.minute)}:${_pad2(date.second)}';

String formatDueDate(DateTime date) => '${formatDateOnly(date)} ${formatTimeHms(date)}';

typedef TodoDateGroup = ({String key, String label, DateTime? date, List<Todo> items});

List<Todo> sortTodosByTime(Iterable<Todo> source, {bool descending = false}) {
  final list = source.toList()
    ..sort((a, b) {
      if (a.dueDate == null && b.dueDate == null) {
        return descending ? b.id.compareTo(a.id) : a.id.compareTo(b.id);
      }
      if (a.dueDate == null) return 1;
      if (b.dueDate == null) return -1;
      final cmp = descending ? b.dueDate!.compareTo(a.dueDate!) : a.dueDate!.compareTo(b.dueDate!);
      return cmp != 0 ? cmp : (descending ? b.id.compareTo(a.id) : a.id.compareTo(b.id));
    });
  return list;
}

List<TodoDateGroup> groupTodosByDate(List<Todo> sortedTodos, [DateTime? now]) {
  final today = dateOnly(now ?? DateTime.now());
  final map = <String, List<Todo>>{};
  final dates = <String, DateTime?>{};
  for (final item in sortedTodos) {
    final d = item.dueDate == null ? null : dateOnly(item.dueDate!);
    final key = d == null ? 'none' : '${d.year}-${_pad2(d.month)}-${_pad2(d.day)}';
    map.putIfAbsent(key, () => []).add(item);
    dates[key] = d;
  }
  return [
    for (final entry in map.entries)
      (
        key: entry.key,
        label: _formatDateChipLabel(dates[entry.key], today),
        date: dates[entry.key],
        items: entry.value,
      ),
  ];
}

String _formatDateChipLabel(DateTime? date, DateTime today) {
  if (date == null) return '未设日期';
  if (date.year == today.year && date.month == today.month && date.day == today.day) {
    return '今日';
  }
  if (date.year == today.year) {
    return '${date.month}月${date.day}日';
  }
  return '${date.year}年${date.month}月${date.day}日';
}

String? nearestDateKey(List<TodoDateGroup> groups, [DateTime? now]) {
  if (groups.isEmpty) return null;
  final today = dateOnly(now ?? DateTime.now());
  TodoDateGroup? best;
  int? bestDiff;
  for (final g in groups) {
    final d = g.date;
    if (d == null) continue;
    final diff = d.difference(today).inDays.abs();
    if (best == null ||
        diff < bestDiff! ||
        (diff == bestDiff && !d.isBefore(today) && best.date!.isBefore(today))) {
      best = g;
      bestDiff = diff;
    }
  }
  return best?.key ?? groups.first.key;
}

class Quote {
  const Quote({
    required this.schoolName,
    required this.text,
    required this.cite,
    this.singleLine = false,
    this.id,
    this.sourceUrl,
  });

  final String schoolName;
  final String text;
  final String cite;
  final bool singleLine;
  final String? id;
  final String? sourceUrl;

  Map<String, Object> toJson() => {
        'schoolName': schoolName,
        'text': text,
        'cite': cite,
        'id': ?id,
        'sourceUrl': ?sourceUrl,
      };

  static Quote? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final text = raw['text'];
    if (text is! String || text.trim().isEmpty) return null;
    final schoolName = raw['schoolName'] is String && (raw['schoolName'] as String).trim().isNotEmpty
        ? (raw['schoolName'] as String).trim()
        : '外链';
    final cite = raw['cite'] is String && (raw['cite'] as String).trim().isNotEmpty
        ? (raw['cite'] as String).trim()
        : '外部语录';
    return Quote(
      id: raw['id'] is String ? raw['id'] as String : null,
      sourceUrl: raw['sourceUrl'] is String ? raw['sourceUrl'] as String : null,
      schoolName: schoolName,
      text: text.trim(),
      cite: cite,
    );
  }
}

class TrackInfo {
  const TrackInfo({
    required this.from,
    required this.fromMeta,
    required this.to,
    required this.days,
    required this.progress,
    required this.toDate,
    required this.toMeta,
    this.isTransitionDay = false,
    this.fromExtra,
    this.extra,
  });

  final String from;
  final String fromMeta;
  final String to;
  final int days;
  final double progress;
  final DateTime toDate;
  final String toMeta;
  final bool isTransitionDay;
  final String? fromExtra;
  final String? extra;
}

class DayInfo {
  const DayInfo({
    required this.year,
    required this.month,
    required this.day,
    required this.weekLabel,
    required this.monthEnd,
    required this.animal,
    required this.animalIcon,
    required this.huangdiYear,
    required this.ganzhiLine,
    required this.lunarTitle,
    required this.restMark,
    required this.pengzu,
    required this.pengzuGan,
    required this.pengzuZhi,
    required this.festival,
    required this.term,
    required this.zodiac,
  });

  final int year;
  final int month;
  final int day;
  final String weekLabel;
  final int monthEnd;
  final String animal;
  final String animalIcon;
  final int huangdiYear;
  final String ganzhiLine;
  final String lunarTitle;
  final String restMark;
  final String pengzu;
  final String pengzuGan;
  final String pengzuZhi;
  final TrackInfo festival;
  final TrackInfo term;
  final TrackInfo zodiac;
}

class MonthDayCell {
  const MonthDayCell({
    required this.day,
    required this.weekday,
    required this.isToday,
    required this.lunarLabel,
    required this.restMark,
    this.festival,
    this.term,
  });

  final int day;
  final int weekday;
  final bool isToday;
  final String lunarLabel;
  final String restMark;
  final String? festival;
  final String? term;
}

class DayDetail {
  const DayDetail({
    required this.solarLabel,
    required this.weekLabel,
    required this.lunarLabel,
    required this.ganzhiLine,
    required this.animal,
    required this.animalIcon,
    required this.zodiac,
    required this.restMark,
    required this.festivals,
    required this.pengzu,
    required this.yi,
    required this.ji,
    required this.chongSha,
    required this.tianShen,
    required this.yueXiang,
    this.term,
  });

  final String solarLabel;
  final String weekLabel;
  final String lunarLabel;
  final String ganzhiLine;
  final String animal;
  final String animalIcon;
  final String zodiac;
  final String restMark;
  final List<String> festivals;
  final String? term;
  final String pengzu;
  final List<String> yi;
  final List<String> ji;
  final String chongSha;
  final String tianShen;
  final String yueXiang;
}

enum SurprisePage {
  calendar('日历卡片', '查看月历、节日节气与当日黄历'),
  createTodo('创建待办', '记下新待办并设定精确提醒时间'),
  completedTodos('已完成事件', '查看、恢复或清理已完成的待办'),
  quoteManager('外部语录管理', '设置外链下载、管理与删除外部语录'),
  settings('设置', '手势、主题色、版本信息与软件更新');

  const SurprisePage(this.label, this.subtitle);

  final String label;
  final String subtitle;

  static SurprisePage fromName(Object? raw, SurprisePage fallback) {
    if (raw is! String) return fallback;
    for (final item in values) {
      if (item.name == raw) return item;
    }
    return fallback;
  }
}

class AppSettings {
  const AppSettings({
    this.longPressPage,
    this.leftSwipePage = SurprisePage.settings,
    this.rightSwipePage = SurprisePage.completedTodos,
    this.themeId = 'cinnabar',
    this.customThemeColor,
    this.syncGoogleCalendar = false,
  });

  /// 为 null 时长按打开「全部页面预览列表」，否则直接打开指定页面
  final SurprisePage? longPressPage;
  final SurprisePage leftSwipePage;
  final SurprisePage rightSwipePage;
  final String themeId;
  final int? customThemeColor;
  final bool syncGoogleCalendar;

  AppSettings copyWith({
    SurprisePage? longPressPage,
    bool clearLongPressPage = false,
    SurprisePage? leftSwipePage,
    SurprisePage? rightSwipePage,
    String? themeId,
    int? customThemeColor,
    bool? syncGoogleCalendar,
  }) {
    return AppSettings(
      longPressPage: clearLongPressPage ? null : (longPressPage ?? this.longPressPage),
      leftSwipePage: leftSwipePage ?? this.leftSwipePage,
      rightSwipePage: rightSwipePage ?? this.rightSwipePage,
      themeId: themeId ?? this.themeId,
      customThemeColor: customThemeColor ?? this.customThemeColor,
      syncGoogleCalendar: syncGoogleCalendar ?? this.syncGoogleCalendar,
    );
  }

  Map<String, Object?> toJson() => {
        'longPressPage': longPressPage?.name,
        'leftSwipePage': leftSwipePage.name,
        'rightSwipePage': rightSwipePage.name,
        'themeId': themeId,
        'customThemeColor': customThemeColor,
        'syncGoogleCalendar': syncGoogleCalendar,
      };

  static AppSettings fromJson(Object? raw) {
    if (raw is! Map) return const AppSettings();
    final lp = raw['longPressPage'];
    SurprisePage? longPressPage;
    if (lp is String && lp.isNotEmpty) {
      for (final item in SurprisePage.values) {
        if (item.name == lp) {
          longPressPage = item;
          break;
        }
      }
    }
    final themeId = raw['themeId'] is String && (raw['themeId'] as String).isNotEmpty
        ? raw['themeId'] as String
        : 'cinnabar';
    final customColor = raw['customThemeColor'] is int ? raw['customThemeColor'] as int : null;
    return AppSettings(
      longPressPage: longPressPage,
      leftSwipePage: SurprisePage.fromName(raw['leftSwipePage'], SurprisePage.settings),
      rightSwipePage: SurprisePage.fromName(raw['rightSwipePage'], SurprisePage.completedTodos),
      themeId: themeId,
      customThemeColor: customColor,
      syncGoogleCalendar: raw['syncGoogleCalendar'] is bool ? raw['syncGoogleCalendar'] as bool : false,
    );
  }
}
