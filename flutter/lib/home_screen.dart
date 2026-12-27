import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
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
  DateTime now = DateTime.now();
  Timer? countdownTimer;
  List<Todo> todos = [];
  bool ready = false;
  int surpriseIndex = 0;

  bool get showQuote => todos.isEmpty || todos.every((item) => item.done);
  bool get hasOneDayTrack => day.festival.days == 1 || day.term.days == 1 || day.zodiac.days == 1;

  @override
  void initState() {
    super.initState();
    fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))..forward();
    if (hasOneDayTrack) {
      countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => now = DateTime.now());
      });
    }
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
    countdownTimer?.cancel();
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
    if (draft.dueDate.isBefore(minAllowedDueDate())) return;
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
                    padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
                    children: [
                      _Hero(day: day),
                      const SizedBox(height: 2),
                      _LunarBlock(day: day),
                      const SizedBox(height: 8),
                      _TrackRow(kind: _TrackKind.festival, track: day.festival, now: now),
                      const SizedBox(height: 6),
                      _TrackRow(kind: _TrackKind.term, track: day.term, now: now),
                      const SizedBox(height: 6),
                      _TrackRow(kind: _TrackKind.zodiac, track: day.zodiac, now: now),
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    '数日子',
                    style: TextStyle(fontFamily: AppFonts.display, fontSize: 28, height: 1.05, color: AppColors.onSurface),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '${day.year}年${day.month}月',
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.6,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(day.ganzhiLine, style: const TextStyle(fontSize: 12.5, color: AppColors.onVariant)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          constraints: const BoxConstraints(minWidth: 68),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
          decoration: BoxDecoration(color: const Color(0xFFF6E4D8), borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              const Text('本月', style: TextStyle(fontSize: 10, letterSpacing: 1.6, color: AppColors.onVariant)),
              Text('${day.monthEnd}日', style: const TextStyle(fontFamily: AppFonts.display, fontSize: 19, height: 1.15, color: AppColors.primary)),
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
    final subtleText = AppColors.onVariant.withValues(alpha: 0.72);
    return SizedBox(
      height: 66,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 12, top: 6, bottom: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    day.lunarTitle,
                    style: const TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: 13,
                      height: 1.1,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.6,
                      color: AppColors.onVariant,
                    ),
                  ),
                  Text(
                    day.pengzuGan,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.1,
                      letterSpacing: 0.4,
                      color: subtleText,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Center(
            child: Text(
              '${day.day}',
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 64,
                height: 1,
                fontWeight: FontWeight.w500,
                letterSpacing: -2,
                color: AppColors.onSurface,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 12, top: 6, bottom: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (day.restMark.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        day.restMark,
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontSize: 11,
                          height: 1,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primary.withValues(alpha: 0.85),
                        ),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  Text(
                    day.pengzuZhi,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.1,
                      letterSpacing: 0.4,
                      color: subtleText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _TrackKind { festival, term, zodiac }

String _formatCountdown(DateTime target, DateTime now) {
  final diff = target.difference(now);
  final totalSeconds = diff.inSeconds < 0 ? 0 : diff.inSeconds;
  final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
  final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$hours:$minutes:$seconds';
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({required this.kind, required this.track, required this.now});
  final _TrackKind kind;
  final TrackInfo track;
  final DateTime now;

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
    final centerLabel = track.days == 1 ? _formatCountdown(track.toDate, now) : '剩 ${track.days} 天';
    final showRest = kind == _TrackKind.festival && track.extra != null;

    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: palette.bg, borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 2,
            top: 0,
            bottom: 0,
            child: Center(child: Opacity(opacity: 0.24, child: icon)),
          ),
          Positioned(
            right: 2,
            top: 0,
            bottom: 0,
            child: Center(
              child: Opacity(
                opacity: 0.24,
                child: Transform.flip(flipX: true, child: icon),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 68,
                child: Text(
                  track.from,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontSize: 16,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: palette.from,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        centerLabel,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: palette.days,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _AnimatedTrackProgress(progress: track.progress, color: palette.days),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 92,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      track.toMeta,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.1,
                        color: palette.from.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.to,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: AppFonts.display,
                        fontSize: 16,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                        color: palette.to,
                      ),
                    ),
                    if (showRest) ...[
                      const SizedBox(height: 2),
                      Text(
                        track.extra!,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.1,
                          fontWeight: FontWeight.w600,
                          color: palette.days,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnimatedTrackProgress extends StatefulWidget {
  const _AnimatedTrackProgress({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  State<_AnimatedTrackProgress> createState() => _AnimatedTrackProgressState();
}

class _AnimatedTrackProgressState extends State<_AnimatedTrackProgress> with SingleTickerProviderStateMixin {
  late final AnimationController shimmer;

  @override
  void initState() {
    super.initState();
    shimmer = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
  }

  @override
  void dispose() {
    shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.progress.clamp(0.06, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: target),
      duration: const Duration(milliseconds: 680),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          height: 6,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fillWidth = (constraints.maxWidth * value).clamp(6.0, constraints.maxWidth);
                return Stack(
                  children: [
                    Container(color: widget.color.withValues(alpha: 0.16)),
                    SizedBox(
                      width: fillWidth,
                      height: 6,
                      child: AnimatedBuilder(
                        animation: shimmer,
                        builder: (context, _) {
                          final slide = shimmer.value * 2.4 - 0.7;
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: LinearGradient(
                                begin: Alignment(slide - 0.5, 0),
                                end: Alignment(slide + 0.5, 0),
                                colors: [
                                  widget.color.withValues(alpha: 0.72),
                                  widget.color.withValues(alpha: 0.96),
                                  Colors.white.withValues(alpha: 0.55),
                                  widget.color.withValues(alpha: 0.82),
                                ],
                                stops: const [0.0, 0.35, 0.55, 1.0],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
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
  String? errorText;

  DateTime get today => dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    dueDate = minAllowedDueDate();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _updateDueDate(DateTime next) {
    final minTime = minAllowedDueDate();
    setState(() {
      dueDate = next;
      errorText = next.isBefore(minTime) ? '时间需晚于当前时间至少 3 分钟' : null;
    });
  }

  Future<void> pickDate() async {
    final initial = dateOnly(dueDate).isBefore(today) ? today : dateOnly(dueDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(today.year + 10, 12, 31),
      helpText: '选择日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null || !mounted) return;
    _updateDueDate(DateTime(picked.year, picked.month, picked.day, dueDate.hour, dueDate.minute, dueDate.second));
  }

  Future<void> pickTime() async {
    final picked = await showDialog<({int hour, int minute, int second})>(
      context: context,
      builder: (context) => _HmsPickerDialog(hour: dueDate.hour, minute: dueDate.minute, second: dueDate.second),
    );
    if (picked == null || !mounted) return;
    _updateDueDate(DateTime(dueDate.year, dueDate.month, dueDate.day, picked.hour, picked.minute, picked.second));
  }

  void submit() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    if (dueDate.isBefore(minAllowedDueDate())) {
      setState(() => errorText = '时间需晚于当前时间至少 3 分钟');
      return;
    }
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
        crossAxisAlignment: CrossAxisAlignment.start,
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
          _PickerTile(label: '日期', value: formatDateOnly(dueDate), onTap: pickDate),
          const SizedBox(height: 8),
          _PickerTile(label: '时间', value: formatTimeHms(dueDate), onTap: pickTime),
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 2),
              child: Text(errorText!, style: const TextStyle(fontSize: 12, color: Color(0xFFB42318))),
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

class _PickerTile extends StatelessWidget {
  const _PickerTile({required this.label, required this.value, required this.onTap});
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Text(label, style: const TextStyle(fontSize: 14, color: AppColors.onVariant)),
              const Spacer(),
              Text(value, style: const TextStyle(fontSize: 14, color: AppColors.onSurface)),
            ],
          ),
        ),
      ),
    );
  }
}

class _HmsPickerDialog extends StatefulWidget {
  const _HmsPickerDialog({required this.hour, required this.minute, required this.second});
  final int hour;
  final int minute;
  final int second;

  @override
  State<_HmsPickerDialog> createState() => _HmsPickerDialogState();
}

class _HmsPickerDialogState extends State<_HmsPickerDialog> {
  late int hour;
  late int minute;
  late int second;
  late final FixedExtentScrollController hourController;
  late final FixedExtentScrollController minuteController;
  late final FixedExtentScrollController secondController;

  @override
  void initState() {
    super.initState();
    hour = widget.hour;
    minute = widget.minute;
    second = widget.second;
    hourController = FixedExtentScrollController(initialItem: hour);
    minuteController = FixedExtentScrollController(initialItem: minute);
    secondController = FixedExtentScrollController(initialItem: second);
  }

  @override
  void dispose() {
    hourController.dispose();
    minuteController.dispose();
    secondController.dispose();
    super.dispose();
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required String suffix,
    required ValueChanged<int> onChanged,
  }) {
    return Expanded(
      child: CupertinoPicker(
        scrollController: controller,
        itemExtent: 36,
        looping: true,
        onSelectedItemChanged: onChanged,
        children: [
          for (var i = 0; i < count; i += 1)
            Center(
              child: Text(
                '${i.toString().padLeft(2, '0')}$suffix',
                style: const TextStyle(fontSize: 16, color: AppColors.onSurface),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: const Text('选择时间', style: TextStyle(fontFamily: AppFonts.display, fontSize: 22, color: AppColors.onSurface)),
      content: SizedBox(
        width: 240,
        height: 168,
        child: Row(
          children: [
            _wheel(controller: hourController, count: 24, suffix: '时', onChanged: (v) => hour = v),
            _wheel(controller: minuteController, count: 60, suffix: '分', onChanged: (v) => minute = v),
            _wheel(controller: secondController, count: 60, suffix: '秒', onChanged: (v) => second = v),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(
          onPressed: () => Navigator.pop(context, (hour: hour, minute: minute, second: second)),
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary),
          child: const Text('确定'),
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
