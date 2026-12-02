import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uns/screens/reader.dart';
import 'package:uns/state/app_state.dart';
import 'package:uns/ui/theme.dart';

void main() {
  testWidgets('counts over 150 run to the target with one tap', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await tester.runAsync(app.init);
    final sec = app.book.sections.firstWhere(
      (s) =>
          s.slot == 'maghrib' &&
          s.counters.any((c) => c.target > fastThreshold),
    );
    final c = sec.counters.firstWhere((c) => c.target > fastThreshold);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: ReaderScreen(section: sec),
          ),
        ),
      ),
    );
    final hint = find.text('اضغط مرة ويكتمل العدّ تلقائيًا');
    await tester.scrollUntilVisible(hint, 300);
    await tester.tap(hint);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final mid = app.countOf(sec, c.key);
    expect(mid > 0 && mid < c.target, isTrue, reason: 'mid=$mid');
    await tester.pump(const Duration(seconds: 6));
    expect(app.countOf(sec, c.key), c.target);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('normal counter needs one tap per count', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await tester.runAsync(app.init);
    final sec = app.book.bySlot('dhuhr').first;
    final c = sec.counters.first;
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: ReaderScreen(section: sec),
        ),
      ),
    );
    await tester.tap(find.byType(CounterBlock).first);
    await tester.pump();
    expect(app.countOf(sec, c.key), 1);
  });
}
