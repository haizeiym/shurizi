import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'calendar.dart';
import 'completed_todos_dialog.dart';
import 'fireworks_overlay.dart';
import 'google_calendar_sync.dart';
import 'notifications.dart';
import 'quotes.dart';
import 'rive_assets.dart';
import 'settings_dialog.dart';
import 'storage.dart';
import 'theme.dart';
import 'track_icons.dart';
import 'types.dart';
import 'widget_sync.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onThemeChanged});
  final void Function(String themeId, int? customColor)? onThemeChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final math.Random _random = math.Random();
  final FireworksController _fireworks = FireworksController();
  late DayInfo day;
  late Quote quote;
  late final AnimationController fade;
  DateTime now = DateTime.now();
  Timer? countdownTimer;
  Timer? midnightTimer;
  Timer? _celebrationTimer;
  Timer? _guideTimer;
  Timer? _syncResetTimer;
  StreamSubscription<Uri?>? _widgetClickSub;
  List<Todo> todos = [];
  List<Quote> customQuotes = [];
  String quoteSourceUrl = '';
  AppSettings appSettings = const AppSettings();
  SurprisePage? _lastRandomPage;
  _SyncButtonState _syncState = _SyncButtonState.idle;
  List<String> _pendingDeleteEventIds = [];
  bool ready = false;

  bool get showQuote => todos.isEmpty || todos.every((item) => item.done);
  bool get hasOneDayTrack => day.festival.days == 1 || day.term.days == 1 || day.zodiac.days == 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    day = buildDayInfo(now);
    quote = quoteOfDay(now, customQuotes);
    fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))..forward();
    _syncCountdownTimer();
    _scheduleMidnightRefresh();
    if (day.festival.isTransitionDay || day.term.isTransitionDay || day.zodiac.isTransitionDay) {
      _celebrationTimer = Timer(const Duration(milliseconds: 460), () {
        if (!mounted) return;
        _triggerTrackCelebration(
          festivalChanged: day.festival.isTransitionDay,
          termChanged: day.term.isTransitionDay,
          zodiacChanged: day.zodiac.isTransitionDay,
        );
      });
    }
    Future.wait([
      loadTodos(),
      loadCustomQuotes(),
      loadQuoteUrl(),
      loadAppSettings(),
      loadSurpriseGuideShown(),
    ]).then((results) {
      if (!mounted) return;
      final items = results[0] as List<Todo>;
      final savedQuotes = results[1] as List<Quote>;
      final savedUrl = results[2] as String;
      final savedSettings = results[3] as AppSettings;
      final guideShown = results[4] as bool;
      AppColors.applyPreset(
        themePresetById(savedSettings.themeId, customColorValue: savedSettings.customThemeColor),
      );
      setState(() {
        todos = items;
        customQuotes = savedQuotes;
        quoteSourceUrl = savedUrl;
        appSettings = savedSettings;
        quote = quoteOfDay(now, savedQuotes);
        ready = true;
      });
      widget.onThemeChanged?.call(savedSettings.themeId, savedSettings.customThemeColor);
      syncTodoNotifications(items);
      syncHomeWidget(day: day, todos: items);
      if (!guideShown) {
        _guideTimer = Timer(const Duration(milliseconds: 650), () {
          if (!mounted) return;
          _showFirstLaunchSurpriseGuide();
        });
      }
    }).catchError((Object err, StackTrace stack) {
      debugPrint('加载本地数据失败: $err\n$stack');
      if (!mounted) return;
      setState(() => ready = true);
    });
    initHomeWidgetLaunchListener(() {
      if (mounted) addTodo();
    }).then((sub) {
      if (!mounted) {
        sub?.cancel();
        return;
      }
      _widgetClickSub = sub;
    });
  }

  void _syncCountdownTimer() {
    countdownTimer?.cancel();
    countdownTimer = null;
    if (hasOneDayTrack) {
      countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final current = DateTime.now();
        if (current.year != day.year || current.month != day.month || current.day != day.day) {
          _refreshForNewDay();
          return;
        }
        setState(() => now = current);
      });
    }
  }

  void _scheduleMidnightRefresh() {
    midnightTimer?.cancel();
    final current = DateTime.now();
    final nextMidnight = DateTime(current.year, current.month, current.day + 1, 0, 0, 1);
    final delay = nextMidnight.difference(current);
    midnightTimer = Timer(delay.isNegative ? const Duration(seconds: 1) : delay, _refreshForNewDay);
  }

  void _triggerTrackCelebration({
    required bool festivalChanged,
    required bool termChanged,
    required bool zodiacChanged,
  }) {
    final colors = <Color>[];
    if (festivalChanged) {
      colors.add(
        trackNodeTheme(
          day.festival.from,
          fallback: const TrackNodeTheme(bg: Color(0xFFF8E4DC), ink: Color(0xFF8C2D22), accent: Color(0xFFD94B34)),
        ).accent,
      );
    }
    if (termChanged) {
      colors.add(
        trackNodeTheme(
          day.term.from,
          fallback: const TrackNodeTheme(bg: Color(0xFFE4EEDC), ink: Color(0xFF345630), accent: Color(0xFF3F8A52)),
        ).accent,
      );
    }
    if (zodiacChanged) {
      colors.add(
        trackNodeTheme(
          day.zodiac.from,
          fallback: const TrackNodeTheme(bg: Color(0xFFF3EAD3), ink: Color(0xFF6B501E), accent: Color(0xFF4678B8)),
        ).accent,
      );
    }
    colors.addAll([AppColors.primary, const Color(0xFFE8A838), const Color(0xFFD94B34)]);
    _fireworks.launch(palette: colors);
  }

  void _refreshForNewDay() {
    if (!mounted) return;
    final current = DateTime.now();
    final prevDay = day;
    final nextDay = buildDayInfo(current);
    final festivalChanged = prevDay.festival.to != nextDay.festival.to || nextDay.festival.isTransitionDay;
    final termChanged = prevDay.term.to != nextDay.term.to || nextDay.term.isTransitionDay;
    final zodiacChanged = prevDay.zodiac.to != nextDay.zodiac.to || nextDay.zodiac.isTransitionDay;
    setState(() {
      now = current;
      day = nextDay;
      quote = quoteOfDay(current, customQuotes);
    });
    _syncCountdownTimer();
    _scheduleMidnightRefresh();
    syncHomeWidget(day: nextDay, todos: todos);
    if (festivalChanged || termChanged || zodiacChanged) {
      _triggerTrackCelebration(
        festivalChanged: festivalChanged,
        termChanged: termChanged,
        zodiacChanged: zodiacChanged,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final current = DateTime.now();
      if (current.year != day.year || current.month != day.month || current.day != day.day) {
        _refreshForNewDay();
      } else {
        _scheduleMidnightRefresh();
        syncHomeWidget(day: day, todos: todos);
      }
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      syncHomeWidget(day: day, todos: todos);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetClickSub?.cancel();
    _syncResetTimer?.cancel();
    _guideTimer?.cancel();
    _celebrationTimer?.cancel();
    midnightTimer?.cancel();
    countdownTimer?.cancel();
    _fireworks.dispose();
    fade.dispose();
    super.dispose();
  }

  Future<void> persist(List<Todo> next) async {
    final wasShowingTodos = !showQuote;
    final willShowQuote = next.isEmpty || next.every((item) => item.done);
    setState(() {
      todos = next;
      if (wasShowingTodos && willShowQuote) {
        quote = nextQuote(quote, extra: customQuotes);
      }
    });
    try {
      await saveTodos(next);
    } catch (err, stack) {
      debugPrint('保存待办失败: $err\n$stack');
    }
    await syncHomeWidget(day: day, todos: next);
  }

  void _showSyncSnackBar(CalendarSyncResult result) {
    if (!mounted || result.skipped || result.message.isEmpty) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result.message,
            style: TextStyle(fontSize: 13, color: AppColors.onPrimary),
          ),
          backgroundColor: result.ok ? AppColors.primary : const Color(0xFFB42318),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 2200),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        ),
      );
  }

  Future<void> addTodo() async {
    final draft = await showDialog<({String text, DateTime dueDate})>(
      context: context,
      builder: (context) => const _AddTodoDialog(),
    );
    final value = draft?.text.trim() ?? '';
    if (value.isEmpty || draft == null) return;
    if (draft.dueDate.isBefore(minAllowedDueDate())) return;
    var created = Todo(
      id: '${DateTime.now().millisecondsSinceEpoch}',
      text: value,
      done: false,
      dueDate: draft.dueDate,
    );
    CalendarSyncResult? syncResult;
    if (appSettings.syncGoogleCalendar) {
      syncResult = await syncAddTodoToGoogleCalendar(created);
      if (syncResult.ok && syncResult.eventId != null) {
        created = created.copyWith(calendarEventId: syncResult.eventId);
      }
    } else {
      _syncState = _SyncButtonState.idle;
    }
    await persist([created, ...todos]);
    await scheduleTodoNotification(created);
    if (syncResult != null) _showSyncSnackBar(syncResult);
  }

  Future<void> toggleTodo(String id) async {
    Todo? target;
    for (final item in todos) {
      if (item.id == id) {
        target = item;
        break;
      }
    }
    if (target == null) return;
    var updated = target.copyWith(done: !target.done);
    CalendarSyncResult? syncResult;
    if (appSettings.syncGoogleCalendar) {
      if (updated.done) {
        syncResult = await syncDeleteTodoFromGoogleCalendar(updated);
        if (syncResult.ok) {
          updated = updated.copyWith(clearCalendarEventId: true);
        }
      } else {
        syncResult = await syncAddTodoToGoogleCalendar(updated);
        if (syncResult.ok && syncResult.eventId != null) {
          updated = updated.copyWith(calendarEventId: syncResult.eventId);
        }
      }
    } else {
      _syncState = _SyncButtonState.idle;
    }
    final next = todos.map((item) => item.id == id ? updated : item).toList();
    await persist(next);
    await scheduleTodoNotification(updated);
    if (syncResult != null) _showSyncSnackBar(syncResult);
  }

  Future<void> deleteTodo(String id) async {
    Todo? target;
    for (final item in todos) {
      if (item.id == id) {
        target = item;
        break;
      }
    }
    CalendarSyncResult? syncResult;
    if (target != null) {
      if (appSettings.syncGoogleCalendar) {
        syncResult = await syncDeleteTodoFromGoogleCalendar(target);
      } else if (target.calendarEventId != null && target.calendarEventId!.isNotEmpty) {
        _pendingDeleteEventIds = [..._pendingDeleteEventIds, target.calendarEventId!];
        _syncState = _SyncButtonState.idle;
      }
    }
    await persist(todos.where((item) => item.id != id).toList());
    await cancelTodoNotification(id);
    if (syncResult != null) _showSyncSnackBar(syncResult);
  }

  Future<void> manualSyncGoogleCalendar() async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _BlockingSyncDialog(),
    );
    BatchCalendarSyncResult result;
    try {
      result = await syncAllTodosWithGoogleCalendar(
        todos: todos,
        pendingDeleteEventIds: _pendingDeleteEventIds,
        timeout: const Duration(seconds: 15),
      );
    } finally {
      if (mounted && Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
    if (!mounted) return;
    _pendingDeleteEventIds = result.remainingDeleteIds;
    _syncResetTimer?.cancel();
    setState(() {
      _syncState = result.ok ? _SyncButtonState.success : _SyncButtonState.error;
    });
    _syncResetTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() => _syncState = _SyncButtonState.idle);
    });
    await persist(result.todos);
    _showSyncSnackBar(CalendarSyncResult(ok: result.ok, message: result.message));
  }

  Future<void> openCompletedTodos() async {
    await showDialog<void>(
      context: context,
      builder: (context) => CompletedTodosDialog(
        todos: todos,
        onRestore: toggleTodo,
        onDelete: deleteTodo,
      ),
    );
  }

  Future<void> openSettings() async {
    await showDialog<void>(
      context: context,
      builder: (context) => SettingsDialog(
        initialSettings: appSettings,
        onSettingsChanged: (next) {
          AppColors.applyPreset(
            themePresetById(next.themeId, customColorValue: next.customThemeColor),
          );
          setState(() => appSettings = next);
          saveAppSettings(next);
          widget.onThemeChanged?.call(next.themeId, next.customThemeColor);
        },
      ),
    );
  }

  Future<void> openSurprisePage(SurprisePage page) {
    return switch (page) {
      SurprisePage.calendar => openMonthCalendar(),
      SurprisePage.createTodo => addTodo(),
      SurprisePage.completedTodos => openCompletedTodos(),
      SurprisePage.quoteManager => openQuoteManager(),
      SurprisePage.settings => openSettings(),
    };
  }

  Future<void> openRandomSurprisePage() {
    final candidates = SurprisePage.values.where((p) => p != _lastRandomPage).toList();
    final picked = candidates[_random.nextInt(candidates.length)];
    _lastRandomPage = picked;
    return openSurprisePage(picked);
  }

  Future<void> openPagePreviewList() async {
    final doneCount = todos.where((item) => item.done).length;
    final pendingCount = todos.length - doneCount;
    final preset = themePresetById(
      appSettings.themeId,
      customColorValue: appSettings.customThemeColor,
    );
    final summaries = <SurprisePage, String>{
      SurprisePage.calendar: '${day.year}年${day.month}月 · 共${day.monthEnd}天',
      SurprisePage.createTodo: '当前未完成 $pendingCount 项',
      SurprisePage.completedTodos: '本地已归档 $doneCount 项已完成事件',
      SurprisePage.quoteManager: customQuotes.isEmpty ? '支持外链下载与管理语录' : '已保存 ${customQuotes.length} 条外部语录',
      SurprisePage.settings: '主题色：${preset.name} · v$appVersionName',
    };
    await showDialog<void>(
      context: context,
      builder: (context) => PagePreviewDialog(
        summaries: summaries,
        onSelect: openSurprisePage,
      ),
    );
  }

  Future<void> handleSurpriseLongPress() {
    final configured = appSettings.longPressPage;
    if (configured == null) return openPagePreviewList();
    return openSurprisePage(configured);
  }

  Future<void> _showFirstLaunchSurpriseGuide() async {
    await markSurpriseGuideShown();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _SurpriseGuideDialog(
        leftLabel: appSettings.leftSwipePage.label,
        rightLabel: appSettings.rightSwipePage.label,
      ),
    );
  }

  Future<void> openQuoteManager() async {
    await showDialog<void>(
      context: context,
      builder: (context) => _QuoteManagerDialog(
        initialUrl: quoteSourceUrl,
        initialQuotes: customQuotes,
        onChanged: (nextUrl, nextQuotes) {
          if (!mounted) return;
          setState(() {
            quoteSourceUrl = nextUrl;
            customQuotes = nextQuotes;
            quote = quoteOfDay(now, nextQuotes);
          });
        },
      ),
    );
  }

  Future<void> openMonthCalendar() async {
    await showDialog<void>(
      context: context,
      builder: (context) => _MonthCalendarDialog(year: day.year, month: day.month, today: now),
    );
  }

  Widget _buildAnimatedTrack(_TrackKind kind, TrackInfo track) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 560),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(animation);
        final scale = Tween<double>(begin: 0.96, end: 1.0).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: slide,
            child: ScaleTransition(scale: scale, child: child),
          ),
        );
      },
      child: _TrackRow(
        key: ValueKey('${kind.name}-${track.from}-${track.to}'),
        kind: kind,
        track: track,
        now: now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Stack(
          children: [
            FadeTransition(
              opacity: fade,
              child: SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
                        children: [
                          _Hero(day: day, onOpenMonth: openMonthCalendar),
                          const SizedBox(height: 2),
                          _LunarBlock(day: day),
                          const SizedBox(height: 8),
                          _buildAnimatedTrack(_TrackKind.festival, day.festival),
                          const SizedBox(height: 6),
                          _buildAnimatedTrack(_TrackKind.term, day.term),
                          const SizedBox(height: 6),
                          _buildAnimatedTrack(_TrackKind.zodiac, day.zodiac),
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
                                  ? _QuotePanel(
                                      key: const ValueKey('quote'),
                                      quote: quote,
                                      onAdd: addTodo,
                                      onTripleTap: openQuoteManager,
                                    )
                                  : _TodoPanel(
                                      key: const ValueKey('todo'),
                                      todos: todos,
                                      onAdd: addTodo,
                                      onToggle: toggleTodo,
                                      showSyncButton: !appSettings.syncGoogleCalendar,
                                      syncState: _syncState,
                                      onSync: manualSyncGoogleCalendar,
                                    ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 42, top: 6),
                      child: _SurpriseActionButton(
                        onTap: openRandomSurprisePage,
                        onLongPress: handleSurpriseLongPress,
                        onSwipeLeft: () => openSurprisePage(appSettings.leftSwipePage),
                        onSwipeRight: () => openSurprisePage(appSettings.rightSwipePage),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(child: FireworksOverlay(controller: _fireworks)),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.day, required this.onOpenMonth});
  final DayInfo day;
  final VoidCallback onOpenMonth;

  @override
  Widget build(BuildContext context) {
    final yearDigits = '${day.year}'.split('');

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
                  SizedBox(
                    height: 34,
                    child: RiveAnimationSlot(
                      spec: titleRiveSpec,
                      fallback: const _RhythmicTitleText(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < yearDigits.length; i += 1) ...[
                          if (i > 0) const SizedBox(width: 2.5),
                          _YearFlipDigit(
                            digit: yearDigits[i],
                            isLast: i == yearDigits.length - 1,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                day.ganzhiLine,
                style: TextStyle(fontSize: 12, color: AppColors.onVariant.withValues(alpha: 0.70)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Material(
          color: AppColors.monthCardBg,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onOpenMonth,
            child: Container(
              constraints: const BoxConstraints(minWidth: 66, minHeight: 54),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${day.month}',
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: 28,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '月',
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: 13,
                      height: 1,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RhythmicTitleText extends StatefulWidget {
  const _RhythmicTitleText();

  @override
  State<_RhythmicTitleText> createState() => _RhythmicTitleTextState();
}

class _RhythmicTitleTextState extends State<_RhythmicTitleText> with SingleTickerProviderStateMixin {
  static const _chars = ['数', '日', '子'];
  late final AnimationController _controller;
  Timer? _pauseTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          // 每次动作完成后静置停顿 2.8 秒，期间零重绘，随后再开启下一轮动作
          _pauseTimer?.cancel();
          _pauseTimer = Timer(const Duration(milliseconds: 2800), () {
            if (mounted) _controller.forward(from: 0);
          });
        }
      });
    // 进场稍作停顿后开始第一轮动作
    _pauseTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) _controller.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _pauseTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      fontFamily: AppFonts.display,
      fontSize: 28,
      height: 1.05,
      color: AppColors.onSurface,
    );
    final staticChars = [
      for (final ch in _chars) Text(ch, style: textStyle),
    ];

    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < staticChars.length; i += 1)
            AnimatedBuilder(
              animation: _controller,
              child: staticChars[i],
              builder: (context, child) {
                final start = i * 0.18;
                final end = start + 0.56;
                final t = _controller.value;
                if (t <= start || t >= end) return child!;
                final local = (t - start) / (end - start);
                final wave = math.sin(local * math.pi);
                final lift = -wave * 4.2;
                final scale = 1.0 + wave * 0.06;
                return Transform.translate(
                  offset: Offset(0, lift),
                  child: Transform.scale(
                    scale: scale,
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _YearFlipDigit extends StatelessWidget {
  const _YearFlipDigit({
    required this.digit,
    required this.isLast,
  });

  final String digit;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 15,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withValues(alpha: isLast ? 0.86 : 0.68),
        borderRadius: BorderRadius.circular(4.5),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: isLast ? 0.36 : 0.20),
          width: 0.75,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            right: 0,
            child: Container(
              height: 0.6,
              color: AppColors.surfaceLow.withValues(alpha: 0.78),
            ),
          ),
          Text(
            digit,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 13.5,
              height: 1,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthCalendarDialog extends StatefulWidget {
  const _MonthCalendarDialog({
    required this.year,
    required this.month,
    required this.today,
  });

  final int year;
  final int month;
  final DateTime today;

  @override
  State<_MonthCalendarDialog> createState() => _MonthCalendarDialogState();
}

class _MonthCalendarDialogState extends State<_MonthCalendarDialog> {
  static const _weekHeaders = ['一', '二', '三', '四', '五', '六', '日'];
  static const _rowHeight = 52.0;
  static const _rowGap = 5.0;

  final Map<String, List<MonthDayCell>> _monthCache = {};
  final Map<String, DayDetail> _detailCache = {};

  late int displayYear;
  late int displayMonth;
  int slideDirection = 0;
  DateTime? selectedDate;

  bool get isCurrentMonth => displayYear == widget.today.year && displayMonth == widget.today.month;

  @override
  void initState() {
    super.initState();
    displayYear = widget.year;
    displayMonth = widget.month;
    _getMonthDays(displayYear, displayMonth);
    if (displayYear == widget.today.year && displayMonth == widget.today.month) {
      selectedDate = DateTime(widget.today.year, widget.today.month, widget.today.day);
      _getDayDetail(selectedDate!);
    }
  }

  List<MonthDayCell> _getMonthDays(int year, int month) {
    final key = '$year-$month';
    return _monthCache.putIfAbsent(key, () => buildMonthDays(year, month, widget.today));
  }

  DayDetail _getDayDetail(DateTime date) {
    final key = '${date.year}-${date.month}-${date.day}';
    return _detailCache.putIfAbsent(key, () => buildDayDetail(date));
  }

  void _shiftMonth(int delta) {
    final next = DateTime(displayYear, displayMonth + delta, 1);
    _getMonthDays(next.year, next.month);
    setState(() {
      slideDirection = delta;
      displayYear = next.year;
      displayMonth = next.month;
      selectedDate = null;
    });
  }

  void _backToToday() {
    final dir = DateTime(widget.today.year, widget.today.month).compareTo(DateTime(displayYear, displayMonth));
    final todayDate = DateTime(widget.today.year, widget.today.month, widget.today.day);
    _getMonthDays(widget.today.year, widget.today.month);
    _getDayDetail(todayDate);
    setState(() {
      slideDirection = dir;
      displayYear = widget.today.year;
      displayMonth = widget.today.month;
      selectedDate = todayDate;
    });
  }

  void _selectDay(int day) {
    final target = DateTime(displayYear, displayMonth, day);
    final isSame = selectedDate != null &&
        selectedDate!.year == target.year &&
        selectedDate!.month == target.month &&
        selectedDate!.day == target.day;
    if (!isSame) _getDayDetail(target);
    setState(() {
      selectedDate = isSame ? null : target;
    });
  }

  Widget _buildCalendarGrid(List<MonthDayCell> days) {
    final leadingBlanks = days.isEmpty ? 0 : days.first.weekday - 1;
    final rowCount = (leadingBlanks + days.length + 6) ~/ 7;

    return RepaintBoundary(
      key: ValueKey('$displayYear-$displayMonth'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < rowCount; row += 1) ...[
            if (row > 0) const SizedBox(height: _rowGap),
            SizedBox(
              height: _rowHeight,
              child: Row(
                children: [
                  for (var col = 0; col < 7; col += 1) ...[
                    if (col > 0) const SizedBox(width: 4),
                    Expanded(
                      child: _buildDayCell(days, row * 7 + col - leadingBlanks),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayCell(List<MonthDayCell> days, int dayIndex) {
    if (dayIndex < 0 || dayIndex >= days.length) {
      return const SizedBox.shrink();
    }
    final cell = days[dayIndex];
    final isWeekend = cell.weekday >= 6;
    final isSelected = selectedDate != null &&
        selectedDate!.year == displayYear &&
        selectedDate!.month == displayMonth &&
        selectedDate!.day == cell.day;
    final subText = cell.festival ?? cell.term ?? cell.lunarLabel;
    final subColor = cell.isToday
        ? AppColors.onPrimary.withValues(alpha: 0.9)
        : cell.festival != null
            ? const Color(0xFFB42318)
            : cell.term != null
                ? const Color(0xFF2F6B3A)
                : AppColors.onVariant.withValues(alpha: 0.78);

    final cellBg = cell.isToday
        ? AppColors.primary
        : isSelected
            ? AppColors.primaryContainer.withValues(alpha: 0.75)
            : cell.restMark == '休'
                ? const Color(0xFFF9EAE4)
                : cell.restMark == '调休'
                    ? const Color(0xFFF3EBDD)
                    : AppColors.surface.withValues(alpha: 0.55);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _selectDay(cell.day),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          decoration: BoxDecoration(
            color: cellBg,
            borderRadius: BorderRadius.circular(10),
            border: cell.isToday
                ? (isSelected ? Border.all(color: AppColors.onPrimaryContainer, width: 1.4) : null)
                : Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : cell.festival != null
                            ? AppColors.primary.withValues(alpha: 0.25)
                            : AppColors.outline.withValues(alpha: 0.35),
                    width: isSelected ? 1.4 : 0.8,
                  ),
            boxShadow: cell.isToday
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Stack(
            children: [
              if (cell.restMark.isNotEmpty)
                Positioned(
                  top: 0,
                  right: 1,
                  child: Text(
                    cell.restMark,
                    style: TextStyle(
                      fontSize: cell.restMark.length > 1 ? 7.5 : 8.5,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: cell.isToday
                          ? AppColors.onPrimary
                          : cell.restMark == '休'
                              ? const Color(0xFFB42318)
                              : const Color(0xFF8A5A1E),
                    ),
                  ),
                ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      '${cell.day}',
                      style: TextStyle(
                        fontFamily: AppFonts.display,
                        fontSize: cell.isToday ? 16 : 14,
                        height: 1.05,
                        fontWeight: cell.isToday || isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: cell.isToday
                            ? AppColors.onPrimary
                            : isWeekend
                                ? AppColors.primary
                                : AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      width: double.infinity,
                      height: 12,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          subText,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 9.5,
                            height: 1.1,
                            fontWeight: cell.festival != null || cell.term != null ? FontWeight.w600 : FontWeight.w400,
                            color: subColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = _getMonthDays(displayYear, displayMonth);
    final selectedDetail = selectedDate == null ? null : _getDayDetail(selectedDate!);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: RepaintBoundary(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppColors.onSurface.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _shiftMonth(-1),
                      icon: Icon(Icons.chevron_left, size: 22, color: AppColors.primary),
                      visualDensity: VisualDensity.compact,
                      tooltip: '上月',
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: Text(
                        '$displayYear年$displayMonth月',
                        key: ValueKey('title-$displayYear-$displayMonth'),
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _shiftMonth(1),
                      icon: Icon(Icons.chevron_right, size: 22, color: AppColors.primary),
                      visualDensity: VisualDensity.compact,
                      tooltip: '下月',
                    ),
                    const Spacer(),
                    if (!isCurrentMonth)
                      TextButton(
                        onPressed: _backToToday,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: AppColors.primary,
                        ),
                        child: const Text('今', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close, size: 20, color: AppColors.onVariant),
                      visualDensity: VisualDensity.compact,
                      tooltip: '关闭',
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (var i = 0; i < _weekHeaders.length; i += 1)
                      Expanded(
                        child: Center(
                          child: Text(
                            _weekHeaders[i],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: i >= 5 ? AppColors.primary.withValues(alpha: 0.85) : AppColors.onVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onHorizontalDragEnd: (details) {
                    final v = details.primaryVelocity ?? 0;
                    if (v < -220) {
                      _shiftMonth(1);
                    } else if (v > 220) {
                      _shiftMonth(-1);
                    }
                  },
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeInOutCubic,
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.hardEdge,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 340),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      layoutBuilder: (currentChild, previousChildren) {
                        return Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            ...previousChildren,
                            ?currentChild,
                          ],
                        );
                      },
                      transitionBuilder: (child, animation) {
                        final beginX = slideDirection == 0 ? 0.0 : (slideDirection > 0 ? 0.045 : -0.045);
                        final offset = Tween<Offset>(begin: Offset(beginX, 0), end: Offset.zero).animate(animation);
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(position: offset, child: child),
                        );
                      },
                      child: _buildCalendarGrid(days),
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeInOutCubic,
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.hardEdge,
                  child: selectedDetail == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: RepaintBoundary(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              layoutBuilder: (currentChild, previousChildren) {
                                return Stack(
                                  alignment: Alignment.topCenter,
                                  children: [
                                    ...previousChildren,
                                    ?currentChild,
                                  ],
                                );
                              },
                              transitionBuilder: (child, animation) {
                                final offset = Tween<Offset>(begin: const Offset(0, 0.025), end: Offset.zero).animate(animation);
                                return FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(position: offset, child: child),
                                );
                              },
                              child: _DayDetailCard(
                                key: ValueKey('${selectedDate!.year}-${selectedDate!.month}-${selectedDate!.day}'),
                                detail: selectedDetail,
                              ),
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _LegendDot(color: AppColors.primary, label: '今日'),
                    const SizedBox(width: 12),
                    const _LegendDot(color: Color(0xFFB42318), label: '节日/休'),
                    const SizedBox(width: 12),
                    const _LegendDot(color: Color(0xFF2F6B3A), label: '节气'),
                    const SizedBox(width: 12),
                    const _LegendDot(color: Color(0xFF8A5A1E), label: '调休'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayDetailCard extends StatelessWidget {
  const _DayDetailCard({super.key, required this.detail});
  final DayDetail detail;

  @override
  Widget build(BuildContext context) {
    final yiText = detail.yi.isEmpty ? '诸事不宜' : detail.yi.take(8).join(' · ');
    final jiText = detail.ji.isEmpty ? '无' : detail.ji.take(8).join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${detail.solarLabel} · ${detail.weekLabel}',
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              if (detail.restMark.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    detail.restMark,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.primary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${detail.lunarLabel}  ·  ${detail.animalIcon}${detail.animal}年  ·  ${detail.zodiac}',
            style: TextStyle(fontSize: 12, color: AppColors.onSurface),
          ),
          const SizedBox(height: 2),
          Text(
            detail.ganzhiLine,
            style: TextStyle(fontSize: 11, color: AppColors.onVariant),
          ),
          if (detail.festivals.isNotEmpty || detail.term != null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final f in detail.festivals)
                  _DetailTag(text: f, bg: const Color(0xFFF8E4DC), fg: const Color(0xFFB42318)),
                if (detail.term != null)
                  _DetailTag(text: '节气 · ${detail.term!}', bg: const Color(0xFFE4EEDC), fg: const Color(0xFF2F6B3A)),
              ],
            ),
          ],
          const SizedBox(height: 8),
          _YiJiRow(badge: '宜', badgeBg: const Color(0xFFE4EEDC), badgeFg: const Color(0xFF2F6B3A), text: yiText),
          const SizedBox(height: 4),
          _YiJiRow(badge: '忌', badgeBg: const Color(0xFFF8E4DC), badgeFg: const Color(0xFFB42318), text: jiText),
          const SizedBox(height: 6),
          Text(
            '彭祖百忌：${detail.pengzu}',
            style: TextStyle(fontSize: 11, color: AppColors.onVariant),
          ),
          const SizedBox(height: 2),
          Text(
            '值神 ${detail.tianShen}  ·  ${detail.chongSha}  ·  月相 ${detail.yueXiang}',
            style: TextStyle(fontSize: 11, color: AppColors.onVariant),
          ),
        ],
      ),
    );
  }
}

class _DetailTag extends StatelessWidget {
  const _DetailTag({required this.text, required this.bg, required this.fg});
  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

class _YiJiRow extends StatelessWidget {
  const _YiJiRow({required this.badge, required this.badgeBg, required this.badgeFg, required this.text});
  final String badge;
  final Color badgeBg;
  final Color badgeFg;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 18,
          height: 18,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(5)),
          child: Text(badge, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: badgeFg)),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 11.5, height: 1.4, color: AppColors.onSurface)),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 10.5, color: AppColors.onVariant)),
      ],
    );
  }
}

class _LunarBlock extends StatelessWidget {
  const _LunarBlock({required this.day});
  final DayInfo day;

  @override
  Widget build(BuildContext context) {
    final subtleText = AppColors.onVariant.withValues(alpha: 0.70);
    // 第二视觉层级：农历比次要文字更清晰可见，但温和退居大数字之后
    final lunarColor = Color.lerp(AppColors.onSurface, AppColors.onVariant, 0.30)!;
    // 第三视觉层级：休/调休保持轻盈克制，不抢眼过农历
    final restTextColor = Color.lerp(AppColors.onVariant, AppColors.primary, 0.42)!.withValues(alpha: 0.84);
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
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: 14,
                      height: 1.1,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.6,
                      color: lunarColor,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      day.pengzu,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.1,
                        letterSpacing: 0.3,
                        color: subtleText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 64,
                height: 1,
                fontWeight: FontWeight.w600,
                letterSpacing: -2,
                color: AppColors.heroDay,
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
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(alpha: 0.34),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.20),
                          width: 0.6,
                        ),
                      ),
                      child: Text(
                        day.restMark,
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontSize: 11,
                          height: 1,
                          fontWeight: FontWeight.w400,
                          color: restTextColor,
                        ),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  Text(
                    day.weekLabel,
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
  const _TrackRow({super.key, required this.kind, required this.track, required this.now});
  final _TrackKind kind;
  final TrackInfo track;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final fallback = switch (kind) {
      _TrackKind.festival => const TrackNodeTheme(bg: Color(0xFFF8E4DC), ink: Color(0xFF8C2D22), accent: Color(0xFFB42318)),
      _TrackKind.term => const TrackNodeTheme(bg: Color(0xFFE4EEDC), ink: Color(0xFF345630), accent: Color(0xFF2F6B3A)),
      _TrackKind.zodiac => const TrackNodeTheme(bg: Color(0xFFF3EAD3), ink: Color(0xFF6B501E), accent: Color(0xFF9A7420)),
    };
    final fromTheme = trackNodeTheme(track.from, fallback: fallback);
    final toTheme = trackNodeTheme(track.to, fallback: fallback);
    // 左侧保留轻微时间流逝感，右侧饱满鲜活，整体提升色彩对比与通透度
    final fadedFromBg = Color.lerp(AppColors.surface, fromTheme.bg, 0.72)!;
    final midBg = Color.lerp(fadedFromBg, toTheme.bg, 0.52)!;
    final fadedFromInk = Color.lerp(fromTheme.ink, AppColors.onVariant, 0.36)!;
    final fadedFromAccent = Color.lerp(fromTheme.accent, AppColors.onVariant, 0.30)!;
    final activeInk = Color.lerp(fadedFromInk, toTheme.ink, track.progress)!;

    final category = switch (kind) {
      _TrackKind.festival => RiveTrackCategory.festival,
      _TrackKind.term => RiveTrackCategory.term,
      _TrackKind.zodiac => RiveTrackCategory.zodiac,
    };
    final leftIcon = RiveAnimationSlot(
      spec: riveSpecForTrackNode(category, track.from),
      fallback: TrackNodeIcon(name: track.from, color: fadedFromInk, subtle: true),
    );
    final rightIcon = RiveAnimationSlot(
      spec: riveSpecForTrackNode(category, track.to),
      fallback: TrackNodeIcon(name: track.to, color: toTheme.accent),
    );
    final centerLabel = track.days == 1 ? _formatCountdown(track.toDate, now) : '剩 ${track.days} 天';
    final showFromRest = kind == _TrackKind.festival && track.fromExtra != null;
    final showToRest = kind == _TrackKind.festival && track.extra != null;

    return RepaintBoundary(
      child: Container(
        constraints: const BoxConstraints(minHeight: 66),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [fadedFromBg, midBg, toTheme.bg],
            stops: const [0.0, 0.48, 1.0],
          ),
          border: Border.all(
            color: toTheme.accent.withValues(alpha: 0.22),
            width: 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: toTheme.accent.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: _TrackAtmosphereLayer(
                kind: kind,
                startColor: fadedFromAccent,
                endColor: toTheme.accent,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 60,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.fromMeta,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.1,
                            color: fadedFromInk.withValues(alpha: 0.56),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.from,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppFonts.display,
                            fontSize: 15,
                            height: 1.15,
                            fontWeight: FontWeight.w500,
                            color: fadedFromInk.withValues(alpha: 0.78),
                          ),
                        ),
                        if (showFromRest) ...[
                          const SizedBox(height: 2),
                          Text(
                            track.fromExtra!,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.1,
                              fontWeight: FontWeight.w500,
                              color: fadedFromAccent.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.34),
                      shape: BoxShape.circle,
                    ),
                    child: Opacity(
                      opacity: 0.62,
                      child: SizedBox(width: 24, height: 24, child: FittedBox(child: leftIcon)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _WalkingTrackProgress(
                      kind: kind,
                      progress: track.progress,
                      label: centerLabel,
                      startColor: fadedFromAccent,
                      endColor: toTheme.accent,
                      remainingTextColor: toTheme.ink,
                      walkerColor: activeInk,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.62),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: toTheme.accent.withValues(alpha: 0.16),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: 25,
                      height: 25,
                      child: FittedBox(child: rightIcon),
                    ),
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 60,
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
                            color: toTheme.ink.withValues(alpha: 0.85),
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
                            fontWeight: FontWeight.w700,
                            color: toTheme.ink,
                          ),
                        ),
                        if (showToRest) ...[
                          const SizedBox(height: 2),
                          Text(
                            track.extra!,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              color: toTheme.accent,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackAtmosphereLayer extends StatefulWidget {
  const _TrackAtmosphereLayer({
    required this.kind,
    required this.startColor,
    required this.endColor,
  });

  final _TrackKind kind;
  final Color startColor;
  final Color endColor;

  @override
  State<_TrackAtmosphereLayer> createState() => _TrackAtmosphereLayerState();
}

class _TrackAtmosphereLayerState extends State<_TrackAtmosphereLayer> with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();
    final ms = switch (widget.kind) {
      _TrackKind.festival => 3800,
      _TrackKind.term => 4800,
      _TrackKind.zodiac => 5600,
    };
    controller = AnimationController(vsync: this, duration: Duration(milliseconds: ms))..repeat();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _TrackAtmospherePainter(
            kind: widget.kind,
            t: controller.value,
            startColor: widget.startColor,
            endColor: widget.endColor,
          ),
        );
      },
    );
  }
}

class _TrackAtmospherePainter extends CustomPainter {
  const _TrackAtmospherePainter({
    required this.kind,
    required this.t,
    required this.startColor,
    required this.endColor,
  });

  final _TrackKind kind;
  final double t;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    // 顶部柔和光泽，增强通透与层次感
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withValues(alpha: 0.32), Colors.white.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.45));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.45), sheen);

    switch (kind) {
      case _TrackKind.festival:
        _paintFestivalSparks(canvas, size);
      case _TrackKind.term:
        _paintTermBreeze(canvas, size);
      case _TrackKind.zodiac:
        _paintZodiacCosmos(canvas, size);
    }
  }

  void _paintFestivalSparks(Canvas canvas, Size size) {
    // 节日礼花星火与暖光圆点，向上轻盈浮起并闪烁
    const seeds = [0.14, 0.28, 0.43, 0.58, 0.72, 0.86];
    for (var i = 0; i < seeds.length; i += 1) {
      final p = (t + i * 0.17) % 1.0;
      final x = size.width * seeds[i] + math.sin(p * math.pi * 2 + i) * 7;
      final y = size.height * (0.92 - p * 0.84);
      final alpha = math.sin(p * math.pi).clamp(0.0, 1.0) * 0.38;
      final color = Color.lerp(startColor, endColor, seeds[i])!.withValues(alpha: alpha);
      final r = 2.0 + (i % 3) * 0.9;
      canvas.drawCircle(Offset(x, y), r, Paint()..color = color);
      if (i.isEven) {
        final starPaint = Paint()
          ..color = color
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(x - r * 1.6, y), Offset(x + r * 1.6, y), starPaint);
        canvas.drawLine(Offset(x, y - r * 1.6), Offset(x, y + r * 1.6), starPaint);
      }
    }
  }

  void _paintTermBreeze(Canvas canvas, Size size) {
    // 节气微风气韵流线 + 飘舞叶影
    final phase = t * math.pi * 2;
    final wavePaint = Paint()
      ..color = endColor.withValues(alpha: 0.16)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var band = 0; band < 2; band += 1) {
      final path = Path();
      final baseY = size.height * (band == 0 ? 0.28 : 0.76);
      for (var x = 0.0; x <= size.width; x += 14) {
        final y = baseY + math.sin((x / size.width) * math.pi * 3 - phase + band * 1.6) * 4.2;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, wavePaint);
    }
    for (var i = 0; i < 4; i += 1) {
      final p = (t + i * 0.25) % 1.0;
      final x = size.width * p;
      final y = size.height * (0.22 + (i % 2) * 0.48) + math.sin(p * math.pi * 4 + i) * 5;
      final alpha = math.sin(p * math.pi).clamp(0.0, 1.0) * 0.34;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(math.sin(phase + i) * 0.6 + 0.4);
      canvas.drawOval(const Rect.fromLTWH(-3.6, -1.8, 7.2, 3.6), Paint()..color = endColor.withValues(alpha: alpha));
      canvas.restore();
    }
  }

  void _paintZodiacCosmos(Canvas canvas, Size size) {
    // 星座弧形星轨 + 闪烁星芒 + 斜向划过流星
    final arcPaint = Paint()
      ..color = endColor.withValues(alpha: 0.14)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(size.width * 0.52, size.height * 1.6), width: size.width * 0.92, height: size.height * 2.4),
      math.pi * 1.12,
      math.pi * 0.76,
      false,
      arcPaint,
    );
    const stars = [Offset(0.24, 0.24), Offset(0.41, 0.78), Offset(0.62, 0.22), Offset(0.76, 0.72), Offset(0.51, 0.45)];
    for (var i = 0; i < stars.length; i += 1) {
      final twinkle = 0.15 + 0.35 * ((math.sin(t * math.pi * 2 + i * 1.4) + 1) / 2);
      final pt = Offset(size.width * stars[i].dx, size.height * stars[i].dy);
      canvas.drawCircle(pt, 1.5 + (i % 2) * 0.7, Paint()..color = endColor.withValues(alpha: twinkle));
    }
    // 周期性划过的轻盈流星
    final meteorT = (t * 1.4) % 1.0;
    if (meteorT < 0.45) {
      final mp = meteorT / 0.45;
      final head = Offset(size.width * (0.22 + mp * 0.56), size.height * (0.14 + mp * 0.55));
      final tail = Offset(head.dx - 24, head.dy - 9);
      final fade = math.sin(mp * math.pi).clamp(0.0, 1.0) * 0.52;
      final meteorPaint = Paint()
        ..shader = LinearGradient(
          colors: [endColor.withValues(alpha: 0), endColor.withValues(alpha: fade)],
        ).createShader(Rect.fromPoints(tail, head))
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(tail, head, meteorPaint);
      canvas.drawCircle(head, 1.8, Paint()..color = Colors.white.withValues(alpha: fade));
    }
  }

  @override
  bool shouldRepaint(covariant _TrackAtmospherePainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.kind != kind || oldDelegate.startColor != startColor || oldDelegate.endColor != endColor;
  }
}

