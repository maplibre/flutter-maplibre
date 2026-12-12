import 'dart:async';
import 'dart:math';

import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

@immutable
class AnimatedMarkersPage extends StatefulWidget {
  const AnimatedMarkersPage({super.key});

  static const location = '/animated-markers';

  @override
  State<AnimatedMarkersPage> createState() => _AnimatedMarkersPageState();
}

/// How often the live feed sends new positions.
const _interval = Duration(seconds: 2);

/// Moves widget markers smoothly to new positions, like a map that tracks
/// the live locations of several vehicles.
///
/// A timer stands in for the live feed. On each update, an
/// [AnimationController] moves the markers from where they show to their
/// new positions, over the time until the next update. Only the
/// [WidgetLayer] rebuilds on each frame of the animation, in an
/// [AnimatedBuilder], not the map.
class _AnimatedMarkersPageState extends State<AnimatedMarkersPage>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(vsync: this, duration: _interval);
  late final Timer _feed;
  final _random = Random(1);

  /// The positions that the markers move from and to.
  List<Geographic> _from = _start;
  List<Geographic> _to = _start;

  /// The direction that each vehicle travels in, in degrees clockwise from
  /// north.
  final List<double> _headings = [
    for (var i = 0; i < _start.length; i++) i * 72.0,
  ];

  @override
  void initState() {
    super.initState();
    _feed = Timer.periodic(_interval, (_) => _onPositions(_nextPositions()));
  }

  @override
  void dispose() {
    _feed.cancel();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Animated Markers')),
      body: MapLibreMap(
        options: const MapOptions(
          initCamera: CameraUpdate.position(
            zoom: 3,
            center: Geographic(lon: 180, lat: 0),
          ),
        ),
        children: [
          AnimatedBuilder(
            animation: _animation,
            builder: (context, _) => WidgetLayer(
              markers: [
                for (final (i, to) in _to.indexed)
                  Marker(
                    point: _lerp(_from[i], to, _animation.value),
                    size: const Size.square(36),
                    // The top of the marker points north, so that the
                    // arrow turned by the heading points where the vehicle
                    // travels.
                    rotate: true,
                    child: Transform.rotate(
                      angle: _bearing(_from[i], to) * degree2Radian,
                      child: const Icon(
                        Icons.navigation,
                        color: Colors.blue,
                        size: 36,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // display the UI widgets above the widget markers.
          const SourceAttribution(),
        ],
      ),
    );
  }

  /// Animates the markers to [positions].
  void _onPositions(List<Geographic> positions) {
    // An update that arrives while the markers still move starts from
    // where they show, so that they never jump.
    _from = [
      for (final (i, to) in _to.indexed) _lerp(_from[i], to, _animation.value),
    ];
    _to = positions;
    _animation.forward(from: 0);
  }

  /// The next positions from the live feed: each vehicle turns a little and
  /// drives on, some of them across the antimeridian.
  List<Geographic> _nextPositions() {
    final positions = <Geographic>[];
    for (final (i, position) in _to.indexed) {
      var heading = _headings[i] + _random.nextDouble() * 40 - 20;
      // Turn around before the vehicle leaves the tropics.
      final north = cos(heading * degree2Radian);
      if ((position.lat > 20 && north > 0) ||
          (position.lat < -20 && north < 0)) {
        heading += 180;
      }
      _headings[i] = heading % 360;
      positions.add(_move(position, _headings[i], 2));
    }
    return positions;
  }
}

/// Where the vehicles start, around the antimeridian.
const _start = [
  Geographic(lon: 175, lat: 5),
  Geographic(lon: 178, lat: -6),
  Geographic(lon: -177, lat: 2),
  Geographic(lon: -174, lat: -3),
  Geographic(lon: 179, lat: 10),
];

/// The location a fraction [t] of the way from [a] to [b], taking the short
/// way across the antimeridian: from longitude 179 to -179 is 2 degrees
/// east, not 358 degrees west.
Geographic _lerp(Geographic a, Geographic b, double t) {
  final lon = a.lon + _lonDelta(a, b) * t;
  return Geographic(
    lon: (lon + 540) % 360 - 180,
    lat: a.lat + (b.lat - a.lat) * t,
  );
}

/// The longitude difference from [a] to [b], between -180 and 180.
double _lonDelta(Geographic a, Geographic b) =>
    (b.lon - a.lon + 540) % 360 - 180;

/// The direction from [a] to [b], in degrees clockwise from north.
double _bearing(Geographic a, Geographic b) {
  final east = _lonDelta(a, b) * cos(a.lat * degree2Radian);
  final north = b.lat - a.lat;
  return atan2(east, north) / degree2Radian;
}

/// The location [distance] degrees from [a] in the direction of [heading],
/// in degrees clockwise from north.
Geographic _move(Geographic a, double heading, double distance) {
  final angle = heading * degree2Radian;
  final lon = a.lon + distance * sin(angle) / cos(a.lat * degree2Radian);
  return Geographic(
    lon: (lon + 540) % 360 - 180,
    lat: a.lat + distance * cos(angle),
  );
}
