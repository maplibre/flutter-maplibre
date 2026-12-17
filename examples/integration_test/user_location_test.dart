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
      final map = await pumpMap(
        tester,
        options: offlineOptions(zoom: 6),
        children: [
          UserLocationLayer(
            locations: Stream.value(
              const UserLocation(position: Geographic(lon: 0, lat: 0)),
            ),
            tracking: UserLocationTracking.position,
            trackingDuration: const Duration(milliseconds: 100),
            onTrackingChanged: changes.add,
          ),
        ],
      );
      await map.waitForCamera((camera) => camera.center.lon.abs() < 1e-3);
      await tester.dragFrom(map.toGlobal(map.center), const Offset(-150, 0));
      await map.pumpUntil(
        () => changes.isNotEmpty,
        reason: () => 'the tracking never stopped',
      );
      expect(changes, [UserLocationTracking.none]);
    });
  });
}
