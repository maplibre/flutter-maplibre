import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';

void main() {
  group('MapLibreLogo', () {
    testWidgets('keeps its aspect ratio', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(children: [MapLibreLogo(height: 46)]),
        ),
      );
      final paint = find.descendant(
        of: find.byType(MapLibreLogo),
        matching: find.byType(CustomPaint),
      );
      expect(tester.getSize(paint), const Size(176, 46));
      expect(find.bySemanticsLabel('MapLibre'), findsOneWidget);
    });

    testWidgets('places itself', (tester) async {
      tester.view.physicalSize = const Size(400, 300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(children: [MapLibreLogo()]),
        ),
      );
      final paint = find.descendant(
        of: find.byType(MapLibreLogo),
        matching: find.byType(CustomPaint),
      );
      expect(tester.getRect(paint), const Rect.fromLTWH(10, 267, 88, 23));
    });
  });
}
