import 'types.dart';

const quotes = [
  Quote(schoolName: '道家', text: '上善若水。水善利万物而不争。', cite: '老子 · 道德经'),
  Quote(schoolName: '道家', text: '知人者智，自知者明。胜人者有力，自胜者强。', cite: '老子 · 道德经'),
  Quote(schoolName: '道家', text: '天地有大美而不言。', cite: '庄子 · 知北游'),
  Quote(schoolName: '佛家', text: '过去心不可得，现在心不可得，未来心不可得。', cite: '金刚经'),
  Quote(schoolName: '佛家', text: '應無所住，而生其心。', cite: '金刚经'),
  Quote(schoolName: '佛家', text: '诸恶莫作，众善奉行。', cite: '法句经'),
  Quote(schoolName: '儒家', text: '学而时习之，不亦说乎。', cite: '论语 · 学而'),
  Quote(schoolName: '儒家', text: '己所不欲，勿施于人。', cite: '论语 · 颜渊'),
  Quote(schoolName: '儒家', text: '博学之，审问之，慎思之，明辨之，笃行之。', cite: '中庸'),
  Quote(schoolName: '佛儒道', text: '月理：“宇宙，始於炁，炁化物，物有性，性有能，能有用，用變性”。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '以性而爲。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '以爲見性。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '殺念止欲。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '用變我性。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '心念他处便是求。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '他用，不他求。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '止欲杀念，本性自见。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '見用既“爲”。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '見爲“明”，爲爲“知”，以爲“善”。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '心之所動是爲“念”，心之所向是爲“欲”，心之所往是爲“欲念”。', cite: '问做以道'),
  Quote(schoolName: '佛儒道', text: '願讀者，皆能“明性，知能，善用。見欲念”。', cite: '问做以道'),
];

Quote quoteOfDay([DateTime? date, List<Quote> extra = const []]) {
  final pool = extra.isEmpty ? quotes : [...quotes, ...extra];
  final now = date ?? DateTime.now();
  final index = now.millisecondsSinceEpoch ~/ 86400000 % pool.length;
  return pool[index];
}