class _WalkingTrackProgress extends StatefulWidget {
  const _WalkingTrackProgress({
    required this.kind,
    required this.progress,
    required this.label,
    required this.startColor,
    required this.endColor,
    required this.remainingTextColor,
    required this.walkerColor,
  });

  final _TrackKind kind;
  final double progress;
  final String label;
  final Color startColor;
  final Color endColor;
  final Color remainingTextColor;
  final Color walkerColor;

  @override
  State<_WalkingTrackProgress> createState() => _WalkingTrackProgressState();
}

class _WalkingTrackProgressState extends State<_WalkingTrackProgress> with SingleTickerProviderStateMixin {
  late final AnimationController motion;

  @override
  void initState() {
    super.initState();
    final periodMs = switch (widget.kind) {
      _TrackKind.festival => 1100, // 欢跃冲刺 + 跳跃节拍
      _TrackKind.term => 1350, // 迎风大步跨跃 + 披风摆动
      _TrackKind.zodiac => 1500, // 踏星悬浮滑翔
    };
    motion = AnimationController(vsync: this, duration: Duration(milliseconds: periodMs))..repeat();
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.progress.clamp(0.08, 1.0);
    const totalHeight = 54.0;
    const barHeight = 16.0;
    const barTop = (totalHeight - barHeight) / 2 + 2;
    const walkerWidth = 24.0;
    const walkerHeight = 22.0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.08, end: target),
      duration: const Duration(milliseconds: 760),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          height: totalHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final fillWidth = (width * value).clamp(barHeight, width);
              final remainingWidth = width - fillWidth;
              final minLabelWidth = widget.label.contains(':') ? 54.0 : 40.0;
              final showInRemaining = remainingWidth >= minLabelWidth;
              final walkerLeft = (fillWidth - walkerWidth * 0.62).clamp(0.0, (width - walkerWidth).clamp(0.0, width));

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: barTop,
                    height: barHeight,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  widget.startColor.withValues(alpha: 0.16),
                                  widget.endColor.withValues(alpha: 0.22),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: fillWidth,
                            height: barHeight,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: LinearGradient(
                                  colors: [
                                    widget.startColor.withValues(alpha: 0.90),
                                    Color.lerp(widget.startColor, widget.endColor, value)!,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (showInRemaining)
                            Positioned(
                              left: fillWidth + 3,
                              right: 4,
                              top: 0,
                              bottom: 0,
                              child: Center(
                                child: Text(
                                  widget.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.fade,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 1,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                    color: widget.remainingTextColor.withValues(alpha: 0.94),
                                  ),
                                ),
                              ),
                            )
                          else
                            Positioned(
                              left: 4,
                              width: (fillWidth - 8).clamp(0.0, width),
                              top: 0,
                              bottom: 0,
                              child: Center(
                                child: Text(
                                  widget.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.fade,
                                  softWrap: false,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    height: 1,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: walkerLeft,
                    top: barTop - walkerHeight + 2,
                    width: walkerWidth,
                    height: walkerHeight,
                    child: RiveAnimationSlot(
                      spec: walkerRiveSpec,
                      fallback: AnimatedBuilder(
                        animation: motion,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _DynamicRunnerPainter(
                              kind: widget.kind,
                              t: motion.value,
                              color: widget.walkerColor,
                              accent: widget.endColor,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _DynamicRunnerPainter extends CustomPainter {
  const _DynamicRunnerPainter({
    required this.kind,
    required this.t,
    required this.color,
    required this.accent,
  });

  final _TrackKind kind;
  final double t;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    switch (kind) {
      case _TrackKind.festival:
        _paintFestivalSprinter(canvas, size);
      case _TrackKind.term:
        _paintTermLeaper(canvas, size);
      case _TrackKind.zodiac:
        _paintZodiacStarGlider(canvas, size);
    }
  }

  // 1. 节日轨道：冲刺奔跑 + 周期性欢呼腾跃（双手高举挥舞 + 速度残影）
  void _paintFestivalSprinter(Canvas canvas, Size size) {
    final stride = math.sin(t * math.pi * 4);
    // 后半拍蓄力欢跃腾空
    final jumpPhase = t > 0.6 ? math.sin(((t - 0.6) / 0.4) * math.pi) : 0.0;
    final lift = jumpPhase * 4.2 + stride.abs() * 1.1;

    final cx = size.width * 0.56;
    final head = Offset(cx + 2.2, 4.6 - lift * 0.65);
    final shoulder = Offset(cx + 1.2, 8.2 - lift * 0.65);
    final hip = Offset(cx - 1.2, 13.6 - lift * 0.6);
    final groundY = size.height - 1.2;

    // 速度感弧线残影
    final trail = Paint()
      ..color = accent.withValues(alpha: 0.42)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx - 9.5, shoulder.dy + 1), Offset(cx - 4.5, shoulder.dy + 1), trail);
    canvas.drawLine(Offset(cx - 8.0, hip.dy - 1), Offset(cx - 3.8, hip.dy - 1), trail);

    final bodyPaint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(head, 2.4, Paint()..color = color);
    canvas.drawLine(shoulder, hip, bodyPaint);

    // 跳跃时高举双手欢呼，奔跑时大幅甩臂
    final armPaint = Paint()
      ..color = color
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round;
    if (jumpPhase > 0.2) {
      canvas.drawLine(shoulder, Offset(shoulder.dx + 4.8, shoulder.dy - 4.2 * jumpPhase), armPaint);
      canvas.drawLine(shoulder, Offset(shoulder.dx - 3.8, shoulder.dy - 3.6 * jumpPhase), armPaint);
    } else {
      final armSwing = stride * 4.4;
      canvas.drawLine(shoulder, Offset(shoulder.dx + 1.4 + armSwing, shoulder.dy + 3.4 - armSwing.abs() * 0.3), armPaint);
      canvas.drawLine(shoulder, Offset(shoulder.dx - 0.6 - armSwing, shoulder.dy + 3.6), armPaint);
    }

    // 屈膝大跨步双腿
    final legPaint = Paint()
      ..color = color
      ..strokeWidth = 1.85
      ..strokeCap = StrokeCap.round;
    final legSwing = stride * 5.0;
    final frontKnee = Offset(hip.dx + 2.2 + legSwing * 0.55, hip.dy + 2.6 - lift * 0.35);
    final frontFoot = Offset(hip.dx + 1.2 + legSwing, groundY - lift * 0.55 - (stride > 0 ? stride * 2.0 : 0));
    final backKnee = Offset(hip.dx - 1.2 - legSwing * 0.45, hip.dy + 2.8 - lift * 0.25);
    final backFoot = Offset(hip.dx - 2.6 - legSwing, groundY - lift * 0.45 - (stride < 0 ? -stride * 2.2 : 0));
    canvas.drawLine(hip, frontKnee, legPaint);
    canvas.drawLine(frontKnee, frontFoot, legPaint);
    canvas.drawLine(hip, backKnee, legPaint);
    canvas.drawLine(backKnee, backFoot, legPaint);
  }

  // 2. 节气轨道：迎风披风旅人（蓄力跨跃 + 飘扬长巾 + 脚下微风）
  void _paintTermLeaper(Canvas canvas, Size size) {
    final phase = t * math.pi * 2;
    final leap = math.sin(phase).abs();
    final stride = math.cos(phase);
    final lift = leap * 3.2;

    final cx = size.width * 0.58;
    final head = Offset(cx + 1.8, 4.8 - lift * 0.65);
    final shoulder = Offset(cx + 0.8, 8.2 - lift * 0.65);
    final hip = Offset(cx - 1.4, 13.6 - lift * 0.55);
    final groundY = size.height - 1.2;

    // 随风波浪翻飞的长围巾/披风
    final scarfWave = math.sin(phase * 2) * 2.6;
    final scarf = Path()
      ..moveTo(shoulder.dx - 0.5, shoulder.dy + 0.4)
      ..quadraticBezierTo(shoulder.dx - 5.2, shoulder.dy - 1.2 + scarfWave * 0.5, shoulder.dx - 9.8, shoulder.dy + 1.4 - scarfWave);
    canvas.drawPath(
      scarf,
      Paint()
        ..color = accent
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    final bodyPaint = Paint()
      ..color = color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(head, 2.3, Paint()..color = color);
    canvas.drawLine(shoulder, hip, bodyPaint);

    // 舒展平衡双臂
    final armPaint = Paint()
      ..color = color
      ..strokeWidth = 1.55
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(shoulder, Offset(shoulder.dx + 4.4, shoulder.dy + 1.2 - leap * 2.2), armPaint);
    canvas.drawLine(shoulder, Offset(shoulder.dx - 3.6, shoulder.dy + 2.8 + stride * 1.4), armPaint);

    // 跨跃步态
    final legPaint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(hip, Offset(hip.dx + 4.8 * stride + 1.5, groundY - lift * 0.6), legPaint);
    canvas.drawLine(hip, Offset(hip.dx - 4.4 * stride - 1.0, groundY - lift * 0.45), legPaint);

    // 脚下气流弧线
    canvas.drawArc(
      Rect.fromLTWH(cx - 10, groundY - 3.4, 9, 3.6),
      0.2,
      2.4,
      false,
      Paint()
        ..color = accent.withValues(alpha: 0.48)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  // 3. 星座轨道：踏星凌空滑翔（悬浮起伏 + 前扑双臂 + 闪烁星尘尾迹）
  void _paintZodiacStarGlider(Canvas canvas, Size size) {
    final phase = t * math.pi * 2;
    final hover = math.sin(phase) * 2.6;
    final kick = math.sin(phase * 2) * 2.4;

    final cx = size.width * 0.60;
    final head = Offset(cx + 3.4, 6.2 + hover);
    final shoulder = Offset(cx + 1.2, 8.6 + hover);
    final hip = Offset(cx - 3.2, 12.2 + hover * 0.9);

    // 三颗闪烁渐隐星尘尾迹
    for (var i = 0; i < 3; i += 1) {
      final alpha = (0.75 - i * 0.22) * (0.65 + 0.35 * math.sin(phase + i * 1.3));
      final sx = hip.dx - 3.2 - i * 3.1;
      final sy = hip.dy + 1.8 + math.sin(phase + i) * 1.4;
      canvas.drawCircle(Offset(sx, sy), 1.8 - i * 0.35, Paint()..color = accent.withValues(alpha: alpha.clamp(0.15, 0.9)));
    }

    final bodyPaint = Paint()
      ..color = color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(head, 2.3, Paint()..color = color);
    // 前倾滑翔身姿
    canvas.drawLine(shoulder, hip, bodyPaint);

    // 前伸与后展双臂
    final armPaint = Paint()
      ..color = color
      ..strokeWidth = 1.55
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(shoulder, Offset(shoulder.dx + 5.2, shoulder.dy - 1.6 - hover * 0.3), armPaint);
    canvas.drawLine(shoulder, Offset(shoulder.dx - 1.8, shoulder.dy + 3.4), armPaint);

    // 凌空交替轻踢双腿
    final legPaint = Paint()
      ..color = color
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(hip, Offset(hip.dx - 4.2, hip.dy + 3.6 + kick * 0.6), legPaint);
    canvas.drawLine(hip, Offset(hip.dx - 1.8, hip.dy + 5.0 - kick * 0.6), legPaint);
  }

  @override
  bool shouldRepaint(covariant _DynamicRunnerPainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.kind != kind || oldDelegate.color != color || oldDelegate.accent != accent;
  }
}

enum _SyncButtonState { idle, success, error }

class _TodoPanel extends StatefulWidget {
  const _TodoPanel({
    super.key,
    required this.todos,
    required this.onAdd,
    required this.onToggle,
    required this.showSyncButton,
    required this.syncState,
    required this.onSync,
  });

  final List<Todo> todos;
  final VoidCallback onAdd;
  final ValueChanged<String> onToggle;
  final bool showSyncButton;
  final _SyncButtonState syncState;
  final VoidCallback onSync;

  @override
  State<_TodoPanel> createState() => _TodoPanelState();
}

class _TodoPanelState extends State<_TodoPanel> {
  static const _allKey = '__all__';
  String? selectedKey;

  Widget _buildModeChip({required String label, required bool active, required VoidCallback onTap}) {
    return Material(
      color: active ? AppColors.primaryContainer : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? AppColors.primary : AppColors.onVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTodoTile(Todo item, int colorIndex, {bool timeOnly = false}) {
    final timeLabel = item.dueDate == null
        ? null
        : timeOnly
            ? formatTimeHms(item.dueDate!)
            : formatDueDate(item.dueDate!);
    return Material(
      color: todoTints[colorIndex % todoTints.length],
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => widget.onToggle(item.id),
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
                    color: Colors.transparent,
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
                        item.text,
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.onSurface,
                        ),
                      ),
                      if (timeLabel != null)
                        Text(
                          timeLabel,
                          style: TextStyle(fontSize: 11, color: AppColors.onVariant),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = sortTodosByTime(widget.todos.where((item) => !item.done));
    final groups = groupTodosByDate(pending);
    final activeKey = selectedKey == _allKey
        ? _allKey
        : groups.any((g) => g.key == selectedKey)
            ? selectedKey
            : nearestDateKey(groups);
    final isAll = activeKey == _allKey || activeKey == null;
    final visibleItems = isAll
        ? pending
        : groups.firstWhere((g) => g.key == activeKey, orElse: () => groups.first).items;

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text('待办', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.showSyncButton) ...[
                        _SyncButton(state: widget.syncState, onTap: widget.onSync),
                        const SizedBox(width: 8),
                      ],
                      _AddButton(onAdd: widget.onAdd),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildModeChip(
                  label: '全部',
                  active: isAll,
                  onTap: () => setState(() => selectedKey = _allKey),
                ),
                for (final g in groups) ...[
                  const SizedBox(width: 6),
                  _buildModeChip(
                    label: g.label,
                    active: !isAll && activeKey == g.key,
                    onTap: () => setState(() => selectedKey = g.key),
                  ),
                ],
              ],
            ),
          ),
          for (var i = 0; i < visibleItems.length; i += 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _buildTodoTile(
                visibleItems[i],
                i,
                timeOnly: !isAll && visibleItems[i].dueDate != null,
              ),
            ),
        ],
      ),
    );
  }
}

class _QuotePanel extends StatefulWidget {
  const _QuotePanel({
    super.key,
    required this.quote,
    required this.onAdd,
    required this.onTripleTap,
  });
  final Quote quote;
  final VoidCallback onAdd;
  final VoidCallback onTripleTap;

  @override
  State<_QuotePanel> createState() => _QuotePanelState();
}

class _QuotePanelState extends State<_QuotePanel> {
  int _tapCount = 0;
  DateTime? _lastTapAt;

  void _handleTap() {
    final now = DateTime.now();
    if (_lastTapAt != null && now.difference(_lastTapAt!) <= const Duration(milliseconds: 800)) {
      _tapCount += 1;
    } else {
      _tapCount = 1;
    }
    _lastTapAt = now;
    if (_tapCount >= 3) {
      _tapCount = 0;
      _lastTapAt = null;
      widget.onTripleTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: Container(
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
                        Flexible(
                          child: Text(
                            widget.quote.cite,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppFonts.display,
                              fontSize: 22,
                              height: 1,
                              letterSpacing: 1.6,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          height: 18,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(999)),
                          child: Text(
                            widget.quote.schoolName,
                            style: TextStyle(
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
                  Align(alignment: Alignment.centerRight, child: _AddButton(onAdd: widget.onAdd)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _BalancedQuoteText(
              text: widget.quote.text,
              singleLine: widget.quote.singleLine,
              style: TextStyle(fontFamily: AppFonts.display, fontSize: 23, height: 36 / 23, color: AppColors.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalancedQuoteText extends StatelessWidget {
  const _BalancedQuoteText({
    required this.text,
    required this.style,
    this.singleLine = false,
  });

  final String text;
  final TextStyle style;
  final bool singleLine;

  static List<String> _splitClauses(String input) {
    final matches = RegExp(r'[^，。；：、？！\n]+[，。；：、？！]*[”」』》）]*').allMatches(input);
    final raw = [
      for (final m in matches)
        if (m.group(0)!.trim().isNotEmpty) m.group(0)!.trim(),
    ];
    if (raw.isEmpty) return [input];

    final merged = <String>[];
    for (final part in raw) {
      if (merged.isNotEmpty && RegExp(r'^[，。；：、？！”」』》）]+$').hasMatch(part)) {
        merged[merged.length - 1] = '${merged.last}$part';
      } else {
        merged.add(part);
      }
    }
    return merged;
  }

  double _measureWidth(String line, TextDirection direction, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: line, style: style),
      maxLines: 1,
      textDirection: direction,
      textScaler: scaler,
    )..layout();
    return painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final explicitLines = text.contains('\n')
        ? text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        late final List<String> lines;
        if (singleLine) {
          lines = [text.replaceAll('\n', '').trim()];
        } else if (explicitLines != null && explicitLines.isNotEmpty) {
          // 尊重显式 \n 分行：每行严格保持整句不拆行
          lines = explicitLines;
        } else {
          final clauses = _splitClauses(text);
          lines = <String>[];
          var current = '';
          for (final clause in clauses) {
            final candidate = current.isEmpty ? clause : '$current$clause';
            if (current.isEmpty || _measureWidth(candidate, direction, scaler) <= maxW) {
              current = candidate;
            } else {
              lines.add(current);
              current = clause;
            }
          }
          if (current.isNotEmpty) lines.add(current);
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (final line in lines)
              SizedBox(
                width: maxW,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      line,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: style,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuoteManagerDialog extends StatefulWidget {
  const _QuoteManagerDialog({
    required this.initialUrl,
    required this.initialQuotes,
    required this.onChanged,
  });

  final String initialUrl;
  final List<Quote> initialQuotes;
  final void Function(String url, List<Quote> quotes) onChanged;

  @override
  State<_QuoteManagerDialog> createState() => _QuoteManagerDialogState();
}

class _QuoteManagerDialogState extends State<_QuoteManagerDialog> {
  late final TextEditingController urlController;
  late List<Quote> items;
  bool loading = false;
  String? statusText;
  bool isError = false;

  @override
  void initState() {
    super.initState();
    urlController = TextEditingController(text: widget.initialUrl);
    items = List<Quote>.from(widget.initialQuotes);
  }

  @override
  void dispose() {
    urlController.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    final url = urlController.text.trim();
    if (url.isEmpty) {
      setState(() {
        statusText = '请先输入外部语录链接地址';
        isError = true;
      });
      return;
    }
    setState(() {
      loading = true;
      statusText = null;
      isError = false;
    });
    try {
      await saveQuoteUrl(url);
      final fetched = await fetchQuotesFromUrl(url);
      final existingTexts = items.map((e) => e.text).toSet();
      final added = fetched.where((e) => !existingTexts.contains(e.text)).toList();
      final next = [...added, ...items];
      await saveCustomQuotes(next);
      if (!mounted) return;
      setState(() {
        items = next;
        loading = false;
        statusText = added.isEmpty
            ? '链接中的 ${fetched.length} 条语录均已存在'
            : '已下载并保存 ${added.length} 条新语录（共 ${next.length} 条）';
        isError = false;
      });
      widget.onChanged(url, next);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        loading = false;
        statusText = err.toString().replaceFirst('Exception: ', '').replaceFirst('FormatException: ', '');
        isError = true;
      });
    }
  }

  Future<void> _deleteAt(int index) async {
    final next = List<Quote>.from(items)..removeAt(index);
    await saveCustomQuotes(next);
    if (!mounted) return;
    setState(() {
      items = next;
      statusText = '已删除该条语录';
      isError = false;
    });
    widget.onChanged(urlController.text.trim(), next);
  }

  Future<void> _clearAll() async {
    await saveCustomQuotes(const []);
    if (!mounted) return;
    setState(() {
      items = [];
      statusText = '已清空所有外部语录';
      isError = false;
    });
    widget.onChanged(urlController.text.trim(), const []);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text('外部语录管理', style: TextStyle(fontFamily: AppFonts.display, fontSize: 22, color: AppColors.onSurface)),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: urlController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                hintText: 'https://example.com/quotes.json',
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.outline),
                ),
              ),
              onSubmitted: (_) => loading ? null : _download(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: loading ? null : _download,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                    ),
                    child: Text(loading ? '下载中...' : '下载并保存'),
                  ),
                ),
                if (items.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: loading ? null : _clearAll,
                    child: const Text('清空'),
                  ),
                ],
              ],
            ),
            if (statusText != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  statusText!,
                  style: TextStyle(
                    fontSize: 12,
                    color: isError ? const Color(0xFFB42318) : const Color(0xFF2F6B3A),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text(
              '已保存外部语录（${items.length}）',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onVariant),
            ),
            const SizedBox(height: 6),
            if (items.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '暂无外部语录。支持 JSON（对象数组或字符串数组）及纯文本 / Markdown 链接。',
                  style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.onVariant),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Container(
                      padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.text,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, color: AppColors.onSurface),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.cite} · ${item.schoolName}',
                                  style: TextStyle(fontSize: 11, color: AppColors.onVariant),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _deleteAt(index),
                            icon: Icon(Icons.delete_outline, size: 18, color: AppColors.onVariant),
                            tooltip: '删除',
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
      ],
    );
  }
}

class _SyncButton extends StatelessWidget {
  const _SyncButton({required this.state, required this.onTap});
  final _SyncButtonState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = switch (state) {
      _SyncButtonState.idle => AppColors.primaryContainer,
      _SyncButtonState.success => const Color(0xFFD9F0DF),
      _SyncButtonState.error => const Color(0xFFFADAD6),
    };
    final fg = switch (state) {
      _SyncButtonState.idle => AppColors.onPrimaryContainer,
      _SyncButtonState.success => const Color(0xFF1E6B34),
      _SyncButtonState.error => const Color(0xFFB42318),
    };
    return Semantics(
      button: true,
      label: '同步 Google 日历',
      child: SizedBox(
        width: 40,
        height: 40,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Center(child: Icon(Icons.sync_rounded, size: 20, color: fg)),
            ),
          ),
        ),
      ),
    );
  }
}

