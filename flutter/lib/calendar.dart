import 'package:lunar/lunar.dart';

import 'types.dart';

const _animalIcons = {
  '鼠': '🐭',
  '牛': '🐮',
  '虎': '🐯',
  '兔': '🐰',
  '龙': '🐲',
  '蛇': '🐍',
  '马': '🐴',
  '羊': '🐑',
  '猴': '🐵',
  '鸡': '🐔',
  '狗': '🐶',
  '猪': '🐷',
};

class _ZodiacBound {
  const _ZodiacBound(this.name, this.month, this.day);
  final String name;
  final int month;
  final int day;
}

const _zodiacBounds = [
  _ZodiacBound('摩羯座', 1, 1),
  _ZodiacBound('水瓶座', 1, 20),
  _ZodiacBound('双鱼座', 2, 19),
  _ZodiacBound('白羊座', 3, 21),
  _ZodiacBound('金牛座', 4, 20),
  _ZodiacBound('双子座', 5, 21),
  _ZodiacBound('巨蟹座', 6, 22),
  _ZodiacBound('狮子座', 7, 23),
  _ZodiacBound('处女座', 8, 23),
  _ZodiacBound('天秤座', 9, 23),
  _ZodiacBound('天蝎座', 10, 24),
  _ZodiacBound('射手座', 11, 23),
  _ZodiacBound('摩羯座', 12, 22),
];

class _FestivalPoint {
  const _FestivalPoint(this.name, this.solar);
  final String name;
  final Solar solar;
}

int _daysBetween(DateTime from, Solar to) {
  final start = DateTime.utc(from.year, from.month, from.day);
  final end = DateTime.utc(to.getYear(), to.getMonth(), to.getDay());
  return end.difference(start).inDays;
}

int _daysBetweenSolar(Solar from, Solar to) {
  final start = DateTime.utc(from.getYear(), from.getMonth(), from.getDay());
  final end = DateTime.utc(to.getYear(), to.getMonth(), to.getDay());
  return end.difference(start).inDays;
}

double _calcProgress(int totalDays, int remainingDays) {
  if (totalDays <= 0) return 1.0;
  final elapsed = (totalDays - remainingDays).clamp(0, totalDays);
  return (elapsed / totalDays).clamp(0.0, 1.0);
}

DateTime _solarToDate(Solar solar) => DateTime(solar.getYear(), solar.getMonth(), solar.getDay());

String _formatToMeta(Solar solar) {
  return '周${solar.getWeekInChinese()} ${solar.getMonth()}/${solar.getDay()}';
}

Solar? _findTerm(int year, String name) {
  for (var month = 1; month <= 12; month += 1) {
    for (var day = 1; day <= 31; day += 1) {
      try {
        final solar = Solar.fromYmd(year, month, day);
        if (solar.getMonth() != month) continue;
        if (solar.getLunar().getJieQi() == name) return solar;
      } catch (_) {
        // 跳过无效日期
      }
    }
  }
  return null;
}

List<_FestivalPoint> _festivalsOfYear(int year) {
  final qingming = Lunar.fromYmd(year, 3, 1).getSolar();
  final qingmingTerm = _findTerm(year, '清明') ?? qingming;
  final points = [
    _FestivalPoint('元旦', Solar.fromYmd(year, 1, 1)),
    _FestivalPoint('春节', Lunar.fromYmd(year, 1, 1).getSolar()),
    _FestivalPoint('清明', qingmingTerm),
    _FestivalPoint('劳动节', Solar.fromYmd(year, 5, 1)),
    _FestivalPoint('端午', Lunar.fromYmd(year, 5, 5).getSolar()),
    _FestivalPoint('中秋', Lunar.fromYmd(year, 8, 15).getSolar()),
    _FestivalPoint('国庆', Solar.fromYmd(year, 10, 1)),
  ];
  points.sort((a, b) => a.solar.toYmd().compareTo(b.solar.toYmd()));
  return points;
}

int _restDaysOf(Solar solar) {
  final holiday = HolidayUtil.getHolidayByYmd(solar.getYear(), solar.getMonth(), solar.getDay());
  if (holiday == null || holiday.isWork()) return 0;
  final target = holiday.getTarget();
  return HolidayUtil.getHolidaysByYear(solar.getYear())
      .where((item) => item.getTarget() == target && !item.isWork())
      .length;
}

