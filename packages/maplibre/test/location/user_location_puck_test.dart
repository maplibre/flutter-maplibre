import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre/src/location/user_location_puck.dart';

void main() {
  test('glides the position, accuracy and heading', () {
    final halfway = lerpUserLocation(
      const UserLocation(
        position: Geographic(lon: 0, lat: 10),
        accuracy: 10,
        heading: 80,
      ),
      const UserLocation(
        position: Geographic(lon: 2, lat: 20),
        accuracy: 30,
        heading: 100,
      ),
      0.5,
    );
    expect(halfway.position.lon, closeTo(1, 1e-9));
    expect(halfway.position.lat, closeTo(15, 1e-9));
    expect(halfway.accuracy, closeTo(20, 1e-9));
    expect(halfway.heading, closeTo(90, 1e-9));
  });

  test('takes the shorter way across the antimeridian and north', () {
    final halfway = lerpUserLocation(
      const UserLocation(position: Geographic(lon: 179, lat: 0), heading: 350),
      const UserLocation(position: Geographic(lon: -179, lat: 0), heading: 20),
      0.5,
    );
    expect(halfway.position.lon.abs(), closeTo(180, 1e-9));
    expect(halfway.heading, closeTo(5, 1e-9));
  });

  test('a value that only the new location has is taken as is', () {
    final location = lerpUserLocation(
      const UserLocation(position: Geographic(lon: 0, lat: 0)),
      const UserLocation(
        position: Geographic(lon: 1, lat: 1),
        accuracy: 5,
        heading: 30,
      ),
      0.1,
    );
    expect(location.accuracy, 5);
    expect(location.heading, 30);
    final unknown = lerpUserLocation(
      const UserLocation(position: Geographic(lon: 0, lat: 0), heading: 30),
      const UserLocation(position: Geographic(lon: 1, lat: 1)),
      0.1,
    );
    expect(unknown.heading, isNull);
  });
}
