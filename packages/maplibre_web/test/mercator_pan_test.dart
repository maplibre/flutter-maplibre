import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';
import 'package:maplibre_web/src/mercator_pan.dart';

void main() {
  group('mercatorPanCenter', () {
    void expectGeographic(Geographic actual, Geographic expected) {
      expect(actual.lon, closeTo(expected.lon, 1e-9));
      expect(actual.lat, closeTo(expected.lat, 1e-9));
    }

    test('keeps the center without a move', () {
      expectGeographic(
        mercatorPanCenter(
          center: const Geographic(lon: 8, lat: 47),
          from: const Geographic(lon: 9, lat: 48),
          to: const Geographic(lon: 9, lat: 48),
        ),
        const Geographic(lon: 8, lat: 47),
      );
    });

    test('moves the center onto the location dragged to the center', () {
      expectGeographic(
        mercatorPanCenter(
          center: const Geographic(lon: 0, lat: 0),
          from: const Geographic(lon: 10, lat: 60),
          to: const Geographic(lon: 0, lat: 0),
        ),
        const Geographic(lon: 10, lat: 60),
      );
    });

    test('moves by the distance in Mercator, not in degrees', () {
      // A location dragged from latitude 60 to 50 moves the center from 0
      // by the Mercator distance between them, which is more than 10°.
      final center = mercatorPanCenter(
        center: const Geographic(lon: 0, lat: 0),
        from: const Geographic(lon: 0, lat: 60),
        to: const Geographic(lon: 0, lat: 50),
      );
      expect(center.lon, closeTo(0, 1e-9));
      expect(center.lat, greaterThan(10));
      // Dragging back returns to the start.
      expectGeographic(
        mercatorPanCenter(
          center: center,
          from: const Geographic(lon: 0, lat: 50),
          to: const Geographic(lon: 0, lat: 60),
        ),
        const Geographic(lon: 0, lat: 0),
      );
    });

    test('takes the short way across the antimeridian', () {
      expectGeographic(
        mercatorPanCenter(
          center: const Geographic(lon: 170, lat: 0),
          from: const Geographic(lon: 179, lat: 0),
          to: const Geographic(lon: -179, lat: 0),
        ),
        const Geographic(lon: 168, lat: 0),
      );
    });

    test('wraps the center into the main world', () {
      expectGeographic(
        mercatorPanCenter(
          center: const Geographic(lon: 179, lat: 0),
          from: const Geographic(lon: 10, lat: 0),
          to: const Geographic(lon: 8, lat: 0),
        ),
        const Geographic(lon: -179, lat: 0),
      );
    });
  });
}
