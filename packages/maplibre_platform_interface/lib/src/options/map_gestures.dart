part of 'map_options.dart';

/// The gestures that move the map camera, all on by default.
///
/// A gesture moves the camera only along the [MapMovements] that are on.
///
/// ```dart
/// MapOptions(
///   // No zooming with the scroll wheel.
///   gestures: MapGestures(scrollWheel: false),
/// )
/// ```
///
/// {@category Basic}
@immutable
class MapGestures {
  /// Turns every gesture on by default.
  const MapGestures({
    this.drag = true,
    this.fling = true,
    this.pinch = true,
    this.scrollWheel = true,
    this.doubleTap = true,
    this.doubleTapDrag = true,
    this.twoFingerTap = true,
    this.secondaryDrag = true,
    this.twoFingerDrag = true,
    this.boxZoom = true,
    this.keyboard = true,
    this.rotateThreshold = 25,
  }) : assert(rotateThreshold >= 0, 'rotateThreshold must not be negative');

  /// Turns every gesture off by default.
  ///
  /// For example, `MapGestures.none(drag: true)` only drags.
  const MapGestures.none({
    this.drag = false,
    this.fling = false,
    this.pinch = false,
    this.scrollWheel = false,
    this.doubleTap = false,
    this.doubleTapDrag = false,
    this.twoFingerTap = false,
    this.secondaryDrag = false,
    this.twoFingerDrag = false,
    this.boxZoom = false,
    this.keyboard = false,
    this.rotateThreshold = 25,
  }) : assert(rotateThreshold >= 0, 'rotateThreshold must not be negative');

  /// Drag one finger or the mouse to pan.
  final bool drag;

  /// Keep the map moving after a fast [drag] or [pinch] is released.
  final bool fling;

  /// Move two fingers on the screen or the trackpad: moving them together
  /// pans, spreading or pinching them zooms, and twisting them rotates.
  final bool pinch;

  /// Scroll with a mouse wheel to zoom.
  final bool scrollWheel;

  /// Double tap or double click to zoom in.
  final bool doubleTap;

  /// Double tap, keep the finger down and drag it to zoom: down zooms in, up
  /// zooms out.
  final bool doubleTapDrag;

  /// Tap with two fingers at once to zoom out.
  final bool twoFingerTap;

  /// Drag with the right mouse button, or with the left button while Ctrl is
  /// held: sideways to rotate, up or down to tilt.
  final bool secondaryDrag;

  /// Drag two fingers side by side up or down to tilt.
  final bool twoFingerDrag;

  /// Drag with the left mouse button while Shift is held to zoom into the
  /// box that the drag draws. Escape cancels it.
  final bool boxZoom;

  /// Move the map with the keyboard once a click focused it: the arrow keys
  /// pan, `+` and `-` zoom (twice as far with Shift), and Shift with the
  /// left and right arrows rotates, with the up and down arrows tilts.
  final bool keyboard;

  /// Logical pixels that two fingers of a [pinch] travel along their circle
  /// as they twist before it rotates the map, so that a pinch that only zooms
  /// or pans doesn't turn the map by accident. Once the twist passes it, the
  /// map turns with the fingers until they lift. 0 rotates right away.
  final double rotateThreshold;

  /// The gestures that both these and [other] allow, with the
  /// [rotateThreshold] of these.
  MapGestures restrictedBy(MapGestures other) => MapGestures(
    drag: drag && other.drag,
    fling: fling && other.fling,
    pinch: pinch && other.pinch,
    scrollWheel: scrollWheel && other.scrollWheel,
    doubleTap: doubleTap && other.doubleTap,
    doubleTapDrag: doubleTapDrag && other.doubleTapDrag,
    twoFingerTap: twoFingerTap && other.twoFingerTap,
    secondaryDrag: secondaryDrag && other.secondaryDrag,
    twoFingerDrag: twoFingerDrag && other.twoFingerDrag,
    boxZoom: boxZoom && other.boxZoom,
    keyboard: keyboard && other.keyboard,
    rotateThreshold: rotateThreshold,
  );

  /// A copy with the given gestures replaced.
  MapGestures copyWith({
    bool? drag,
    bool? fling,
    bool? pinch,
    bool? scrollWheel,
    bool? doubleTap,
    bool? doubleTapDrag,
    bool? twoFingerTap,
    bool? secondaryDrag,
    bool? twoFingerDrag,
    bool? boxZoom,
    bool? keyboard,
    double? rotateThreshold,
  }) => MapGestures(
    drag: drag ?? this.drag,
    fling: fling ?? this.fling,
    pinch: pinch ?? this.pinch,
    scrollWheel: scrollWheel ?? this.scrollWheel,
    doubleTap: doubleTap ?? this.doubleTap,
    doubleTapDrag: doubleTapDrag ?? this.doubleTapDrag,
    twoFingerTap: twoFingerTap ?? this.twoFingerTap,
    secondaryDrag: secondaryDrag ?? this.secondaryDrag,
    twoFingerDrag: twoFingerDrag ?? this.twoFingerDrag,
    boxZoom: boxZoom ?? this.boxZoom,
    keyboard: keyboard ?? this.keyboard,
    rotateThreshold: rotateThreshold ?? this.rotateThreshold,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MapGestures &&
          drag == other.drag &&
          fling == other.fling &&
          pinch == other.pinch &&
          scrollWheel == other.scrollWheel &&
          doubleTap == other.doubleTap &&
          doubleTapDrag == other.doubleTapDrag &&
          twoFingerTap == other.twoFingerTap &&
          secondaryDrag == other.secondaryDrag &&
          twoFingerDrag == other.twoFingerDrag &&
          boxZoom == other.boxZoom &&
          keyboard == other.keyboard &&
          rotateThreshold == other.rotateThreshold;

  @override
  int get hashCode => Object.hash(
    drag,
    fling,
    pinch,
    scrollWheel,
    doubleTap,
    doubleTapDrag,
    twoFingerTap,
    secondaryDrag,
    twoFingerDrag,
    boxZoom,
    keyboard,
    rotateThreshold,
  );

  @override
  String toString() =>
      'MapGestures(drag: $drag, fling: $fling, pinch: $pinch, '
      'scrollWheel: $scrollWheel, doubleTap: $doubleTap, '
      'doubleTapDrag: $doubleTapDrag, twoFingerTap: $twoFingerTap, '
      'secondaryDrag: $secondaryDrag, '
      'twoFingerDrag: $twoFingerDrag, boxZoom: $boxZoom, keyboard: $keyboard, '
      'rotateThreshold: $rotateThreshold)';
}
