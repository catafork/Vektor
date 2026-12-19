import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vektor/engines/projectile_3d_canvas.dart';
import 'package:vektor/main.dart';
import 'package:vektor/widgets/header_bar.dart';

const _kPresetLabels = <String>[
  'Grade 11 Textbook',
  'Cliff Launch',
  'Derivative',
  'Polynomial',
];

void main() {
  testWidgets(
    'empty state renders with zero layout errors at 360x800',
    (tester) async {
      final exceptions = <String>[];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        exceptions.add(details.toString());
      };

      try {
        // Pump the real app at a narrow phone size (360 x 800 dp).
        await tester.binding.setSurfaceSize(const Size(360, 800));
        await tester.pumpWidget(const VektorApp());
        await tester.pump();
        await tester.pumpAndSettle();

        // Surface any Flutter/layout errors caught during pump BEFORE querying rects.
        if (exceptions.isNotEmpty) {
          fail('Flutter/layout errors during pump:\n${exceptions.join("\n")}');
        }

        // Header bar present and compact at the top.
        expect(find.byType(HeaderBar), findsOneWidget);

        // Empty state: hero + 4 one-tap demo preset chips.
        expect(find.text('Workbench'), findsOneWidget);
        for (final label in _kPresetLabels) {
          expect(find.text(label), findsOneWidget);
        }

        // All 4 chips exist with non-zero size inside y: 0..800.
        for (final label in _kPresetLabels) {
          final chip = find.text(label).first;
          final rect = tester.getRect(chip);
          expect(rect.width, greaterThan(0), reason: '$label chip has zero width');
          expect(rect.height, greaterThan(0), reason: '$label chip has zero height');
          expect(rect.top, greaterThanOrEqualTo(0), reason: '$label chip above screen');
          expect(rect.bottom, lessThanOrEqualTo(800), reason: '$label chip below screen');
        }

        // PromptComposer (TextField + camera/gallery/send) near the bottom.
        final textField = find.byType(TextField).first;
        expect(textField, findsOneWidget);
        final tfRect = tester.getRect(textField);
        expect(tfRect.width, greaterThan(0));
        expect(tfRect.height, greaterThan(0));
        expect(tfRect.top, greaterThan(600), reason: 'TextField not near bottom');
        expect(tfRect.bottom, lessThanOrEqualTo(800), reason: 'TextField below screen');

        expect(find.text('SEND'), findsOneWidget);
        expect(find.byIcon(Icons.camera_alt), findsOneWidget);
        expect(find.byIcon(Icons.photo_library), findsOneWidget);
      } finally {
        FlutterError.onError = originalOnError;
      }

      // No layout / overflow exceptions on the empty state.
      expect(exceptions, isEmpty, reason: exceptions.join('\n'));
    },
  );

  testWidgets(
    'tapping Grade 11 Textbook preset renders Projectile3DCanvas with zero exceptions',
    (tester) async {
      final exceptions = <String>[];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        exceptions.add(details.toString());
      };

      try {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        await tester.pumpWidget(const VektorApp());
        await tester.pump();

        // Empty state present before tapping.
        expect(find.text('Workbench'), findsOneWidget);

        // Tap the first demo chip (Grade 11 Projectile).
        await tester.tap(find.text('Grade 11 Textbook').first);
        await tester.pumpAndSettle();

        // Active state: Projectile3DCanvas renders with non-trivial height.
        final canvas = find.byType(Projectile3DCanvas).first;
        expect(canvas, findsOneWidget);
        final canvasRect = tester.getRect(canvas);
        expect(canvasRect.height, greaterThan(150),
            reason: 'Projectile3DCanvas height ${canvasRect.height} <= 150');
        expect(canvasRect.width, greaterThan(0));
        expect(canvasRect.top, greaterThanOrEqualTo(0));
        expect(canvasRect.bottom, lessThanOrEqualTo(800));

        // Metrics strip labels render.
        expect(
          find.byWidgetPredicate((widget) {
            return widget is Text && (widget.data ?? '').startsWith('Angle');
          }),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((widget) {
            return widget is Text && (widget.data ?? '').startsWith('Range');
          }),
          findsOneWidget,
        );
      } finally {
        FlutterError.onError = originalOnError;
      }

      expect(exceptions, isEmpty, reason: exceptions.join('\n'));
    },
  );
}
