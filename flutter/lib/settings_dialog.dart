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

  String _calendarSubtitle() {
    final status = calendarStatus;
    if (status == null || !status.supported) {
      return '在 Android / iOS 设备上自动将待办增删同步至 Google 日历';
    }
    if (!settings.syncGoogleCalendar) return '已关闭待办与 Google 日历同步';
    if (!status.granted) return '开启后将请求日历权限并优先绑定 Google 日历';
    if (status.calendarName.isEmpty) return '已授权，未检测到可写日历账户';
    return status.isGoogle
        ? '已连接 Google 日历：${status.calendarName}'
        : '已连接系统日历：${status.calendarName}';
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in appThemePresets)
                    _ThemeChip(
                      preset: preset,
                      selected: settings.themeId == preset.id,
                      onTap: () => _update(settings.copyWith(themeId: preset.id)),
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
                              Text('同步 Google 日历', style: TextStyle(fontSize: 13.5, color: AppColors.onSurface)),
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
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? preset.primary : AppColors.outline.withValues(alpha: 0.6),
              width: selected ? 1.4 : 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: preset.primary, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                preset.name,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? preset.onPrimaryContainer : AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
