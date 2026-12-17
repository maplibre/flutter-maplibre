import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:maplibre/maplibre.dart';

import 'shared/test_map.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  runTests();
}

void runTests() {
  group('UserLocationLayer', () {
    testWidgets('draws the location at its position', (tester) async {
      const position = Geographic(lon: 0.01, lat: 0.005);
      final map = await pumpMap(
        tester,
        options: offlineOptions(zoom: 12),
        children: [
          UserLocationLayer(
            locations: Stream.value(
              const UserLocation(position: position, accuracy: 50),
            ),
          ),
        ],
      );
      await map.waitForFeatures(
        map.controller.toScreenLocation(position),
        (features) => features.isNotEmpty,
      );
      // Nothing is drawn away from it.
      final empty = await map.controller.queryRenderedFeatures(
        QueryGeometry.point(map.center - const Offset(150, 150)),
      );
      expect(empty, isEmpty);
    });

    testWidgets('tracks the position and the heading', (tester) async {
      final locations = StreamController<UserLocation>();
      addTearDown(locations.close);
      final map = await pumpMap(
        tester,
        options: offlineOptions(zoom: 3),
        children: [
          UserLocationLayer(
            locations: locations.stream,
            tracking: UserLocationTracking.positionAndHeading,
            trackingZoom: 6,
            trackingDuration: const Duration(milliseconds: 100),
          ),
        ],
      );
      locations.add(
        const UserLocation(position: Geographic(lon: 5, lat: 4), heading: 90),
      );
      await map.waitForCamera(
        (camera) =>
            (camera.center.lon - 5).abs() < 1e-3 &&
            (camera.center.lat - 4).abs() < 1e-3 &&
            (camera.zoom - 6).abs() < 1e-3 &&
            (camera.bearing - 90).abs() < 1e-3,
      );
    });

    testWidgets('a drag of the map stops the tracking', (tester) async {
      final changes = <UserLocationTracking>[];
      final locations = StreamController<UserLocation>();
      addTearDown(locations.close);
      // Away from the location, so that the camera moves when tracking
      // starts.
      final map = await pumpMap(
        tester,
        options: offlineOptions(
          center: const Geographic(lon: 10, lat: 0),
          zoom: 6,
        ),
        children: [
          UserLocationLayer(
            locations: locations.stream,
            tracking: UserLocationTracking.position,
            trackingDuration: const Duration(milliseconds: 100),
            onTrackingChanged: changes.add,
          ),
        ],
      );
      locations.add(const UserLocation(position: Geographic(lon: 0, lat: 0)));
      await map.waitForCamera((camera) => camera.center.lon.abs() < 1e-3);
      await tester.dragFrom(map.toGlobal(map.center), const Offset(-150, 0));
      await map.pumpUntil(
        () => changes.isNotEmpty,
        reason: () => 'the tracking never stopped',
      );
      expect(changes, [UserLocationTracking.none]);

      // The camera no longer follows a new location, once the drag's glide
      // ended.
      // The glide has ended once the camera stayed put for half a second.
      var dragged = map.controller.camera!.center;
      var still = DateTime.now();
      await map.pumpUntil(() {
        final center = map.controller.camera!.center;
        if (center != dragged) {
          dragged = center;
          still = DateTime.now();
        }
        return DateTime.now().difference(still) >
            const Duration(milliseconds: 500);
      }, reason: () => 'the glide never ended');
      expect(dragged.lon, greaterThan(0.5));
      locations.add(const UserLocation(position: Geographic(lon: -5, lat: 2)));
      // Frames for longer than the tracking animation would take.
      final end = DateTime.now().add(const Duration(seconds: 1));
      await map.pumpUntil(
        () => DateTime.now().isAfter(end),
        reason: () => 'unreachable',
      );
      final center = map.controller.camera!.center;
      expect(center.lon, closeTo(dragged.lon, 1e-6));
      expect(center.lat, closeTo(dragged.lat, 1e-6));
    });
  });
}
