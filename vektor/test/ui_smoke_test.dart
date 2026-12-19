import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:vektor/engines/projectile_3d_canvas.dart';
import 'package:vektor/screens/workbench_screen.dart';
import 'package:vektor/state/vektor_controller.dart';

void main() {
  testWidgets(
    'empty state renders with zero layout errors at 360x800, then first demo chip '
    'opens the projectile canvas',
    (tester) async {
      final controller = VektorController();
      final exceptions = <String>[];

      // Capture Flutter/layout errors, restoring the handler before any
      // expect() calls so flutter_test's own error handling keeps working.
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        exceptions.add(details.toString());
      };

      try {
        // Pump at a narrow phone size (360 x 800 dp).
        await tester.binding.setSurfaceSize(const Size(360, 800));
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: controller,
            child: const MaterialApp(
              home: WorkbenchScreen(),
            ),
          ),
        );
        await tester.pump();

        // --- Empty state: hero + 4 one-tap demo preset chips visible ---
        expect(find.text('Workbench'), findsOneWidget);
        expect(find.text('Grade 11 Textbook'), findsOneWidget);
        expect(find.text('Cliff Launch'), findsOneWidget);
        expect(find.text('Derivative'), findsOneWidget);
        expect(find.text('Polynomial'), findsOneWidget);
      } finally {
        FlutterError.onError = originalOnError;
      }

      // No layout / overflow exceptions on the empty state.
      expect(exceptions, isEmpty, reason: exceptions.join('\n'));

      // --- Tap the first demo chip (Grade 11 Projectile) ---
      await tester.tap(find.text('Grade 11 Textbook').first);
      await tester.pumpAndSettle();

      // --- Active state: Projectile3DCanvas renders with zero layout errors ---
      expect(find.byType(Projectile3DCanvas), findsOneWidget);
      // Metrics strip renders monospace labels like 'Angle: ', 'Max Height: ', 'Range: '.
      expect(
        find.byWidgetPredicate((widget) {
          return widget is Text &&
              (widget.data ?? '').startsWith('Angle');
        }),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((widget) {
          return widget is Text &&
              (widget.data ?? '').startsWith('Range');
        }),
        findsOneWidget,
      );
    },
  );
}
