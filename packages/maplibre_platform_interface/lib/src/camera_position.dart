import 'package:flutter/widgets.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';
import 'package:maplibre_platform_interface/src/widget/inherited_model.dart';

/// The current camera position on the map.
///
/// {@category Basic}
@immutable
class CameraPosition {
  /// Default constructor for a [CameraPosition].
  const CameraPosition({
    required this.center,
    required this.zoom,
    required this.bearing,
    required this.pitch,
    this.roll = 0,
    this.focus = Alignment.center,
    this.fieldOfView = defaultFieldOfView,
    this.centerAltitude = 0,
  });

  /// The vertical field of view in degrees that a map starts with.
  static const double defaultFieldOfView = 36.86989764584402;

  /// The position of the map center.
  final Geographic center;

  /// The zoom level of the map.
  final double zoom;

  /// The bearing of the map.
  final double bearing;

  /// The camera pitch of the map.
  final double pitch;

  /// The camera roll of the map in degrees.
  final double roll;

  /// Where [center] draws in the area that the user can see, the map inside
  /// its [MapOptions.padding]: [Alignment.center] in its middle, and
  /// `Alignment(0, 0.5)` three quarters of the way down, as a navigation app
  /// shows the user's location low on the screen.
  ///
  /// Like an [Alignment] within its box, it ranges from -1 to 1 on each axis;
  /// the map clamps values outside that range.
  final Alignment focus;

  /// The vertical field of view of the camera in degrees.
  final double fieldOfView;

  /// The altitude of [center] in meters above sea level. The camera looks at
  /// this point, for example at a mountain top.
  ///
  /// Over 3D terrain, it is the height of the ground at [center], unless
  /// [MapOptions.centerClampedToGround] is false.
  final double centerAltitude;

  /// A [CameraUpdate] that moves a map to this camera, for example to
  /// restore a saved camera.
  CameraUpdatePosition toCameraUpdate() => CameraUpdatePosition(
    center: center,
    zoom: zoom,
    bearing: bearing,
    pitch: pitch,
    roll: roll,
    focus: focus,
    fieldOfView: fieldOfView,
    centerAltitude: centerAltitude,
  );

  /// Find the [CameraPosition] of the closest [MapLibreMap] in the widget tree.
  /// Returns null if called outside of the [MapLibreMap.children].
  static CameraPosition? maybeOf(BuildContext context) =>
      MapLibreInheritedModel.maybeCameraPositionOf(context);

  /// Find the [CameraPosition] of the closest [MapLibreMap] in the widget tree.
  /// Throws an [StateError] if called outside of the [MapLibreMap.children].
  static CameraPosition of(BuildContext context) =>
      maybeOf(context) ??
      (throw StateError('Unable to find an instance of CameraPosition'));

  @override
  String toString() =>
      'CameraPosition('
      'center: Geographic(lon: ${center.lon}, lat: ${center.lat}), '
      'zoom: $zoom, bearing: $bearing, pitch: $pitch, roll: $roll, '
      'focus: $focus, fieldOfView: $fieldOfView, '
      'centerAltitude: $centerAltitude)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CameraPosition &&
          runtimeType == other.runtimeType &&
          center == other.center &&
          zoom == other.zoom &&
          bearing == other.bearing &&
          pitch == other.pitch &&
          roll == other.roll &&
          focus == other.focus &&
          fieldOfView == other.fieldOfView &&
          centerAltitude == other.centerAltitude;

  @override
  int get hashCode => Object.hash(
    center,
    zoom,
    bearing,
    pitch,
    roll,
    focus,
    fieldOfView,
    centerAltitude,
  );
}
