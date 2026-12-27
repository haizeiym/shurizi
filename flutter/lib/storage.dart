import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'types.dart';

const _storeTodos = 'shurizi.todos';

Future<List<Todo>> loadTodos() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storeTodos);
    if (raw == null || raw.isEmpty) return [];
    final parsed = jsonDecode(raw);
    if (parsed is! List) return [];
    return parsed.map(Todo.fromJson).whereType<Todo>().toList();
  } catch (err, stack) {
    debugPrint('读取待办失败: $err\n$stack');
    return [];
  }
}

Future<void> saveTodos(List<Todo> todos) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storeTodos, jsonEncode(todos.map((item) => item.toJson()).toList()));
  } catch (err, stack) {
    debugPrint('保存待办失败: $err\n$stack');
  }
}
