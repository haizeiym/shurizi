import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'types.dart';

const _storeTodos = 'shurizi.todos';
const _storeQuoteUrl = 'shurizi.quote_url';
const _storeCustomQuotes = 'shurizi.custom_quotes';
const _storeSettings = 'shurizi.settings';
const _storeSurpriseGuideShown = 'shurizi.surprise_guide_shown';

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

Future<String> loadQuoteUrl() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_storeQuoteUrl) ?? '';
  } catch (err, stack) {
    debugPrint('读取语录链接失败: $err\n$stack');
    return '';
  }
}

Future<void> saveQuoteUrl(String url) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storeQuoteUrl, url);
  } catch (err, stack) {
    debugPrint('保存语录链接失败: $err\n$stack');
  }
}

Future<List<Quote>> loadCustomQuotes() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storeCustomQuotes);
    if (raw == null || raw.isEmpty) return [];
    final parsed = jsonDecode(raw);
    if (parsed is! List) return [];
    return parsed.map(Quote.fromJson).whereType<Quote>().toList();
  } catch (err, stack) {
    debugPrint('读取外部语录失败: $err\n$stack');
    return [];
  }
}

Future<void> saveCustomQuotes(List<Quote> items) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storeCustomQuotes, jsonEncode(items.map((item) => item.toJson()).toList()));
  } catch (err, stack) {
    debugPrint('保存外部语录失败: $err\n$stack');
  }
}

Future<AppSettings> loadAppSettings() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storeSettings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    return AppSettings.fromJson(jsonDecode(raw));
  } catch (err, stack) {
    debugPrint('读取应用设置失败: $err\n$stack');
    return const AppSettings();
  }
}

Future<void> saveAppSettings(AppSettings settings) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storeSettings, jsonEncode(settings.toJson()));
  } catch (err, stack) {
    debugPrint('保存应用设置失败: $err\n$stack');
  }
}

Future<bool> loadSurpriseGuideShown() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_storeSurpriseGuideShown) ?? false;
  } catch (err, stack) {
    debugPrint('读取引导标记失败: $err\n$stack');
    return false;
  }
}

Future<void> markSurpriseGuideShown() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_storeSurpriseGuideShown, true);
  } catch (err, stack) {
    debugPrint('保存引导标记失败: $err\n$stack');
  }
}

String _firstNonEmpty(Map raw, List<String> keys, String fallback) {
  for (final key in keys) {
    final val = raw[key];
    if (val is String && val.trim().isNotEmpty) return val.trim();
  }
  return fallback;
}

List<Quote> parseExternalQuotes(String body, {required String sourceUrl}) {
  final trimmed = body.trim();
  if (trimmed.isEmpty) return [];
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final result = <Quote>[];

  try {
    final decoded = jsonDecode(trimmed);
    final list = decoded is List
        ? decoded
        : decoded is Map && decoded['quotes'] is List
            ? decoded['quotes'] as List
            : decoded is Map && decoded['data'] is List
                ? decoded['data'] as List
                : null;
    if (list != null) {
      for (var i = 0; i < list.length; i += 1) {
        final item = list[i];
        if (item is String && item.trim().isNotEmpty) {
          result.add(
            Quote(
              id: '${stamp}_$i',
              sourceUrl: sourceUrl,
              schoolName: '外链',
              cite: '外部语录',
              text: item.trim(),
            ),
          );
        } else if (item is Map) {
          final text = _firstNonEmpty(item, ['text', 'content', 'quote', 'body'], '');
          if (text.isEmpty) continue;
          result.add(
            Quote(
              id: '${stamp}_$i',
              sourceUrl: sourceUrl,
              schoolName: _firstNonEmpty(item, ['schoolName', 'school', 'category', 'tag'], '外链'),
              cite: _firstNonEmpty(item, ['cite', 'title', 'source', 'author'], '外部语录'),
              text: text,
            ),
          );
        }
      }
      return result;
    }
  } catch (_) {
    // 非 JSON，按纯文本/Markdown 逐行解析
  }

  var currentCite = '外部语录';
  final lines = trimmed.split(RegExp(r'\r?\n'));
  for (var i = 0; i < lines.length; i += 1) {
    final line = lines[i].trim();
    if (line.isEmpty || line == '---') continue;
    if (line.startsWith('#')) {
      final heading = line.replaceFirst(RegExp(r'^#+\s*'), '').trim();
      if (heading.isNotEmpty) currentCite = heading;
      continue;
    }
    final cleaned = line.replaceFirst(RegExp(r'^[-*•]\s+'), '').trim();
    if (cleaned.isEmpty) continue;
    result.add(
      Quote(
        id: '${stamp}_$i',
        sourceUrl: sourceUrl,
        schoolName: '外链',
        cite: currentCite,
        text: cleaned,
      ),
    );
  }
  return result;
}

Future<List<Quote>> fetchQuotesFromUrl(String rawUrl) async {
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https')) || uri.host.isEmpty) {
    throw const FormatException('请输入有效的 http/https 链接地址');
  }
  final response = await http.get(uri).timeout(const Duration(seconds: 15));
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw Exception('下载失败（HTTP ${response.statusCode}）');
  }
  final body = utf8.decode(response.bodyBytes, allowMalformed: true);
  final parsed = parseExternalQuotes(body, sourceUrl: uri.toString());
  if (parsed.isEmpty) {
    throw const FormatException('未从链接内容中解析到有效语录');
  }
  return parsed;
}
