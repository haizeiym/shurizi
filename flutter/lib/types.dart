class Todo {
  const Todo({required this.id, required this.text, required this.done, this.dueDate});

  final String id;
  final String text;
  final bool done;
  final DateTime? dueDate;

  Todo copyWith({bool? done}) => Todo(id: id, text: text, done: done ?? this.done, dueDate: dueDate);

  Map<String, Object> toJson() => {
        'id': id,
        'text': text,
        'done': done,
        if (dueDate != null) 'dueDate': _ymd(dueDate!),
      };

  static Todo? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final text = raw['text'];
    if (id is! String || text is! String) return null;
    return Todo(id: id, text: text, done: raw['done'] == true, dueDate: _parseYmd(raw['dueDate']));
  }
}

String _ymd(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

DateTime? _parseYmd(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  final parts = raw.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime(year, month, day);
}

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

String formatDueDate(DateTime date) => '${date.year}年${date.month}月${date.day}日';

class Quote {
  const Quote({required this.schoolName, required this.text, required this.cite});

  final String schoolName;
  final String text;
  final String cite;
}

class TrackInfo {
  const TrackInfo({required this.from, required this.to, required this.days, this.extra});

  final String from;
  final String to;
  final int days;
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
  final TrackInfo festival;
  final TrackInfo term;
  final TrackInfo zodiac;
}