TrackInfo _festivalTrack(DateTime today) {
  final year = today.year;
  final points = [..._festivalsOfYear(year - 1), ..._festivalsOfYear(year), ..._festivalsOfYear(year + 1)];
  final todaySolar = Solar.fromDate(today);
  var prev = points.first;
  var next = points.last;
  for (final point in points) {
    if (point.solar.toYmd().compareTo(todaySolar.toYmd()) <= 0) prev = point;
    if (point.solar.toYmd().compareTo(todaySolar.toYmd()) > 0) {
      next = point;
      break;
    }
  }
  final fromRest = _restDaysOf(prev.solar);
  final rest = _restDaysOf(next.solar);
  final days = _daysBetween(today, next.solar).clamp(0, 9999).toInt();
  final total = _daysBetweenSolar(prev.solar, next.solar);
  final from = prev.solar.toYmd() == todaySolar.toYmd()
      ? prev.name
      : prev.name == next.name
          ? '上一节日'
          : prev.name;
  return TrackInfo(
    from: from,
    fromMeta: _formatToMeta(prev.solar),
    fromExtra: fromRest > 0 ? '休$fromRest天' : null,
    to: next.name,
    days: days,
    progress: _calcProgress(total, days),
    toDate: _solarToDate(next.solar),
    toMeta: _formatToMeta(next.solar),
    isTransitionDay: prev.solar.toYmd() == todaySolar.toYmd(),
    extra: rest > 0 ? '休$rest天' : null,
  );
}

TrackInfo _termTrack(DateTime today) {
  final todaySolar = Solar.fromDate(today);
  final lunar = todaySolar.getLunar();
  final prev = lunar.getPrevJieQi(true);
  final next = lunar.getNextJieQi(true);
  final days = _daysBetween(today, next.getSolar()).clamp(0, 9999).toInt();
  final total = _daysBetweenSolar(prev.getSolar(), next.getSolar());
  return TrackInfo(
    from: prev.getName(),
    fromMeta: _formatToMeta(prev.getSolar()),
    to: next.getName(),
    days: days,
    progress: _calcProgress(total, days),
    toDate: _solarToDate(next.getSolar()),
    toMeta: _formatToMeta(next.getSolar()),
    isTransitionDay: prev.getSolar().toYmd() == todaySolar.toYmd(),
  );
}

TrackInfo _zodiacTrack(DateTime today) {
  final todaySolar = Solar.fromDate(today);
  final month = today.month;
  final day = today.day;
  var current = _zodiacBounds.first;
  var next = _zodiacBounds[1];
  for (var i = 0; i < _zodiacBounds.length; i += 1) {
    final bound = _zodiacBounds[i];
    if (month > bound.month || (month == bound.month && day >= bound.day)) {
      current = bound;
      next = i + 1 < _zodiacBounds.length ? _zodiacBounds[i + 1] : const _ZodiacBound('水瓶座', 1, 20);
    }
  }
  final isEarlyCapricorn = current.month == 1 && current.day == 1;
  final prevSolar = isEarlyCapricorn
      ? Solar.fromYmd(today.year - 1, 12, 22)
      : Solar.fromYmd(today.year, current.month, current.day);
  final nextYear = next.month == 1 && month == 12 ? today.year + 1 : today.year;
  final nextSolar = Solar.fromYmd(nextYear, next.month, next.day);
  final days = _daysBetween(today, nextSolar).clamp(0, 9999).toInt();
  final total = _daysBetweenSolar(prevSolar, nextSolar);
  return TrackInfo(
    from: current.name,
    fromMeta: _formatToMeta(prevSolar),
    to: next.name,
    days: days,
    progress: _calcProgress(total, days),
    toDate: _solarToDate(nextSolar),
    toMeta: _formatToMeta(nextSolar),
    isTransitionDay: prevSolar.toYmd() == todaySolar.toYmd(),
  );
}

String _restMarkOf(DateTime today) {
  final holiday = HolidayUtil.getHolidayByYmd(today.year, today.month, today.day);
  if (holiday != null) return holiday.isWork() ? '调休' : '休';
  return today.weekday == DateTime.saturday || today.weekday == DateTime.sunday ? '休' : '';
}

String _shortPengzu(String text) => text.length <= 4 ? text : text.substring(0, 4);

