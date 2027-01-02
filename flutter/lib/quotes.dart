import 'types.dart';

const quotes = [
  Quote(
    schoolName: '佛儒道',
    text: '月理：“宇宙，始於炁，炁化物，物有性，性有能，能有用，用變性”。',
    cite: '問做以道',
  ),
  Quote(schoolName: '佛儒道', text: '以性而爲。\n以爲見性。\n殺念止欲。\n用變我性。', cite: '問做以道'),
  Quote(schoolName: '佛儒道', text: '心念他處便是求。\n他用，不他求。', cite: '問做以道'),
  Quote(schoolName: '佛儒道', text: '止欲殺念，本性自見。', cite: '問做以道'),
  Quote(
    schoolName: '佛儒道',
    text: '見用既“爲”。\n見爲“明”。\n爲爲“知”。\n以爲“善”。',
    cite: '問做以道',
  ),
  Quote(
    schoolName: '佛儒道',
    text: '心之所動是爲“念”，\n心之所向是爲“欲”，\n心之所往是爲“欲念”。',
    cite: '問做以道',
  ),
  Quote(
    schoolName: '佛儒道',
    text: '願讀者，皆能“明性，知能，善用。見欲念”。',
    cite: '問做以道',
    singleLine: true,
  ),
];

Quote quoteOfDay([DateTime? date, List<Quote> extra = const []]) {
  final pool = extra.isEmpty ? quotes : [...quotes, ...extra];
  final now = date ?? DateTime.now();
  final index = now.millisecondsSinceEpoch ~/ 86400000 % pool.length;
  return pool[index];
}

Quote nextQuote(Quote current, {List<Quote> extra = const []}) {
  final pool = extra.isEmpty ? quotes : [...quotes, ...extra];
  if (pool.length <= 1) return pool.first;
  final currentIndex = pool.indexWhere(
    (item) => item.text == current.text && item.cite == current.cite,
  );
  if (currentIndex < 0) return pool.first;
  return pool[(currentIndex + 1) % pool.length];
}
