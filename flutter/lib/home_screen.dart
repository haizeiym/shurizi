import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'calendar.dart';
import 'quotes.dart';
import 'storage.dart';
import 'theme.dart';
import 'track_icons.dart';
import 'types.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final DayInfo day = buildDayInfo();
  final Quote quote = quoteOfDay();
  late final AnimationController fade;
  List<Todo> todos = [];
  bool ready = false;
  int surpriseIndex = 0;

  bool get showQuote => todos.isEmpty || todos.every((item) => item.done);

  @override
  void initState() {
    super.initState();
    fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))..forward();
    loadTodos().then((items) {
      if (!mounted) return;
      setState(() {
        todos = items;
        ready = true;
      });
    }).catchError((Object err, StackTrace stack) {
      debugPrint('加载待办失败: $err\n$stack');
      if (!mounted) return;
      setState(() => ready = true);
    });
  }

  @override
  void dispose() {
    fade.dispose();
    super.dispose();
  }

  Future<void> persist(List<Todo> next) async {
    setState(() => todos = next);
    try {
      await saveTodos(next);
    } catch (err, stack) {
      debugPrint('保存待办失败: $err\n$stack');
    }
  }

  Future<void> addTodo() async {
    final draft = await showDialog<({String text, DateTime dueDate})>(
      context: context,
      builder: (context) => const _AddTodoDialog(),
    );
    final value = draft?.text.trim() ?? '';
    if (value.isEmpty || draft == null) return;
    final today = dateOnly(DateTime.now());
    if (draft.dueDate.isBefore(today)) return;
    await persist([
      Todo(id: '${DateTime.now().millisecondsSinceEpoch}', text: value, done: false, dueDate: draft.dueDate),
      ...todos,
    ]);
  }

  Future<void> toggleTodo(String id) {
    return persist(todos.map((item) => item.id == id ? item.copyWith(done: !item.done) : item).toList());
  }

  List<({String title, String body})> get surprisePages {
    final pending = todos.where((item) => !item.done).map((item) => item.text).join('、');
    return [
      (
        title: '今日',
        body:
            '${day.year}年${day.month}月${day.day}日，${day.weekLabel}。距${day.festival.to}还有 ${day.festival.days} 天${day.festival.extra == null ? '' : '，${day.festival.extra}'}。当日${day.zodiac.from}，再过 ${day.zodiac.days} 天进入${day.zodiac.to}。',
      ),
      (
        title: '岁时',
        body:
            '${day.ganzhiLine}。农历${day.lunarTitle}。节气${day.term.from}，再过 ${day.term.days} 天到${day.term.to}。彭祖百忌：${day.pengzu}。${day.restMark.isEmpty ? '' : '今日${day.restMark}。'}',
      ),
      (
        title: '心上事',
        body: pending.isEmpty ? '眼下没有待办，适合把今天过慢一点。' : '未完成：$pending',
      ),
    ];
  }

  Future<void> openSurprise() async {
    final page = surprisePages[surpriseIndex];
    await showDialog<void>(
      context: context,
      builder: (context) => _SurpriseDialog(title: page.title, body: page.body),
    );
    if (!mounted) return;
    setState(() => surpriseIndex = (surpriseIndex + 1) % surprisePages.length);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: FadeTransition(
          opacity: fade,
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                    children: [
                      _Hero(day: day),
                      const SizedBox(height: 16),
                      _LunarBlock(day: day),
                      const SizedBox(height: 10),
                      _TrackRow(kind: _TrackKind.festival, track: day.festival),
                      const SizedBox(height: 6),
                      _TrackRow(kind: _TrackKind.term, track: day.term),
                      const SizedBox(height: 6),
                      _TrackRow(kind: _TrackKind.zodiac, track: day.zodiac),
                      if (ready)
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final offset = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(animation);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(position: offset, child: child),
                            );
                          },
                          child: showQuote
                              ? _QuotePanel(key: const ValueKey('quote'), quote: quote, onAdd: addTodo)
                              : _TodoPanel(key: const ValueKey('todo'), todos: todos, onAdd: addTodo, onToggle: toggleTodo),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 18, top: 8),
                  child: FilledButton(
                    onPressed: openSurprise,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      minimumSize: const Size(132, 48),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('惊喜', style: TextStyle(letterSpacing: 3, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.day});
  final DayInfo day;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('数日子', style: TextStyle(fontFamily: AppFonts.display, fontSize: 28, color: AppColors.onSurface)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.primaryContainer, shape: BoxShape.circle),
                    child: Text(day.animalIcon, style: const TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(width: 8),
                  Text('${day.year}年${day.month}月${day.day}日', style: const TextStyle(fontSize: 13, color: AppColors.onSurface)),
                ],
              ),
              const SizedBox(height: 6),
              Text(day.ganzhiLine, style: const TextStyle(fontSize: 13, color: AppColors.onVariant)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          constraints: const BoxConstraints(minWidth: 72),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          decoration: BoxDecoration(color: const Color(0xFFF6E4D8), borderRadius: BorderRadius.circular(18)),
          child: Column(
            children: [
              const Text('本月', style: TextStyle(fontSize: 10, letterSpacing: 1.6, color: AppColors.onVariant)),
              Text('${day.monthEnd}日', style: const TextStyle(fontFamily: AppFonts.display, fontSize: 20, color: AppColors.primary)),
              Text(day.weekLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF8A3328))),
            ],
          ),
        ),
      ],
    );
  }
}

