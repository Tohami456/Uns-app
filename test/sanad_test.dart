import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ons/screens/sanad.dart';
import 'package:ons/ui/theme.dart';

void main() {
  testWidgets('double tap zooms the sanad in and out', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const SanadScreen(),
      ),
    );
    Matrix4 m() => t
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!
        .value;
    expect(m().getMaxScaleOnAxis(), 1);
    final at = t.getCenter(find.byType(InteractiveViewer));
    Future<void> dbl() async {
      await t.tapAt(at);
      await t.pump(const Duration(milliseconds: 60));
      await t.tapAt(at);
      await t.pumpAndSettle();
    }

    await dbl();
    expect(m().getMaxScaleOnAxis(), greaterThan(1));
    await dbl();
    expect(m().getMaxScaleOnAxis(), 1);
  });
}
