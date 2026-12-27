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
];

Quote quoteOfDay([DateTime? date]) {
  final now = date ?? DateTime.now();
  final index = now.millisecondsSinceEpoch ~/ 86400000 % quotes.length;
  return quotes[index];
}
