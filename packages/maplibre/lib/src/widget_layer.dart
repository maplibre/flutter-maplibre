import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre/src/translucent_pointer.dart';

/// Use the [WidgetLayer] to display [Widget]s on the [MapLibreMap]
/// by using it in [MapLibreMap.children].
///
/// Only the markers that show on the map are built: a marker hides, and
/// loses its state, while it lies on the far side of a globe or its
/// [Marker.size] lies outside of the map.
///
/// {@category Layers}
class WidgetLayer extends StatelessWidget {
  /// Create a new [WidgetLayer] widget.
  const WidgetLayer({
    required this.markers,
    this.allowInteraction = false,
    super.key,
  });

  /// The list of [Marker]s.
  final List<Marker> markers;

  /// Let [Marker]s take pointers, so they can handle gestures. Otherwise
  /// pointers pass through them to the map.
  final bool allowInteraction;

  @override
  Widget build(BuildContext context) {
    final controller = MapController.maybeOf(context);
    final camera = CameraPosition.maybeOf(context);
    if (controller == null || camera == null) return const SizedBox.shrink();

    final layer = LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // The map clips its children to its own size.
        final view = size.isFinite ? Offset.zero & size : null;
        return Stack(children: _children(controller, camera, view));
      },
    );

    if (allowInteraction) return layer;
    // The markers must not keep pointers from the map's gestures.
    return TranslucentPointer(child: layer);
  }

  /// The markers that show in [view], the part of the screen that the map
  /// covers, or all markers on the near side of a globe without a [view].
  List<Widget> _children(
    MapController controller,
    CameraPosition camera,
    Rect? view,
  ) {
    final grounds = _groundsAt(controller, camera, [
      for (final marker in markers) marker.point,
    ]);

    final children = <Widget>[];
    for (final (i, m) in markers.indexed) {
      final (offset, east, north) = grounds[i];
      final matrix = _markerMatrix(east, north, flat: m.flat, rotate: m.rotate);
      // A marker on the far side of a globe, or behind the camera, hides.
      if (matrix == null) continue;
      if (view != null && !view.overlaps(_markerBounds(m, offset, matrix))) {
        continue;
      }
      children.add(
        Positioned(
          // Each marker keeps its state while others hide.
          key: ValueKey(i),
          left: offset.dx - m.size.width / 2 * (m.alignment.x + 1),
          top: offset.dy - m.size.height / 2 * (m.alignment.y + 1),
          height: m.size.height,
          width: m.size.width,
          child: Transform(
            transform: matrix,
            alignment: m.alignment,
            child: m.child,
          ),
        ),
      );
    }
    return children;
  }
}

/// The bounds on the screen of [marker], at [offset] and turned by
/// [matrix] around its alignment.
Rect _markerBounds(Marker marker, Offset offset, Matrix4 matrix) {
  final size = marker.size;
  final box = Rect.fromLTWH(
    -size.width / 2 * (marker.alignment.x + 1),
    -size.height / 2 * (marker.alignment.y + 1),
    size.width,
    size.height,
  );
  return MatrixUtils.transformRect(matrix, box).shift(offset);
}

/// How many pixels the steps east and north of a marker span, at the
/// camera's zoom on a flat map.
const _stepPixels = 10;

/// The latitude that the steps of a marker at [lat] start from: off the
/// poles, where a step east doesn't move.
double _stepLatitude(double lat) => lat.clamp(-89, 89);

/// Where the steps of a marker at [point] start, and end after [step]
/// degrees east and the same distance north.
List<Geographic> _steps(Geographic point, double step) {
  final lat = _stepLatitude(point.lat);
  return [
    Geographic(lon: point.lon, lat: lat),
    Geographic(lon: point.lon + _eastStep(point.lon, step), lat: lat),
    Geographic(lon: point.lon, lat: lat + _northStep(lat, step)),
  ];
}

/// The step east of a location at [lon], [step] degrees long. It points
/// west in the eastern half of the world, so that it never crosses the
/// antimeridian, where a projection may draw it in another copy of the
/// world.
double _eastStep(double lon, double step) => lon > 0 ? -step : step;

/// The step north of a location at [lat], for a step of [east] degrees
/// east: the same distance on the ground. It points south near the north
/// pole, which has nothing north of it.
double _northStep(double lat, double east) {
  final step = east * cos(lat * degree2Radian);
  return lat + step > 89 ? -step : step;
}