String? _festivalLabelOf(Solar solar, Lunar lunar) {
  final lunarFestivals = lunar.getFestivals();
  if (lunarFestivals.isNotEmpty) return lunarFestivals.first;
  final solarFestivals = solar.getFestivals();
  if (solarFestivals.isNotEmpty) return solarFestivals.first;
  return null;
}

List<MonthDayCell> buildMonthDays(int year, int month, [DateTime? today]) {
  final now = today ?? DateTime.now();
  final totalDays = DateTime(year, month + 1, 0).day;
  final cells = <MonthDayCell>[];
  for (var d = 1; d <= totalDays; d += 1) {
    final date = DateTime(year, month, d);
    final solar = Solar.fromYmd(year, month, d);
    final lunar = solar.getLunar();
    final holiday = HolidayUtil.getHolidayByYmd(year, month, d);
    final restMark = holiday != null ? (holiday.isWork() ? '调休' : '休') : '';
    final termRaw = lunar.getJieQi();
    final lunarLabel = lunar.getDay() == 1 ? '${lunar.getMonthInChinese()}月' : lunar.getDayInChinese();
    cells.add(
      MonthDayCell(
        day: d,
        weekday: date.weekday,
        isToday: now.year == year && now.month == month && now.day == d,
        lunarLabel: lunarLabel,
        restMark: restMark,
        festival: _festivalLabelOf(solar, lunar),
        term: termRaw.isEmpty ? null : termRaw,
      ),
    );
  }
  return cells;
}

DayDetail buildDayDetail(DateTime date) {
  final solar = Solar.fromYmd(date.year, date.month, date.day);
  final lunar = solar.getLunar();
  final animal = lunar.getYearShengXiao();
  final festivals = <String>{
    ...lunar.getFestivals(),
    ...solar.getFestivals(),
  }.toList();
  final termRaw = lunar.getJieQi();
  return DayDetail(
    solarLabel: '${solar.getYear()}年${solar.getMonth()}月${solar.getDay()}日',
    weekLabel: '星期${solar.getWeekInChinese()}',
    lunarLabel: '农历 ${lunar.getMonthInChinese()}月${lunar.getDayInChinese()}',
    ganzhiLine:
        '黄帝 ${lunar.getYear() + 2697}年 · ${lunar.getYearInGanZhi()}年 ${lunar.getMonthInGanZhi()}月 ${lunar.getDayInGanZhi()}日',
    animal: animal,
    animalIcon: _animalIcons[animal] ?? '🐾',
    zodiac: _zodiacTrack(date).from,
    restMark: _restMarkOf(date),
    festivals: festivals,
    term: termRaw.isEmpty ? null : termRaw,
    pengzu: '${lunar.getPengZuGan()} · ${lunar.getPengZuZhi()}',
    yi: lunar.getDayYi(),
    ji: lunar.getDayJi(),
    chongSha: '冲${lunar.getDayChongDesc()} · 煞${lunar.getDaySha()}',
    tianShen: '${lunar.getDayTianShen()}（${lunar.getDayTianShenLuck()}）',
    yueXiang: '${lunar.getYueXiang()}月',
  );
}

DayInfo buildDayInfo([DateTime? today]) {
  final date = today ?? DateTime.now();
  final solar = Solar.fromDate(date);
  final lunar = solar.getLunar();
  final animal = lunar.getYearShengXiao();
  final pengzuGan = _shortPengzu(lunar.getPengZuGan());
  final pengzuZhi = _shortPengzu(lunar.getPengZuZhi());
  return DayInfo(
    year: solar.getYear(),
    month: solar.getMonth(),
    day: solar.getDay(),
    weekLabel: '星期${solar.getWeekInChinese()}',
    monthEnd: DateTime(date.year, date.month + 1, 0).day,
    animal: animal,
    animalIcon: _animalIcons[animal] ?? '🐾',
    huangdiYear: lunar.getYear() + 2697,
    ganzhiLine:
        '黄帝 ${lunar.getYear() + 2697}年 · ${lunar.getYearInGanZhi()}年 ${lunar.getMonthInGanZhi()}月 ${lunar.getDayInGanZhi()}日',
    lunarTitle: '${lunar.getMonthInChinese()}月${lunar.getDayInChinese()}',
    restMark: _restMarkOf(date),
    pengzu: '$pengzuGan · $pengzuZhi',
    pengzuGan: pengzuGan,
    pengzuZhi: pengzuZhi,
    festival: _festivalTrack(date),
    term: _termTrack(date),
    zodiac: _zodiacTrack(date),
  );
}
