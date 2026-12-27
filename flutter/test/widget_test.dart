import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shurizi/main.dart';
import 'package:shurizi/quotes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('首页展示数日子与惊喜', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ShuriziApp());
    await tester.pumpAndSettle();
    expect(find.text('数日子'), findsOneWidget);
    expect(find.text('惊喜'), findsOneWidget);
    expect(find.text(quoteOfDay().text), findsOneWidget);
  });

  testWidgets('待办全部完成后切换到语录', (tester) async {
    SharedPreferences.setMockInitialValues({
      'shurizi.todos': '[{"id":"1","text":"买年货","done":false}]',
    });
    await tester.pumpWidget(const ShuriziApp());
    await tester.pumpAndSettle();
    expect(find.text('待办'), findsOneWidget);
    expect(find.text('买年货'), findsOneWidget);

    await tester.tap(find.text('买年货'));
    await tester.pumpAndSettle();

    expect(find.text('待办'), findsNothing);
    expect(find.text(quoteOfDay().text), findsOneWidget);
  });

  testWidgets('添加待办时可选择不早于今天的日期', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ShuriziApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('+'));
    await tester.pumpAndSettle();
    expect(find.text('日期'), findsOneWidget);
    final now = DateTime.now();
    expect(find.text('${now.year}年${now.month}月${now.day}日'), findsWidgets);
  });
}
