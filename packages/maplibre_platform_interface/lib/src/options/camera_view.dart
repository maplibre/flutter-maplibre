part of 'map_options.dart';

/// How pan, fling and anchored zoom gestures turn a globe
/// ([MapOptions.globePanMode]).
///
/// {@category Basic}
enum GlobePanMode {
  /// Keeps the bearing while the globe turns under the finger, and stops at
  /// the poles.
  turntable,

  /// Turns the globe freely like a trackball. The bearing turns with the
  /// globe, and a pan crosses the poles where [MapOptions.bearingLimit]
  /// lets the bearing turn.
  trackball,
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

  /// An oblique (axonometric) view without perspective, where the height of
  /// a point, such as of an extruded building, shifts it on the screen by
  /// [heightOffset] logical pixels per pixel of height. The default draws
  /// heights straight up.
  ///
  /// It applies to a flat map; a globe always draws in perspective.
  ///
  /// ```dart
  /// MapOptions(cameraProjection: .oblique(heightOffset: Offset(0.5, -0.5)))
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

/// An oblique view without perspective ([CameraProjection.oblique]).
///
/// {@category Basic}
final class CameraProjectionOblique extends CameraProjection {
  /// Creates an oblique view.
  const CameraProjectionOblique({this.heightOffset = const Offset(0, -1)})
    : super._();

  /// The shift on the screen of a point per logical pixel of its height, x
  /// to the right and y down.
  final Offset heightOffset;

  @override
  bool operator ==(Object other) =>
      other is CameraProjectionOblique && heightOffset == other.heightOffset;

  @override
  int get hashCode => heightOffset.hashCode;

  @override
  String toString() => 'CameraProjection.oblique(heightOffset: $heightOffset)';
}
