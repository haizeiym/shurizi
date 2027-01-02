import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'types.dart';

class CompletedTodosDialog extends StatefulWidget {
  const CompletedTodosDialog({
    super.key,
    required this.todos,
    required this.onRestore,
    required this.onDelete,
  });

  final List<Todo> todos;
  final Future<void> Function(String id) onRestore;
  final Future<void> Function(String id) onDelete;

  @override
  State<CompletedTodosDialog> createState() => _CompletedTodosDialogState();
}

class _CompletedTodosDialogState extends State<CompletedTodosDialog> {
  static const _allKey = '__all__';
  late List<Todo> completed;
  String? selectedKey;

  @override
  void initState() {
    super.initState();
    completed = sortTodosByTime(widget.todos.where((item) => item.done), descending: true);
    selectedKey = nearestDateKey(groupTodosByDate(completed));
  }

  void _syncSelectedAfterChange(List<Todo> nextList) {
    final groups = groupTodosByDate(nextList);
    if (selectedKey == _allKey) return;
    final stillExists = groups.any((g) => g.key == selectedKey);
    if (!stillExists) {
      selectedKey = nearestDateKey(groups);
    }
  }

  Future<void> _restore(String id) async {
    await widget.onRestore(id);
    if (!mounted) return;
    final next = completed.where((item) => item.id != id).toList();
    setState(() {
      completed = next;
      _syncSelectedAfterChange(next);
    });
  }

  Future<void> _delete(String id) async {
    await widget.onDelete(id);
    if (!mounted) return;
    final next = completed.where((item) => item.id != id).toList();
    setState(() {
      completed = next;
      _syncSelectedAfterChange(next);
    });
  }

  Widget _buildItemTile(Todo item, int colorIndex, {bool timeOnly = false}) {
    final timeLabel = item.dueDate == null
        ? null
        : timeOnly
            ? formatTimeHms(item.dueDate!)
            : formatDueDate(item.dueDate!);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: todoTints[colorIndex % todoTints.length].withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.text,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.onVariant,
                    decoration: TextDecoration.lineThrough,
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
          IconButton(
            onPressed: () => _restore(item.id),
            icon: Icon(Icons.undo_rounded, size: 18, color: AppColors.primary),
            tooltip: '恢复为未完成',
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: () => _delete(item.id),
            icon: Icon(Icons.delete_outline, size: 18, color: AppColors.onVariant),
            tooltip: '删除',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _buildDateChip({required String label, required bool active, required VoidCallback onTap}) {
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

  @override
  Widget build(BuildContext context) {
    final groups = groupTodosByDate(completed);
    final activeKey = selectedKey == _allKey
        ? _allKey
        : groups.any((g) => g.key == selectedKey)
            ? selectedKey
            : nearestDateKey(groups);
    final isAll = activeKey == _allKey || activeKey == null;
    final visibleItems = isAll
        ? completed
        : groups.firstWhere((g) => g.key == activeKey, orElse: () => groups.first).items;

    return AlertDialog(
      backgroundColor: AppColors.surfaceLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Row(
        children: [
          Text('已完成事件', style: TextStyle(fontFamily: AppFonts.display, fontSize: 22, color: AppColors.onSurface)),
          const SizedBox(width: 8),
          Text('${completed.length}', style: TextStyle(fontSize: 13, color: AppColors.onVariant)),
        ],
      ),
      content: SizedBox(
        width: 330,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (completed.isNotEmpty) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildDateChip(
                      label: '全部',
                      active: isAll,
                      onTap: () => setState(() => selectedKey = _allKey),
                    ),
                    for (final g in groups) ...[
                      const SizedBox(width: 6),
                      _buildDateChip(
                        label: g.label,
                        active: !isAll && activeKey == g.key,
                        onTap: () => setState(() => selectedKey = g.key),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (completed.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                child: Text(
                  '暂无已完成的待办事件。',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.onVariant),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 310),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: visibleItems.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) => _buildItemTile(
                    visibleItems[index],
                    index,
                    timeOnly: !isAll && visibleItems[index].dueDate != null,
                  ),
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