class _LunarBlock extends StatelessWidget {
  const _LunarBlock({required this.day});
  final DayInfo day;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 72,
          child: Stack(
            children: [
              Text(
                day.lunarTitle,
                style: const TextStyle(fontFamily: AppFonts.display, fontSize: 15.4, height: 16 / 15.4, color: AppColors.onSurface),
              ),
              Align(
                alignment: Alignment.topCenter,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Text(
                      '${day.day}',
                      style: const TextStyle(
                        fontFamily: AppFonts.display,
                        fontSize: 60,
                        height: 1,
                        letterSpacing: -2,
                        color: AppColors.onSurface,
                      ),
                    ),
                    if (day.restMark.isNotEmpty)
                      Positioned(
                        top: 2,
                        right: day.restMark.length > 1 ? -30 : -18,
                        child: Text(
                          day.restMark,
                          style: const TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: 14,
                            height: 1,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(day.pengzu, style: const TextStyle(fontSize: 13, color: AppColors.onVariant)),
      ],
    );
  }
}

enum _TrackKind { festival, term, zodiac }

class _TrackRow extends StatelessWidget {
  const _TrackRow({required this.kind, required this.track});
  final _TrackKind kind;
  final TrackInfo track;

  @override
  Widget build(BuildContext context) {
    final palette = switch (kind) {
      _TrackKind.festival => (bg: const Color(0xFFF8E4DC), from: const Color(0xFFA34438), to: const Color(0xFF7A241C), days: const Color(0xFFB42318)),
      _TrackKind.term => (bg: const Color(0xFFE4EEDC), from: const Color(0xFF4D6B44), to: const Color(0xFF2F4A2A), days: const Color(0xFF2F6B3A)),
      _TrackKind.zodiac => (bg: const Color(0xFFF3EAD3), from: const Color(0xFF8A6A2D), to: const Color(0xFF5C4518), days: const Color(0xFF9A7420)),
    };
    final icon = switch (kind) {
      _TrackKind.festival => const FestivalIcon(),
      _TrackKind.term => const TermIcon(),
      _TrackKind.zodiac => const ZodiacIcon(),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: palette.bg, borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: 0.62, child: icon),
          Row(
            children: [
              SizedBox(width: 72, child: Text(track.from, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: palette.from))),
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: Container(height: 1, color: palette.days.withValues(alpha: 0.45))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text('${track.days}天', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: palette.days)),
                    ),
                    Expanded(child: Container(height: 1, color: palette.days.withValues(alpha: 0.45))),
                  ],
                ),
              ),
              SizedBox(
                width: 88,
                child: Text(
                  '${track.to}${track.extra == null ? '' : ' ${track.extra}'}',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: palette.to),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodoPanel extends StatelessWidget {
  const _TodoPanel({super.key, required this.todos, required this.onAdd, required this.onToggle});
  final List<Todo> todos;
  final VoidCallback onAdd;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(28)),
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Text('待办', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                Align(alignment: Alignment.centerRight, child: _AddButton(onAdd: onAdd)),
              ],
            ),
          ),
          for (var i = 0; i < todos.length; i += 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Opacity(
                opacity: todos[i].done ? 0.72 : 1,
                child: Material(
                  color: todoTints[i % todoTints.length],
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onToggle(todos[i].id),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 42),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: todos[i].done ? AppColors.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AppColors.primary, width: 1.5),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    todos[i].text,
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: todos[i].done ? AppColors.onVariant : AppColors.onSurface,
                                      decoration: todos[i].done ? TextDecoration.lineThrough : null,
                                    ),
                                  ),
                                  if (todos[i].dueDate != null)
                                    Text(
                                      formatDueDate(todos[i].dueDate!),
                                      style: const TextStyle(fontSize: 11, color: AppColors.onVariant),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuotePanel extends StatelessWidget {
  const _QuotePanel({super.key, required this.quote, required this.onAdd});
  final Quote quote;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(28)),
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 48),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        quote.cite,
                        style: const TextStyle(
                          fontFamily: AppFonts.display,
                          fontSize: 22,
                          height: 1,
                          letterSpacing: 1.6,
                          color: Color(0xFF3B241C),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(999)),
                        child: Text(
                          quote.schoolName,
                          style: const TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: 11,
                            height: 1,
                            letterSpacing: 1.4,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Align(alignment: Alignment.centerRight, child: _AddButton(onAdd: onAdd)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            quote.text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: AppFonts.display, fontSize: 24, height: 37 / 24, color: Color(0xFF2A1B14)),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '添加待办',
      child: SizedBox(
        width: 40,
        height: 40,
        child: Material(
          color: AppColors.primaryContainer,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onAdd,
            child: const Center(child: Text('+', style: TextStyle(fontSize: 24, height: 26 / 24, color: AppColors.onPrimaryContainer))),
          ),
        ),
      ),
    );
  }
}