class _BlockingSyncDialog extends StatelessWidget {
  const _BlockingSyncDialog();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.onSurface.withValues(alpha: 0.16),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.8, color: AppColors.primary),
              ),
              const SizedBox(height: 14),
              Text(
                '正在同步至 Google 日历...',
                style: TextStyle(
                  fontFamily: AppFonts.display,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '请稍候，同步期间请勿操作',
                style: TextStyle(fontSize: 12, color: AppColors.onVariant),
              ),
            ],
          ),
        ),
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
            child: Center(child: Text('+', style: TextStyle(fontSize: 24, height: 26 / 24, color: AppColors.onPrimaryContainer))),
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
    dueDate = defaultDueDate();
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
      errorText = next.isBefore(minTime) ? '时间需晚于当前时间至少 5 分钟' : null;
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
      setState(() => errorText = '时间需晚于当前时间至少 5 分钟');
      return;
    }
    Navigator.pop(context, (text: text, dueDate: dueDate));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceLow,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text('记下今天要做的事', style: TextStyle(fontFamily: AppFonts.display, fontSize: 25, color: AppColors.onSurface)),
      content: SizedBox(
        width: 350,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              maxLength: 24,
              autofocus: true,
              style: TextStyle(fontSize: 16, color: AppColors.onSurface),
              decoration: InputDecoration(
                hintText: '例如：整理年终清单',
                counterText: '',
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.outline)),
              ),
              onSubmitted: (_) => submit(),
            ),
            const SizedBox(height: 16),
            _PickerTile(label: '日期', value: formatDateOnly(dueDate), onTap: pickDate),
            const SizedBox(height: 10),
            _PickerTile(label: '时间', value: formatTimeHms(dueDate), onTap: pickTime),
            if (errorText != null)
              Padding(
                padding: const EdgeInsets.only(top: 10, left: 2),
                child: Text(errorText!, style: const TextStyle(fontSize: 12.5, color: Color(0xFFB42318))),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(
          onPressed: submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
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
              Text(label, style: TextStyle(fontSize: 14, color: AppColors.onVariant)),
              const Spacer(),
              Text(value, style: TextStyle(fontSize: 14, color: AppColors.onSurface)),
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
                style: TextStyle(fontSize: 16, color: AppColors.onSurface),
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
      title: Text('选择时间', style: TextStyle(fontFamily: AppFonts.display, fontSize: 22, color: AppColors.onSurface)),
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

class _SurpriseActionButton extends StatefulWidget {
  const _SurpriseActionButton({
    required this.onTap,
    required this.onLongPress,
    required this.onSwipeLeft,
    required this.onSwipeRight,
  });

  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeRight;

  @override
  State<_SurpriseActionButton> createState() => _SurpriseActionButtonState();
}

class _SurpriseActionButtonState extends State<_SurpriseActionButton> {
  double _dragDx = 0;

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragDx = (_dragDx + details.delta.dx * 0.45).clamp(-26.0, 26.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final dx = _dragDx;
    setState(() => _dragDx = 0);
    if (velocity < -240 || dx <= -14) {
      HapticFeedback.selectionClick();
      widget.onSwipeLeft();
    } else if (velocity > 240 || dx >= 14) {
      HapticFeedback.selectionClick();
      widget.onSwipeRight();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: () => setState(() => _dragDx = 0),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(_dragDx, 0, 0),
        child: Material(
          color: AppColors.primary,
          shape: const StadiumBorder(),
          elevation: 2,
          shadowColor: AppColors.primary.withValues(alpha: 0.35),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: widget.onTap,
            onLongPress: () {
              HapticFeedback.mediumImpact();
              widget.onLongPress();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 132, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    '惊喜',
                    style: TextStyle(
                      letterSpacing: 3,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SurpriseGuideDialog extends StatelessWidget {
  const _SurpriseGuideDialog({
    required this.leftLabel,
    required this.rightLabel,
  });

  final String leftLabel;
  final String rightLabel;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 92),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                color: AppColors.onSurface.withValues(alpha: 0.14),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    '「惊喜」按钮玩法',
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const _GuideItem(badge: '单击', text: '随机打开日历、待办、语录或设置页面'),
              const SizedBox(height: 6),
              const _GuideItem(badge: '长按', text: '以列表预览全部页面，点选直达'),
              const SizedBox(height: 6),
              _GuideItem(badge: '左滑', text: '快捷打开「$leftLabel」（可在设置自定义）'),
              const SizedBox(height: 6),
              _GuideItem(badge: '右滑', text: '快捷打开「$rightLabel」（可在设置自定义）'),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('知道了'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideItem extends StatelessWidget {
  const _GuideItem({required this.badge, required this.text});
  final String badge;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 40,
          padding: const EdgeInsets.symmetric(vertical: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            badge,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 12.5, color: AppColors.onSurface)),
        ),
      ],
    );
  }
}
