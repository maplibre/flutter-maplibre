import 'dart:ui' show lerpDouble;

import 'package:maplibre/maplibre.dart';

/// The location a [UserLocationLayer] shows at [t] of the way from [from] to
/// [to]: the position on the shorter way around the earth, the accuracy and
/// the heading the shorter way round. A value that only one of them has is
/// the one of [to].
UserLocation lerpUserLocation(UserLocation from, UserLocation to, double t) {
  final a = from.position;
  final b = to.position;
  final lon = a.lon + _angleBetween(a.lon, b.lon) * t;
  return UserLocation(
    position: Geographic(
      lon: (lon + 180) % 360 - 180,
      lat: lerpDouble(a.lat, b.lat, t)!,
    ),
    accuracy: switch ((from.accuracy, to.accuracy)) {
      (final a?, final b?) => lerpDouble(a, b, t),
      (_, final b) => b,
    },
    heading: lerpHeading(from.heading, to.heading, t),
    timestamp: to.timestamp,
  );
}

/// The heading at [t] of the way from [from] to [to], the shorter way
/// round, or [to] if one of them is unknown.
double? lerpHeading(double? from, double? to, double t) => switch ((from, to)) {
  (final a?, final b?) => (a + _angleBetween(a, b) * t) % 360,
  (_, final b) => b,
};

/// The turn in degrees from [from] to [to] the shorter way round, from -180
/// to 180.
double _angleBetween(double from, double to) {
  final turn = (to - from) % 360;
  return turn > 180 ? turn - 360 : turn;
}