/// Where each of [points] shows on the screen, with the screen offsets of
/// equally long steps east and north of it, which show how the map draws
/// the ground there: its bearing, pitch and roll, and the curve of a globe.
/// At a pole, where east has no length, the steps start a little off it.
/// All points take one call of [MapController.toScreenLocations].
List<(Offset location, Offset east, Offset north)> _groundsAt(
  MapController controller,
  CameraPosition camera,
  List<Geographic> points,
) {
  final step = _stepPixels * 360 / (512 * pow(2, camera.zoom));
  final offsets = controller.toScreenLocations([
    for (final point in points) ...[point, ..._steps(point, step)],
  ]);
  return [
    for (final (i, point) in points.indexed)
      (
        offsets[i * 4],
        (offsets[i * 4 + 2] - offsets[i * 4 + 1]) *
            _eastStep(point.lon, step).sign,
        (offsets[i * 4 + 3] - offsets[i * 4 + 1]) *
            _northStep(_stepLatitude(point.lat), step).sign,
      ),
  ];
}

/// The determinant of the ground's matrix of the steps [east] and [north],
/// negative where the ground faces the camera. The far side of a globe
/// shows mirrored: its east is left of north. So does the ground behind the
/// camera, which a perspective turns over.
double _determinant(Offset east, Offset north) =>
    east.dx * north.dy - east.dy * north.dx;

/// Where [point] shows on the map, or null if it lies on the far side of a
/// globe or behind the camera.
Offset? visibleScreenLocation(
  MapController controller,
  CameraPosition camera,
  Geographic point,
) {
  final (location, east, north) = _groundsAt(controller, camera, [
    point,
  ]).single;
  return _determinant(east, north) < 0 ? location : null;
}

/// The transform of a marker at a location where [east] and [north] are the
/// screen offsets of equally long steps east and north, or null if the
/// location is on the far side of a globe or behind the camera. A [flat]
/// marker lies on the ground, at the size it has on a map that isn't
/// tilted. A marker that doesn't [rotate] keeps its top towards the top of
/// the screen, otherwise towards north.
Matrix4? _markerMatrix(
  Offset east,
  Offset north, {
  required bool flat,
  required bool rotate,
}) {
  final det = _determinant(east, north);
  if (!(det < 0)) return null;
  if (!flat) {
    if (!rotate) return Matrix4.identity();
    return Matrix4.rotationZ(atan2(north.dx, -north.dy));
  }
  // The ground's scale, which the steps share where the ground faces the
  // camera, as their largest singular value.
  final sum = east.distanceSquared + north.distanceSquared;
  final scale = sqrt((sum + sqrt(max(0, sum * sum - 4 * det * det))) / 2);
  // The ground directions, in steps east and north, of the marker's right
  // and down.
  final Offset right;
  final Offset down;
  if (rotate) {
    right = const Offset(1, 0);
    down = const Offset(0, -1);
  } else {
    // The direction on the ground that shows towards the top of the
    // screen: the inverse of the ground's matrix applied to (0, -1).
    final up = Offset(north.dx, -east.dx) / det;
    final unit = up / up.distance;
    right = Offset(unit.dy, -unit.dx);
    down = -unit;
  }
  Offset toScreen(Offset ground) =>
      (east * ground.dx + north * ground.dy) / scale;
  final x = toScreen(right);
  final y = toScreen(down);
  return Matrix4.identity()
    ..setEntry(0, 0, x.dx)
    ..setEntry(1, 0, x.dy)
    ..setEntry(0, 1, y.dx)
    ..setEntry(1, 1, y.dy);
}

/// Model class for a widget marker, can be used in a [WidgetLayer].
///
/// {@category Layers}
@immutable
class Marker {
  /// Create a new [Marker] instance.
  const Marker({
    required this.point,
    required this.size,
    required this.child,
    this.alignment = Alignment.center,
    this.rotate = false,
    this.flat = false,
  });

  /// The [Geographic] of the [Marker].
  final Geographic point;

  /// The [Size] of the [Marker]. This needs to be set to the same dimensions
  /// as the [child] Widget: the [WidgetLayer] leaves out a marker whose size
  /// lies outside of the map, so anything the [child] paints beyond it may
  /// disappear before the marker leaves the screen.
  final Size size;

  /// Set to true if the top of the marker should point north, which turns
  /// it with the bearing and roll of the map. The [Marker] stays upright on
  /// the screen when set to false.
  ///
  /// Defaults to false.
  final bool rotate;

  /// Set to true if the marker should lie flat on the ground, tilted with
  /// the pitch of the map and curved away with a globe, at the size it has
  /// on a map that isn't tilted.
  ///
  /// Defaults to false.
  final bool flat;

  /// Set the [Alignment] of the marker. Defaults to [Alignment.center].
  final Alignment alignment;

  /// The child widget. You can use any kind of [Widget] here. Use a [Builder]
  /// if you need to access the [MapLibreMap] context.
  final Widget child;
}