class _AddTodoDialog extends StatefulWidget {
  const _AddTodoDialog();

  @override
  State<_AddTodoDialog> createState() => _AddTodoDialogState();
}

class _AddTodoDialogState extends State<_AddTodoDialog> {
  final controller = TextEditingController();
  late DateTime dueDate;

  DateTime get today => dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    dueDate = today;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: dueDate.isBefore(today) ? today : dueDate,
      firstDate: today,
      lastDate: DateTime(today.year + 10, 12, 31),
      helpText: '选择日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null || !mounted) return;
    final next = dateOnly(picked);
    if (next.isBefore(today)) return;
    setState(() => dueDate = next);
  }

  void submit() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    if (dueDate.isBefore(today)) return;
    Navigator.pop(context, (text: text, dueDate: dueDate));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: const Text('记下今天要做的事', style: TextStyle(fontFamily: AppFonts.display, fontSize: 24, color: AppColors.onSurface)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller,
            maxLength: 24,
            autofocus: true,
            decoration: InputDecoration(
              hintText: '例如：整理年终清单',
              counterText: '',
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.outline)),
            ),
            onSubmitted: (_) => submit(),
          ),
          const SizedBox(height: 12),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: pickDate,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Row(
                  children: [
                    const Text('日期', style: TextStyle(fontSize: 14, color: AppColors.onVariant)),
                    const Spacer(),
                    Text(formatDueDate(dueDate), style: const TextStyle(fontSize: 14, color: AppColors.onSurface)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(
          onPressed: submit,
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary),
          child: const Text('加入'),
        ),
      ],
    );
  }
}

class _SurpriseDialog extends StatelessWidget {
  const _SurpriseDialog({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(28)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontFamily: AppFonts.display, fontSize: 24, color: AppColors.onSurface)),
                const SizedBox(height: 8),
                Text(body, style: const TextStyle(fontSize: 15, height: 24 / 15, color: AppColors.onVariant)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary, shape: const StadiumBorder()),
            child: const Text('收起'),
          ),
        ],
      ),
    );
  }
}
