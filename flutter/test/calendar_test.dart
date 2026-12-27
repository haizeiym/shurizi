import 'package:flutter_test/flutter_test.dart';
import 'package:shurizi/calendar.dart';
import 'package:shurizi/quotes.dart';

void main() {
  test('2026-12-27 日历信息与农历库一致', () {
    final day = buildDayInfo(DateTime(2026, 12, 27));
    expect(day.weekLabel, '星期日');
    expect(day.lunarTitle, '冬月十九');
    expect(day.ganzhiLine, '黄帝 4723年 · 丙午年 庚子月 乙亥日');
    expect(day.restMark, '休');
    expect(day.animalIcon, '🐴');
    expect(day.festival.from, '国庆');
    expect(day.festival.to, '元旦');
    expect(day.festival.days, 5);
    expect(day.festival.extra, '休3天');
    expect(day.term.from, '冬至');
    expect(day.term.to, '小寒');
    expect(day.term.days, 9);
    expect(day.zodiac.from, '摩羯座');
    expect(day.zodiac.to, '水瓶座');
    expect(day.zodiac.days, 24);
    expect(day.pengzu, '乙不栽植 · 亥不嫁娶');
  });

  test('春节前仍属上一个农历年', () {
    final day = buildDayInfo(DateTime(2026, 1, 1));
    expect(day.ganzhiLine.contains('乙巳'), isTrue);
    expect(day.animal, '蛇');
  });

  test('每日语录稳定', () {
    final quote = quoteOfDay(DateTime(2026, 12, 27));
    expect(quote.text, isNotEmpty);
    expect(quoteOfDay(DateTime(2026, 12, 27)).cite, quote.cite);
  });
}
