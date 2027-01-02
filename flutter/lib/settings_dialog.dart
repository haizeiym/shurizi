import 'package:material_ui/material_ui.dart';

import 'google_calendar_sync.dart';
import 'store_update.dart';
import 'theme.dart';
import 'types.dart';

const appVersionName = '1.0.0';
const appBuildNumber = 1;

IconData iconForSurprisePage(SurprisePage page) {
  return switch (page) {
    SurprisePage.calendar => Icons.calendar_month_rounded,
    SurprisePage.createTodo => Icons.add_task_rounded,
    SurprisePage.completedTodos => Icons.task_alt_rounded,
    SurprisePage.quoteManager => Icons.auto_stories_rounded,
    SurprisePage.settings => Icons.tune_rounded,
  };
}

class PagePreviewDialog extends StatelessWidget {
  const PagePreviewDialog({
    super.key,
    required this.summaries,
    required this.onSelect,
  });

  final Map<SurprisePage, String> summaries;
  final ValueChanged<SurprisePage> onSelect;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.onSurface.withValues(alpha: 0.14),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '页面预览',
                  style: TextStyle(fontFamily: AppFonts.display, fontSize: 22, color: AppColors.onSurface),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, size: 20, color: AppColors.onVariant),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < SurprisePage.values.length; i += 1) ...[
              if (i > 0) const SizedBox(height: 8),
              _PreviewTile(
                page: SurprisePage.values[i],
                summary: summaries[SurprisePage.values[i]] ?? SurprisePage.values[i].subtitle,
                onTap: () {
                  Navigator.pop(context);
                  onSelect(SurprisePage.values[i]);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({
    required this.page,
    required this.summary,
    required this.onTap,
  });

  final SurprisePage page;
  final String summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(iconForSurprisePage(page), size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      page.label,
                      style: TextStyle(
                        fontFamily: AppFonts.display,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: AppColors.onVariant),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.onVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({
    super.key,
    required this.initialSettings,
    required this.onSettingsChanged,
  });

  final AppSettings initialSettings;
  final ValueChanged<AppSettings> onSettingsChanged;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late AppSettings settings;
  bool checkingUpdate = false;
  bool hasStoreUpdate = false;
  bool canInAppUpdate = false;
  String? updateMessage;
  CalendarSyncStatus? calendarStatus;

  @override
  void initState() {
    super.initState();
    settings = widget.initialSettings;
    _refreshCalendarStatus();
  }

  Future<void> _refreshCalendarStatus() async {
    final status = await getGoogleCalendarStatus();
    if (!mounted) return;
    setState(() => calendarStatus = status);
  }

  Future<void> _toggleGoogleCalendar(bool enabled) async {
    if (enabled) {
      final granted = await requestGoogleCalendarPermission();
      await _refreshCalendarStatus();
      if (!mounted) return;
      if (!granted && (calendarStatus?.supported ?? false)) {
        _update(settings.copyWith(syncGoogleCalendar: false));
        return;
      }
    }
    _update(settings.copyWith(syncGoogleCalendar: enabled));
  }

  void _update(AppSettings next) {
    setState(() => settings = next);
    widget.onSettingsChanged(next);
  }

  Future<void> _checkUpdate() async {
    setState(() {
      checkingUpdate = true;
      updateMessage = null;
      hasStoreUpdate = false;
      canInAppUpdate = false;
    });
    final res = await checkForStoreUpdate(
      currentVersion: appVersionName,
      currentBuild: appBuildNumber,
    );
    if (!mounted) return;
    setState(() {
      checkingUpdate = false;
      hasStoreUpdate = res.hasUpdate;
      canInAppUpdate = res.canInAppUpdate;
      updateMessage = res.message;
    });
  }

  Future<void> _goUpdate() async {
    final ok = await startStoreUpdate(preferInApp: canInAppUpdate);
    if (!mounted || ok) return;
    setState(() => updateMessage = '无法打开 Google Play，请确认设备已安装商店或浏览器。');
  }

  Future<void> _openStore() async {
    final ok = await openGooglePlayStore();
    if (!mounted || ok) return;
    setState(() => updateMessage = '无法打开 Google Play 商店页。');
  }

  Future<void> _openCustomColorPicker() async {
    final seed = settings.customThemeColor != null ? Color(settings.customThemeColor!) : AppColors.primary;
    final picked = await showDialog<Color>(
      context: context,
      builder: (context) => _CustomColorPickerDialog(initialColor: seed),
    );
    if (picked == null || !mounted) return;
    _update(settings.copyWith(themeId: customThemeId, customThemeColor: picked.toARGB32()));
  }

  String _calendarSubtitle() {
    final status = calendarStatus;
    if (status == null || !status.supported) {
      return '开启后自动同步 Google 日历，关闭时可在待办栏手动同步';
    }
    if (!settings.syncGoogleCalendar) return '已关闭，可在待办面板点击同步按钮手动同步';
    if (!status.granted) return '开启后将请求日历权限并优先绑定 Google 日历';
    if (status.calendarName.isEmpty) return '已授权，未检测到可写日历账户';
    return status.isGoogle
        ? '已开启自动同步（Google 日历：${status.calendarName}）'
        : '已开启自动同步（系统日历：${status.calendarName}）';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(28),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('设置', style: TextStyle(fontFamily: AppFonts.display, fontSize: 22, color: AppColors.onSurface)),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, size: 20, color: AppColors.onVariant),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const _SectionLabel('惊喜按钮手势'),
              const SizedBox(height: 6),
              _GestureDropdownRow<SurprisePage?>(
                label: '长按打开',
                value: settings.longPressPage,
                items: [
                  const DropdownMenuItem<SurprisePage?>(value: null, child: Text('全部页面预览列表')),
                  for (final page in SurprisePage.values)
                    DropdownMenuItem<SurprisePage?>(value: page, child: Text(page.label)),
                ],
                onChanged: (val) => _update(
                  val == null
                      ? settings.copyWith(clearLongPressPage: true)
                      : settings.copyWith(longPressPage: val),
                ),
              ),
              const SizedBox(height: 6),
              _GestureDropdownRow<SurprisePage>(
                label: '左滑打开',
                value: settings.leftSwipePage,
                items: [
                  for (final page in SurprisePage.values)
                    DropdownMenuItem<SurprisePage>(value: page, child: Text(page.label)),
                ],
                onChanged: (val) {
                  if (val != null) _update(settings.copyWith(leftSwipePage: val));
                },
              ),
              const SizedBox(height: 6),
              _GestureDropdownRow<SurprisePage>(
                label: '右滑打开',
                value: settings.rightSwipePage,
                items: [
                  for (final page in SurprisePage.values)
                    DropdownMenuItem<SurprisePage>(value: page, child: Text(page.label)),
                ],
                onChanged: (val) {
                  if (val != null) _update(settings.copyWith(rightSwipePage: val));
                },
              ),
              const SizedBox(height: 14),
              const _SectionLabel('主题色'),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < appThemePresets.length; i += 1) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _ThemeChip(
                        preset: appThemePresets[i],
                        selected: settings.themeId == appThemePresets[i].id,
                        onTap: () => _update(settings.copyWith(themeId: appThemePresets[i].id)),
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Expanded(
                    child: _CustomThemeChip(
                      color: settings.customThemeColor != null ? Color(settings.customThemeColor!) : AppColors.primary,
                      selected: settings.themeId == customThemeId,
                      onTap: _openCustomColorPicker,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const _SectionLabel('同步与桌面小组件'),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('自动同步', style: TextStyle(fontSize: 13.5, color: AppColors.onSurface)),
                              const SizedBox(height: 2),
                              Text(
                                _calendarSubtitle(),
                                style: TextStyle(fontSize: 11, color: AppColors.onVariant),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: settings.syncGoogleCalendar,
                          activeThumbColor: AppColors.primary,
                          onChanged: _toggleGoogleCalendar,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '桌面小组件：长按手机桌面添加「数日子小组件」，支持节日倒计时、待办显示与快捷 + 添加。',
                      style: TextStyle(fontSize: 11, height: 1.35, color: AppColors.onVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const _SectionLabel('关于与更新'),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('版本信息', style: TextStyle(fontSize: 13, color: AppColors.onVariant)),
                        const Spacer(),
                        Text(
                          '数日子 v$appVersionName ($appBuildNumber)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.onSurface),
                        ),
                      ],
                    ),
                    if (isGooglePlayUpdateSupported) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text('软件更新', style: TextStyle(fontSize: 13, color: AppColors.onVariant)),
                          const Spacer(),
                          if (hasStoreUpdate) ...[
                            FilledButton(
                              onPressed: _goUpdate,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('立即更新', style: TextStyle(fontSize: 12)),
                            ),
                            const SizedBox(width: 6),
                          ],
                          FilledButton.tonal(
                            onPressed: checkingUpdate ? null : _checkUpdate,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryContainer,
                              foregroundColor: AppColors.onPrimaryContainer,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(checkingUpdate ? '检查中...' : '检查更新', style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text('Google Play', style: TextStyle(fontSize: 13, color: AppColors.onVariant)),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _openStore,
                          icon: Icon(Icons.open_in_new_rounded, size: 14, color: AppColors.primary),
                          label: Text('前往商店页', style: TextStyle(fontSize: 12, color: AppColors.primary)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    if (updateMessage != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        updateMessage!,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: hasStoreUpdate ? AppColors.primary : const Color(0xFF2F6B3A),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onVariant),
    );
  }
}

class _GestureDropdownRow<T> extends StatelessWidget {
  const _GestureDropdownRow({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 13.5, color: AppColors.onSurface)),
          const Spacer(),
          DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isDense: true,
              borderRadius: BorderRadius.circular(12),
              dropdownColor: AppColors.surfaceLow,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomThemeChip extends StatelessWidget {
  const _CustomThemeChip({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = buildCustomThemePreset(color);
    return Material(
      color: selected ? preview.primaryContainer : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? preview.primary : AppColors.outline.withValues(alpha: 0.6),
              width: selected ? 1.4 : 0.8,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: selected
                      ? null
                      : const SweepGradient(
                          colors: [
                            Color(0xFFD94B34),
                            Color(0xFFE8A838),
                            Color(0xFF3E8E5A),
                            Color(0xFF386CB0),
                            Color(0xFF8E4B9E),
                            Color(0xFFD94B34),
                          ],
                        ),
                  color: selected ? preview.primary : null,
                ),
                child: Icon(
                  selected ? Icons.check_rounded : Icons.palette_outlined,
                  size: 13,
                  color: selected ? preview.onPrimary : Colors.white,
                ),
              ),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '自定义',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? preview.onPrimaryContainer : AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomColorPickerDialog extends StatefulWidget {
  const _CustomColorPickerDialog({required this.initialColor});
  final Color initialColor;

  @override
  State<_CustomColorPickerDialog> createState() => _CustomColorPickerDialogState();
}

class _CustomColorPickerDialogState extends State<_CustomColorPickerDialog> {
  static const _quickColors = <({String name, Color color})>[
    (name: '胭脂', color: Color(0xFF9E2A47)),
    (name: '竹月', color: Color(0xFF2B6777)),
    (name: '黛紫', color: Color(0xFF5D4378)),
    (name: '苔绿', color: Color(0xFF4B6B3B)),
    (name: '秋褐', color: Color(0xFF7D5333)),
    (name: '墨玉', color: Color(0xFF3E4A52)),
  ];

  late double hue;
  late double saturation;
  late double lightness;
  late final TextEditingController hexController;

  Color get currentColor => HSLColor.fromAHSL(1, hue, saturation, lightness).toColor();

  @override
  void initState() {
    super.initState();
    final hsl = HSLColor.fromColor(widget.initialColor);
    hue = hsl.hue;
    saturation = hsl.saturation.clamp(0.20, 0.85);
    lightness = hsl.lightness.clamp(0.24, 0.52);
    hexController = TextEditingController(text: _toHex(currentColor));
  }

  @override
  void dispose() {
    hexController.dispose();
    super.dispose();
  }

  String _toHex(Color c) {
    final rgb = c.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  void _syncHex() {
    final text = _toHex(currentColor);
    if (hexController.text != text) {
      hexController.text = text;
    }
  }

  void _applyColor(Color c) {
    final hsl = HSLColor.fromColor(c);
    setState(() {
      hue = hsl.hue;
      saturation = hsl.saturation.clamp(0.20, 0.85);
      lightness = hsl.lightness.clamp(0.24, 0.52);
      _syncHex();
    });
  }

  void _onHexSubmitted(String raw) {
    final cleaned = raw.trim().replaceFirst('#', '');
    if (cleaned.length != 6) return;
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed == null) return;
    _applyColor(Color(0xFF000000 | parsed));
  }

  @override
  Widget build(BuildContext context) {
    final preview = buildCustomThemePreset(currentColor);
    return AlertDialog(
      backgroundColor: AppColors.surfaceLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text('自定义主题色', style: TextStyle(fontFamily: AppFonts.display, fontSize: 22, color: AppColors.onSurface)),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 实时纸感主题预览卡片
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: preview.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: preview.outline),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: preview.primary, borderRadius: BorderRadius.circular(11)),
                      child: Text(
                        '日',
                        style: TextStyle(fontFamily: AppFonts.display, fontSize: 18, color: preview.onPrimary),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '数日子 · 主题预览',
                            style: TextStyle(fontFamily: AppFonts.display, fontSize: 15, fontWeight: FontWeight.w600, color: preview.heroDay),
                          ),
                          const SizedBox(height: 2),
                          Text('背景、文字与轨道将同步联动', style: TextStyle(fontSize: 11, color: preview.onVariant)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text('色相', style: TextStyle(fontSize: 12, color: AppColors.onVariant)),
              Slider(
                value: hue,
                min: 0,
                max: 360,
                activeColor: preview.primary,
                onChanged: (v) {
                  setState(() => hue = v);
                  _syncHex();
                },
              ),
              Text('饱和度', style: TextStyle(fontSize: 12, color: AppColors.onVariant)),
              Slider(
                value: saturation,
                min: 0.20,
                max: 0.85,
                activeColor: preview.primary,
                onChanged: (v) {
                  setState(() => saturation = v);
                  _syncHex();
                },
              ),
              Text('明度', style: TextStyle(fontSize: 12, color: AppColors.onVariant)),
              Slider(
                value: lightness,
                min: 0.24,
                max: 0.52,
                activeColor: preview.primary,
                onChanged: (v) {
                  setState(() => lightness = v);
                  _syncHex();
                },
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final q in _quickColors)
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => _applyColor(q.color),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: q.color, shape: BoxShape.circle)),
                            const SizedBox(width: 4),
                            Text(q.name, style: TextStyle(fontSize: 11, color: AppColors.onSurface)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: hexController,
                maxLength: 7,
                decoration: InputDecoration(
                  labelText: '色值（如 #7A3B2E）',
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onSubmitted: _onHexSubmitted,
                onChanged: _onHexSubmitted,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(
          onPressed: () => Navigator.pop(context, currentColor),
          style: FilledButton.styleFrom(backgroundColor: preview.primary, foregroundColor: preview.onPrimary),
          child: const Text('应用'),
        ),
      ],
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? preset.primaryContainer : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? preset.primary : AppColors.outline.withValues(alpha: 0.6),
              width: selected ? 1.4 : 0.8,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: preset.primary, shape: BoxShape.circle),
                child: selected
                    ? Icon(Icons.check_rounded, size: 13, color: preset.onPrimary)
                    : null,
              ),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  preset.name,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? preset.onPrimaryContainer : AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
