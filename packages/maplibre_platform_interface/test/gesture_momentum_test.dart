import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

void main() {
  group('GestureMomentum.glide', () {
    test('does not glide below the minimum speed', () {
      expect(panMomentum.glide(199), (distance: 0.0, seconds: 0.0));
      expect(bearingMomentum.glide(59), (distance: 0.0, seconds: 0.0));
      expect(panMomentum.glide(double.nan), (distance: 0.0, seconds: 0.0));
    });

    test('halves the speed every 140 ms until the stop speed', () {
      const rate = ln2 / 0.14;
      final glide = panMomentum.glide(1000);
      expect(glide.distance, closeTo((1000 - 10) / rate, 1e-9));
      expect(glide.seconds, closeTo(log(100) / rate, 1e-9));
    });

    test('caps the speed and the distance', () {
      expect(
        panMomentum.glide(1000000).distance,
        closeTo(panMomentum.glide(10000).distance, 1e-9),
      );
      expect(zoomMomentum.glide(1000).distance, closeTo(2.5, 1e-9));
    });
  });

  test('frictionCurve runs from 0 to 1 and slows down', () {
    final curve = frictionCurve(1);
    expect(curve(0), closeTo(0, 1e-12));
    expect(curve(1), closeTo(1, 1e-12));
    expect(curve(0.25), greaterThan(0.5));
  });

  test('snapToNorth snaps only close to north', () {
    expect(snapToNorth(5), closeTo(0, 1e-12));
    expect(snapToNorth(355), closeTo(360, 1e-12));
    expect(snapToNorth(-6), closeTo(0, 1e-12));
    expect(snapToNorth(10), 10);
  });
}
