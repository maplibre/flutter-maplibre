import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../shared/mocks.dart';
import '../shared/ui_app.dart';

void main() {
  setUpAll(() => registerFallbackValue(<Geographic>[]));

  group('MapPopup', () {
    const key = Key('popup');

    /// Pumps [popup] over a map that draws a degree as a pixel around
    /// (200, 300), or mirrored as the far side of a globe.
    Future<void> pump(
      WidgetTester tester,
      MapPopup popup, {
      bool mirrored = false,
    }) async {
      const camera = CameraPosition(
        center: Geographic(lon: 0, lat: 0),
        zoom: 0,
        bearing: 0,
        pitch: 0,
      );
      final controller = MockMapController();
      when(controller.getCamera).thenReturn(camera);
      when(() => controller.toScreenLocations(any())).thenAnswer(
        (invocation) => [
          for (final point
              in invocation.positionalArguments.single as List<Geographic>)
            Offset(200 + point.lon * (mirrored ? -1 : 1), 300 - point.lat),
        ],
      );
      await tester.pumpWidget(
        App(camera: camera, controller: controller, children: [popup]),
      );
    }

    MapPopup popup({
      Alignment anchor = Alignment.bottomCenter,
      Offset offset = Offset.zero,
    }) => MapPopup(
      point: const Geographic(lon: 10, lat: 20),
      anchor: anchor,
      offset: offset,
      child: const SizedBox(key: key, width: 60, height: 30),
    );

    testWidgets('puts its anchor on its point', (tester) async {
      await pump(tester, popup());
      expect(
        tester.getRect(find.byKey(key)),
        const Rect.fromLTWH(180, 250, 60, 30),
      );
    });

    testWidgets('moves by its offset from another anchor', (tester) async {
      await pump(
        tester,
        popup(anchor: Alignment.topLeft, offset: const Offset(5, 6)),
      );
      expect(tester.getRect(find.byKey(key)).topLeft, const Offset(215, 286));
    });

    testWidgets('takes the pointers on its whole box', (tester) async {
      await pump(
        tester,
        const MapPopup(
          point: Geographic(lon: 10, lat: 20),
          child: Padding(
            key: key,
            padding: EdgeInsets.all(20),
            child: Text('Hi'),
          ),
        ),
      );
      final box = tester.getRect(find.byKey(key));
      // The padding draws nothing, but a tap there must not reach the map.
      final result = tester.hitTestOnBinding(box.topLeft + const Offset(2, 2));
      final popupBox = tester.renderObject(
        find
            .ancestor(of: find.byKey(key), matching: find.byType(Listener))
            .first,
      );
      expect(
        result.path.any((entry) => identical(entry.target, popupBox)),
        isTrue,
      );
    });

    testWidgets('hides on the far side of a globe', (tester) async {
      await pump(tester, popup(), mirrored: true);
      expect(find.byKey(key), findsNothing);
    });

    testWidgets('shows nothing outside of a map', (tester) async {
      await tester.pumpWidget(
        Directionality(textDirection: TextDirection.ltr, child: popup()),
      );
      expect(find.byKey(key), findsNothing);
    });
  });
}
