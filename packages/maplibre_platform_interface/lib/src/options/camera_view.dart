part of 'map_options.dart';

/// How pan, fling and anchored zoom gestures turn a globe
/// ([MapOptions.globePanMode]).
///
/// {@category Basic}
enum GlobePanMode {
  /// Keeps the bearing while the globe turns under the finger, and stops at
  /// the poles.
  turntable,

  /// Turns the globe freely like a trackball where [MapOptions.bearingLimit]
  /// lets the bearing turn: the bearing turns with the globe, and a pan
  /// crosses the poles. With the default [BearingLimit.standard], the map
  /// stays north up below zoom 5.5, so it pans like [turntable] there; set
  /// `bearingLimit: .free()` for a free globe at every zoom.
  trackball,
}

/// Where north points on the screen at a bearing of 0
/// ([MapOptions.northOrientation]).
///
/// {@category Basic}
enum NorthOrientation {
  /// North points up, as on most maps.
  up,

  /// North points to the right, as on a display mounted on its side.
  right,

  /// North points down.
  down,

  /// North points to the left.
  left,
}

/// What stays in place when [MapOptions.padding] changes
/// ([MapOptions.paddingKeep]).
///
/// {@category Basic}
enum PaddingKeep {
  /// The center of the camera, which moves with the visible area, so that
  /// what the camera looks at stays in the middle of what the user can see,
  /// as when a keyboard or a sheet opens.
  center,

  /// The picture: the location drawn at the new focus becomes the center
  /// and stays where it is on the screen, as when a panel slides over a
  /// place that the user looks at.
  ///
  /// On a pitched map or a globe, the rest of the picture shifts with the
  /// perspective. Where the new focus shows no location, such as the sky,
  /// and during a fly animation, the center stays.
  picture,
}

/// How the camera projects the 3D map onto the screen
/// ([MapOptions.cameraProjection]).
///
/// {@category Basic}
@immutable
sealed class CameraProjection {
  const CameraProjection._();

  /// A perspective view, where what is far away draws smaller. The default.
  const factory CameraProjection.perspective() = CameraProjectionPerspective;

  /// Draws heights, such as of extruded buildings, as a fixed shift on the
  /// screen: a point moves by [heightOffset] logical pixels per pixel of its
  /// height, the same near and far. The default draws heights straight up.
  ///
  /// The ground still draws with the camera's pitch, as in perspective. With
  /// a pitch of 0, for example with `maxPitch: .fixed(0)`, the map is an
  /// oblique (axonometric) view: a top-down map whose buildings lean by
  /// [heightOffset]. A globe always draws in perspective.
  ///
  /// [heightOffset] must be finite; the map keeps its projection otherwise.
  ///
  /// ```dart
  /// MapOptions(
  ///   maxPitch: .fixed(0),
  ///   cameraProjection: .oblique(heightOffset: Offset(0.5, -0.5)),
  /// )
  /// ```
  const factory CameraProjection.oblique({Offset heightOffset}) =
      CameraProjectionOblique;
}

/// A perspective view ([CameraProjection.perspective]).
///
/// {@category Basic}
final class CameraProjectionPerspective extends CameraProjection {
  /// Creates a perspective view.
  const CameraProjectionPerspective() : super._();

  @override
  bool operator ==(Object other) => other is CameraProjectionPerspective;

  @override
  int get hashCode => (CameraProjectionPerspective).hashCode;

  @override
  String toString() => 'CameraProjection.perspective()';
}

/// Heights drawn as a fixed shift on the screen ([CameraProjection.oblique]).
///
/// {@category Basic}
final class CameraProjectionOblique extends CameraProjection {
  /// Creates an oblique projection.
  const CameraProjectionOblique({this.heightOffset = const Offset(0, -1)})
    : super._();

  /// The shift on the screen of a point per logical pixel of its height, x
  /// to the right and y down. Must be finite.
  final Offset heightOffset;

  @override
  bool operator ==(Object other) =>
      other is CameraProjectionOblique && heightOffset == other.heightOffset;

  @override
  int get hashCode => heightOffset.hashCode;

  @override
  String toString() => 'CameraProjection.oblique(heightOffset: $heightOffset)';
}
