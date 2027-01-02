import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'types.dart';

class CompletedTodosDialog extends StatefulWidget {
  const CompletedTodosDialog({
    super.key,
    required this.todos,
    required this.onRestore,
    required this.onDelete,
    required this.onClearAll,
  });

  final List<Todo> todos;
  final Future<void> Function(String id) onRestore;
  final Future<void> Function(String id) onDelete;
  final Future<void> Function() onClearAll;

  @override
  State<CompletedTodosDialog> createState() => _CompletedTodosDialogState();
}

class _CompletedTodosDialogState extends State<CompletedTodosDialog> {
  late List<Todo> completed;

  @override
  void initState() {
    super.initState();
    completed = _extractCompleted(widget.todos);
  }

  List<Todo> _extractCompleted(List<Todo> source) {
    final list = source.where((item) => item.done).toList()
      ..sort((a, b) {
        if (a.dueDate == null && b.dueDate == null) return b.id.compareTo(a.id);
        if (a.dueDate == null) return 1;
        if (b.dueDate == null) return -1;
        return b.dueDate!.compareTo(a.dueDate!);
      });
    return list;
  }

  Future<void> _restore(String id) async {
    await widget.onRestore(id);
    if (!mounted) return;
    setState(() => completed = completed.where((item) => item.id != id).toList());
  }

  Future<void> _delete(String id) async {
    await widget.onDelete(id);
    if (!mounted) return;
    setState(() => completed = completed.where((item) => item.id != id).toList());
  }

  Future<void> _clearAll() async {
    await widget.onClearAll();
    if (!mounted) return;
    setState(() => completed = []);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Row(
        children: [
          const Text('已完成事件', style: TextStyle(fontFamily: AppFonts.display, fontSize: 22, color: AppColors.onSurface)),
          const SizedBox(width: 8),
          Text('${completed.length}', style: const TextStyle(fontSize: 13, color: AppColors.onVariant)),
          const Spacer(),
          if (completed.isNotEmpty)
            TextButton(
              onPressed: _clearAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('清空', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
      content: SizedBox(
        width: 320,
        child: completed.isEmpty
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                child: const Text(
                  '暂无已完成的待办事件。',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.onVariant),
                ),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: completed.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = completed[index];
                    return Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                      decoration: BoxDecoration(
                        color: todoTints[index % todoTints.length].withValues(alpha: 0.72),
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
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.onVariant,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                                if (item.dueDate != null)
                                  Text(
                                    formatDueDate(item.dueDate!),
                                    style: const TextStyle(fontSize: 11, color: AppColors.onVariant),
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
                            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.onVariant),
                            tooltip: '删除',
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
      ],
    );
  }
}
