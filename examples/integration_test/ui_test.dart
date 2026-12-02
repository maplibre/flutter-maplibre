import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre/src/ui/map_scalebar.dart';
import 'package:material_ui/material_ui.dart';

import 'shared/test_map.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  runTests();
}

void runTests() {
  group('widgets over the map', () {
    testWidgets('WidgetLayer keeps a marker on its location', (tester) async {
      const point = Geographic(lon: 2, lat: 1);
      const key = Key('marker');
      final map = await pumpMap(
        tester,
        children: [
          WidgetLayer(
            markers: [
              Marker(
                point: point,
                size: const Size.square(20),
                child: Container(key: key, color: Colors.red),
              ),
            ],
          ),
        ],
      );
      Future<void> expectOnPoint() async {
        await tester.pump(const Duration(milliseconds: 100));
        final expected = map.toGlobal(map.controller.toScreenLocation(point));
        final actual = tester.getCenter(find.byKey(key));
        expect(actual.dx, closeTo(expected.dx, 1));
        expect(actual.dy, closeTo(expected.dy, 1));
      }

      await expectOnPoint();
      await map.controller.moveCamera(
        const CameraUpdate.position(
          center: Geographic(lon: 3, lat: 2),
          zoom: 6,
        ),
      );
      await map.waitForCamera((camera) => camera.zoom > 5.9);
      await map.pumpUntil(
        () => (map.controller.camera?.zoom ?? 0) > 5.9,
        reason: () => 'the frame of the new camera never showed',
      );
      await expectOnPoint();
    });

    testWidgets('WidgetLayer follows the roll and the curve of a globe', (
      tester,
    ) async {
      const near = Key('near');
      const far = Key('far');
      final map = await pumpMap(
        tester,
        options: offlineOptions(zoom: 2, pitch: 30, roll: 20),
        children: [
          WidgetLayer(
            markers: [
              for (final (key, lon) in [(near, 20.0), (far, 170.0)])
                Marker(
                  point: Geographic(lon: lon, lat: 10),
                  size: const Size.square(20),
                  flat: true,
                  rotate: true,
                  child: Container(key: key, color: Colors.red),
                ),
            ],
          ),
        ],
      );
      Offstage offstage(Key key) => tester.widget<Offstage>(
        find
            .ancestor(
              of: find.byKey(key, skipOffstage: false),
              matching: find.byType(Offstage, skipOffstage: false),
            )
            .first,
      );
      expect(offstage(far).offstage, isFalse);

      map.style.setProjection(const .literal(.globe));
      await map.pumpUntil(
        () => offstage(far).offstage,
        reason: () => 'the marker on the far side never hid',
      );
      expect(offstage(near).offstage, isFalse);
      // The marker's right points east on the screen.
      final matrix = tester
          .widget<Transform>(
            find.ancestor(
              of: find.byKey(near),
              matching: find.byType(Transform),
            ),
          )
          .transform;
      final [center, east] = map.controller.toScreenLocations(const [
        Geographic(lon: 20, lat: 10),
        Geographic(lon: 20.1, lat: 10),
      ]);
      final right = Offset(matrix.entry(0, 0), matrix.entry(1, 0));
      expect(right.direction, closeTo((east - center).direction, 0.02));
    });

    testWidgets('MapScalebar matches the scale of the map', (tester) async {
      final map = await pumpMap(tester, children: const [MapScalebar()]);
      final scalebar = find.descendant(
        of: find.byType(MapScalebar),
        matching: find.byType(CustomPaint),
      );
      expect(scalebar, findsOneWidget);

      final widths = <double>{};
      for (final zoom in [4.0, 8.0, 12.0, 16.0]) {
        await map.controller.moveCamera(CameraUpdate.position(zoom: zoom));
        await map.pumpUntil(
          () => (map.controller.camera?.zoom ?? 0) == zoom,
          reason: () => 'zoom $zoom never showed',
        );
        await tester.pump();
        final painter =
            (scalebar.evaluate().single.widget as CustomPaint).painter!
                as ScaleBarPainter;
        final size = tester.getSize(scalebar);
        expect(size.width, closeTo(painter.width, 0.01));
        final center = tester.getCenter(scalebar) - map.toGlobal(Offset.zero);
        final lat = map.controller.toLngLat(center).lat;
        final metersPerPixel = map.controller.getMetersPerPixelAtLatitude(lat);
        // The bar takes its latitude at a corner of its area, the test at its
        // center, which differ by a little on a tall screen.
        expect(size.width, closeTo(painter.meters / metersPerPixel, 2));
        widths.add(size.width);
      }
      expect(widths, hasLength(4));
    });
  });
}
