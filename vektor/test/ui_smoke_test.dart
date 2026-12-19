import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vektor/engines/projectile_3d_canvas.dart';
import 'package:vektor/main.dart';
import 'package:vektor/widgets/header_bar.dart';

const _kTopicLabels = <String>[
  'Ball Throw',
  'Cliff Jump',
  'Tangent Slope',
  'Curve & Roots',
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
        await tester.binding.setSurfaceSize(const Size(360, 800));
        await tester.pumpWidget(const VektorApp());
        await tester.pump();
        await tester.pumpAndSettle();

        if (exceptions.isNotEmpty) {
          fail('Flutter/layout errors during pump:\n${exceptions.join("\n")}');
        }

        expect(find.byType(HeaderBar), findsOneWidget);
        expect(find.text('Vektor'), findsOneWidget);
        expect(find.text('Offline'), findsOneWidget);

        expect(find.text('Scan or type a problem'), findsOneWidget);
        expect(find.text('Scan Photo'), findsOneWidget);
        expect(find.text('Gallery'), findsOneWidget);

        for (final label in _kTopicLabels) {
          final tile = find.text(label).first;
          expect(tile, findsOneWidget);
          await tester.ensureVisible(tile);
          await tester.pumpAndSettle();
          final rect = tester.getRect(tile);
          expect(rect.width, greaterThan(0), reason: '$label has zero width');
          expect(rect.height, greaterThan(0), reason: '$label has zero height');
          expect(rect.top, greaterThanOrEqualTo(0), reason: '$label above screen');
          expect(rect.bottom, lessThanOrEqualTo(800), reason: '$label below screen');
        }

        final textField = find.byType(TextField).first;
        expect(textField, findsOneWidget);
        final tfRect = tester.getRect(textField);
        expect(tfRect.width, greaterThan(0));
        expect(tfRect.height, greaterThan(0));
        expect(tfRect.top, greaterThan(600), reason: 'TextField not near bottom');
        expect(tfRect.bottom, lessThanOrEqualTo(800), reason: 'TextField below screen');

        expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
        expect(find.byIcon(Icons.camera_alt_outlined), findsOneWidget);
      } finally {
        FlutterError.onError = originalOnError;
      }

      expect(exceptions, isEmpty, reason: exceptions.join('\n'));
    },
  );

  testWidgets(
    'tapping Ball Throw preset renders Projectile3DCanvas with zero exceptions',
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

        expect(find.text('Scan or type a problem'), findsOneWidget);

        await tester.tap(find.text('Ball Throw').first);
        await tester.pumpAndSettle();

        final canvas = find.byType(Projectile3DCanvas).first;
        expect(canvas, findsOneWidget);
        final canvasRect = tester.getRect(canvas);
        expect(canvasRect.height, greaterThan(150),
            reason: 'Projectile3DCanvas height ${canvasRect.height} <= 150');
        expect(canvasRect.width, greaterThan(0));
        expect(canvasRect.top, greaterThanOrEqualTo(0));
        expect(canvasRect.bottom, lessThanOrEqualTo(800));

        expect(find.text('ANGLE'), findsOneWidget);
        expect(find.text('RANGE'), findsOneWidget);

        // Switch to Step-by-Step tab and verify zero layout errors.
        await tester.tap(find.text('Step-by-Step'));
        await tester.pumpAndSettle();
        expect(find.text('Step 1'), findsOneWidget);

        // Tap Home icon to return to empty state.
        await tester.tap(find.byIcon(Icons.home_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Scan or type a problem'), findsOneWidget);
      } finally {
        FlutterError.onError = originalOnError;
      }

      expect(exceptions, isEmpty, reason: exceptions.join('\n'));
    },
  );

  testWidgets(
    '412x915 layout, tap targets >= 44px, and keyboard-open active state have zero overflows',
    (tester) async {
      final exceptions = <String>[];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        exceptions.add(details.toString());
      };

      try {
        await tester.binding.setSurfaceSize(const Size(412, 915));
        await tester.pumpWidget(const VektorApp());
        await tester.pumpAndSettle();

        final historyBtn = tester.getSize(find.byTooltip('History'));
        expect(historyBtn.width, greaterThanOrEqualTo(44));
        expect(historyBtn.height, greaterThanOrEqualTo(44));

        final cameraBtn = tester.getSize(find.byTooltip('Camera'));
        expect(cameraBtn.width, greaterThanOrEqualTo(44));
        expect(cameraBtn.height, greaterThanOrEqualTo(44));

        await tester.tap(find.text('Ball Throw').first);
        await tester.pumpAndSettle();

        tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3.0);
        await tester.pumpAndSettle();

        expect(find.byType(Projectile3DCanvas), findsOneWidget);
        expect(find.text('Adjust Values'), findsOneWidget);
        expect(find.text('Step-by-Step'), findsOneWidget);
      } finally {
        tester.view.resetViewInsets();
        FlutterError.onError = originalOnError;
      }

      expect(exceptions, isEmpty, reason: exceptions.join('\n'));
    },
  );
}
