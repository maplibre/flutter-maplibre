part of 'map_options.dart';

/// The gestures that move the map camera and how they move it, all on by
/// default.
///
/// Each gesture has its own options class; null turns the gesture off. A
/// gesture moves the camera only along the [MapMovements] that are on. The
/// defaults are the ones of the gesture recognizer of mln-rs.
///
/// ```dart
/// MapOptions(
///   gestures: MapGestures(
///     // No zooming with the scroll wheel.
///     scrollWheel: null,
///     // A double tap zooms in two levels.
///     doubleTap: TapZoomGesture(zoomLevels: 2),
///   ),
/// )
/// ```
///
/// {@category Basic}
@immutable
class MapGestures {
  /// Turns every gesture on by default.
  const MapGestures({
    this.drag = const DragGesture(),
    this.pinch = const PinchGesture(),
    this.scrollWheel = const ScrollWheelGesture(),
    this.doubleTap = const TapZoomGesture(zoomLevels: 1),
    this.doubleTapDrag = const TapDragGesture(),
    this.twoFingerTap = const TapZoomGesture(zoomLevels: -1),
    this.secondaryDrag = const SecondaryDragGesture(),
    this.twoFingerDrag = const TwoFingerDragGesture(),
    this.boxZoom = const BoxZoomGesture(),
    this.keyboard = const KeyboardGesture(),
    this.cooperative,
    this.metrics = const GestureMetrics(),
  });

  /// Turns every gesture off by default.
  ///
  /// For example, `MapGestures.none(drag: DragGesture())` only drags.
  const MapGestures.none({
    this.drag,
    this.pinch,
    this.scrollWheel,
    this.doubleTap,
    this.doubleTapDrag,
    this.twoFingerTap,
    this.secondaryDrag,
    this.twoFingerDrag,
    this.boxZoom,
    this.keyboard,
    this.cooperative,
    this.metrics = const GestureMetrics(),
  });

  /// Drag one finger or the mouse to pan.
  final DragGesture? drag;

  /// Move two fingers on the screen or the trackpad: moving them together
  /// pans, spreading or pinching them zooms, and twisting them rotates.
  final PinchGesture? pinch;

  /// Scroll with a mouse wheel to zoom.
  final ScrollWheelGesture? scrollWheel;

  /// Double tap or double click to zoom in.
  final TapZoomGesture? doubleTap;

  /// Double tap, keep the finger down and drag it to zoom: down zooms in, up
  /// zooms out.
  final TapDragGesture? doubleTapDrag;

  /// Tap with two fingers at once to zoom out.
  final TapZoomGesture? twoFingerTap;

  /// Drag with the right mouse button, or with the left button while Ctrl is
  /// held: sideways to rotate, up or down to tilt.
  final SecondaryDragGesture? secondaryDrag;

  /// Drag two fingers side by side up or down to tilt.
  final TwoFingerDragGesture? twoFingerDrag;

  /// Drag with the left mouse button while Shift is held to zoom into the
  /// box that the drag draws. Escape cancels it.
  final BoxZoomGesture? boxZoom;

  /// Move the map with the keyboard once a click focused it: the arrow keys
  /// pan, `+` and `-` zoom (twice as far with Shift), and Shift with the
  /// left and right arrows rotates, with the up and down arrows tilts.
  final KeyboardGesture? keyboard;

  /// Leave one-finger drags and plain scroll wheel turns to a scroll view
  /// around the map, so that the map doesn't trap the scrolling of the
  /// page: two fingers move the map, and the wheel zooms only while Ctrl
  /// or Cmd is held. The map shows a hint while it lets a gesture pass.
  /// Off (null) by default.
  final CooperativeGesture? cooperative;

  /// The distances and times that tell gestures apart, such as how far a
  /// tap may move before it is a drag. The defaults of mln-rs by default.
  final GestureMetrics metrics;

  /// The gestures that both these and [other] allow, each with its options
  /// from these. The [cooperative] mode and the [metrics] are the ones of
  /// these.
  MapGestures restrictedBy(MapGestures other) => MapGestures.none(
    drag: other.drag == null ? null : drag,
    pinch: other.pinch == null ? null : pinch,
    scrollWheel: other.scrollWheel == null ? null : scrollWheel,
    doubleTap: other.doubleTap == null ? null : doubleTap,
    doubleTapDrag: other.doubleTapDrag == null ? null : doubleTapDrag,
    twoFingerTap: other.twoFingerTap == null ? null : twoFingerTap,
    secondaryDrag: other.secondaryDrag == null ? null : secondaryDrag,
    twoFingerDrag: other.twoFingerDrag == null ? null : twoFingerDrag,
    boxZoom: other.boxZoom == null ? null : boxZoom,
    keyboard: other.keyboard == null ? null : keyboard,
    cooperative: cooperative,
    metrics: metrics,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MapGestures &&
          drag == other.drag &&
          pinch == other.pinch &&
          scrollWheel == other.scrollWheel &&
          doubleTap == other.doubleTap &&
          doubleTapDrag == other.doubleTapDrag &&
          twoFingerTap == other.twoFingerTap &&
          secondaryDrag == other.secondaryDrag &&
          twoFingerDrag == other.twoFingerDrag &&
          boxZoom == other.boxZoom &&
          keyboard == other.keyboard &&
          cooperative == other.cooperative &&
          metrics == other.metrics;

  @override
  int get hashCode => Object.hash(
    drag,
    pinch,
    scrollWheel,
    doubleTap,
    doubleTapDrag,
    twoFingerTap,
    secondaryDrag,
    twoFingerDrag,
    boxZoom,
    keyboard,
    cooperative,
    metrics,
  );

  @override
  String toString() =>
      'MapGestures(drag: $drag, pinch: $pinch, scrollWheel: $scrollWheel, '
      'doubleTap: $doubleTap, doubleTapDrag: $doubleTapDrag, '
      'twoFingerTap: $twoFingerTap, secondaryDrag: $secondaryDrag, '
      'twoFingerDrag: $twoFingerDrag, boxZoom: $boxZoom, '
      'keyboard: $keyboard, cooperative: $cooperative, metrics: $metrics)';
}

/// The point that stays in place while a gesture zooms or turns the map.
///
/// {@category Basic}
enum GestureAnchor {
  /// The point of the gesture: the pointer, or the middle of the fingers.
  focalPoint,

  /// The camera's center, where its [CameraPosition.focus] places it.
  cameraCenter,
}

/// A one-finger or mouse drag that pans ([MapGestures.drag]).
///
/// {@category Basic}
@immutable
class DragGesture {
  /// Creates a drag that pans.
  const DragGesture();

  @override
  bool operator ==(Object other) => other is DragGesture;

  @override
  int get hashCode => (DragGesture).hashCode;

  @override
  String toString() => 'DragGesture()';
}

/// Two fingers that pan, zoom and rotate ([MapGestures.pinch]).
///
/// {@category Basic}
@immutable
class PinchGesture {
  /// Creates a pinch with the defaults of mln-rs.
  const PinchGesture({
    this.zoomThreshold = 0.1,
    this.rotateThreshold = 25,
    this.rotateDuringZoom = true,
    this.zoomAnchor = GestureAnchor.focalPoint,
    this.rotateAnchor = GestureAnchor.focalPoint,
  }) : assert(
         zoomThreshold >= 0 && zoomThreshold < double.infinity,
         'zoomThreshold must be finite and not negative',
       ),
       assert(
         rotateThreshold >= 0 && rotateThreshold < double.infinity,
         'rotateThreshold must be finite and not negative',
       );

  /// Zoom levels that the fingers spread or close before the pinch zooms
  /// the map, so that a pinch that only pans or turns doesn't zoom by
  /// accident. 0.1 by default.
  final double zoomThreshold;

  /// Logical pixels that the fingers travel along their circle as they
  /// twist before the pinch rotates the map, so that a pinch that only
  /// zooms or pans doesn't turn the map by accident. Once the twist passes
  /// it, the map turns with the fingers until they lift. 0 rotates right
  /// away. 25 by default.
  final double rotateThreshold;

  /// Whether a pinch that started zooming may still rotate. True by default.
  final bool rotateDuringZoom;

  /// The point that stays while the pinch zooms. The middle of the fingers
  /// by default.
  final GestureAnchor zoomAnchor;

  /// The point that stays while the pinch rotates. The middle of the
  /// fingers by default.
  final GestureAnchor rotateAnchor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PinchGesture &&
          zoomThreshold == other.zoomThreshold &&
          rotateThreshold == other.rotateThreshold &&
          rotateDuringZoom == other.rotateDuringZoom &&
          zoomAnchor == other.zoomAnchor &&
          rotateAnchor == other.rotateAnchor;

  @override
  int get hashCode => Object.hash(
    zoomThreshold,
    rotateThreshold,
    rotateDuringZoom,
    zoomAnchor,
    rotateAnchor,
  );

  @override
  String toString() =>
      'PinchGesture(zoomThreshold: $zoomThreshold, '
      'rotateThreshold: $rotateThreshold, '
      'rotateDuringZoom: $rotateDuringZoom, zoomAnchor: $zoomAnchor, '
      'rotateAnchor: $rotateAnchor)';
}

/// A scroll wheel that zooms at the pointer ([MapGestures.scrollWheel]).
///
/// {@category Basic}
@immutable
class ScrollWheelGesture {
  /// Creates a scroll wheel zoom.
  const ScrollWheelGesture({this.zoomPerPixel = 1 / 450});

  /// Zoom levels per CSS pixel that the wheel scrolls, 1/450 by default as
  /// in MapLibre GL JS.
  final double zoomPerPixel;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScrollWheelGesture && zoomPerPixel == other.zoomPerPixel;

  @override
  int get hashCode => zoomPerPixel.hashCode;

  @override
  String toString() => 'ScrollWheelGesture(zoomPerPixel: $zoomPerPixel)';
}

/// A tap that zooms in steps: a double tap ([MapGestures.doubleTap]) or a
/// two-finger tap ([MapGestures.twoFingerTap]).
///
/// {@category Basic}
@immutable
class TapZoomGesture {
  /// Creates a tap that zooms by [zoomLevels].
  const TapZoomGesture({
    required this.zoomLevels,
    this.anchor = GestureAnchor.focalPoint,
  });

  /// Zoom levels that a tap adds; negative zooms out. 1 for a double tap
  /// and -1 for a two-finger tap by default.
  final double zoomLevels;

  /// The point that stays while the tap zooms. The tap by default.
  final GestureAnchor anchor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TapZoomGesture &&
          zoomLevels == other.zoomLevels &&
          anchor == other.anchor;

  @override
  int get hashCode => Object.hash(zoomLevels, anchor);

  @override
  String toString() =>
      'TapZoomGesture(zoomLevels: $zoomLevels, anchor: $anchor)';
}

/// A double tap whose second press drags to zoom
/// ([MapGestures.doubleTapDrag]).
///
/// {@category Basic}
@immutable
class TapDragGesture {
  /// Creates a double tap drag with the defaults of mln-rs.
  const TapDragGesture({
    this.zoomPerPixel = 1 / 128,
    this.anchor = GestureAnchor.cameraCenter,
  });

  /// Zoom levels per logical pixel that the finger drags down; negative
  /// zooms in as the finger moves up. 1/128 by default.
  final double zoomPerPixel;

  /// The point that stays while the drag zooms. The camera's center by
  /// default.
  final GestureAnchor anchor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TapDragGesture &&
          zoomPerPixel == other.zoomPerPixel &&
          anchor == other.anchor;

  @override
  int get hashCode => Object.hash(zoomPerPixel, anchor);

  @override
  String toString() =>
      'TapDragGesture(zoomPerPixel: $zoomPerPixel, anchor: $anchor)';
}

/// A right-button or Ctrl + left-button drag that rotates and tilts
/// ([MapGestures.secondaryDrag]).
///
/// {@category Basic}
@immutable
class SecondaryDragGesture {
  /// Creates a rotating drag with the defaults of mln-rs.
  const SecondaryDragGesture({
    this.bearingPerPixel = 0.5,
    this.pitchPerPixel = -0.5,
    this.anchor = GestureAnchor.cameraCenter,
  });

  /// Degrees of bearing per logical pixel that the pointer drags to the
  /// right. 0.5 by default.
  final double bearingPerPixel;

  /// Degrees of pitch per logical pixel that the pointer drags down;
  /// negative tilts up as the pointer moves up. -0.5 by default.
  final double pitchPerPixel;

  /// The point that stays while the drag turns or tilts the map. The
  /// camera's center by default.
  final GestureAnchor anchor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SecondaryDragGesture &&
          bearingPerPixel == other.bearingPerPixel &&
          pitchPerPixel == other.pitchPerPixel &&
          anchor == other.anchor;

  @override
  int get hashCode => Object.hash(bearingPerPixel, pitchPerPixel, anchor);

  @override
  String toString() =>
      'SecondaryDragGesture(bearingPerPixel: $bearingPerPixel, '
      'pitchPerPixel: $pitchPerPixel, anchor: $anchor)';
}

/// Two fingers side by side that drag up or down to tilt
/// ([MapGestures.twoFingerDrag]).
///
/// {@category Basic}
@immutable
class TwoFingerDragGesture {
  /// Creates a two-finger tilt with the defaults of mln-rs.
  const TwoFingerDragGesture({this.pitchPerPixel = -0.5, this.slop = 2})
    : assert(
        slop >= 0 && slop < double.infinity,
        'slop must be finite and not negative',
      );

  /// Degrees of pitch per logical pixel that the fingers drag down;
  /// negative tilts up as the fingers move up. -0.5 by default.
  final double pitchPerPixel;

  /// Logical pixels that both fingers move before the map tells a tilt from
  /// a pinch. 2 by default.
  final double slop;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TwoFingerDragGesture &&
          pitchPerPixel == other.pitchPerPixel &&
          slop == other.slop;

  @override
  int get hashCode => Object.hash(pitchPerPixel, slop);

  @override
  String toString() =>
      'TwoFingerDragGesture(pitchPerPixel: $pitchPerPixel, slop: $slop)';
}

/// A Shift + drag that zooms into the box it draws ([MapGestures.boxZoom]).
///
/// {@category Basic}
@immutable
class BoxZoomGesture {
  /// Creates a box zoom with the defaults of mln-rs.
  const BoxZoomGesture({this.duration = const Duration(milliseconds: 500)});

  /// How long the camera eases into the box. [Duration.zero] jumps. 500 ms
  /// by default.
  final Duration duration;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BoxZoomGesture && duration == other.duration;

  @override
  int get hashCode => duration.hashCode;

  @override
  String toString() => 'BoxZoomGesture(duration: $duration)';
}

/// The keys that move a focused map ([MapGestures.keyboard]), with the
/// steps of MapLibre GL JS by default.
///
/// {@category Basic}
@immutable
class KeyboardGesture {
  /// Creates the keyboard steps.
  const KeyboardGesture({
    this.panPixels = 100,
    this.zoomLevels = 1,
    this.bearingDegrees = 15,
    this.pitchDegrees = 10,
  });

  /// Logical pixels that an arrow key pans. 100 by default.
  final double panPixels;

  /// Zoom levels that `+` and `-` zoom, twice as many with Shift. 1 by
  /// default.
  final double zoomLevels;

  /// Degrees that Shift with the left or right arrow rotates. 15 by
  /// default.
  final double bearingDegrees;

  /// Degrees that Shift with the up or down arrow tilts. 10 by default.
  final double pitchDegrees;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeyboardGesture &&
          panPixels == other.panPixels &&
          zoomLevels == other.zoomLevels &&
          bearingDegrees == other.bearingDegrees &&
          pitchDegrees == other.pitchDegrees;

  @override
  int get hashCode =>
      Object.hash(panPixels, zoomLevels, bearingDegrees, pitchDegrees);

  @override
  String toString() =>
      'KeyboardGesture(panPixels: $panPixels, zoomLevels: $zoomLevels, '
      'bearingDegrees: $bearingDegrees, pitchDegrees: $pitchDegrees)';
}

/// What a hint of [CooperativeGesture] asks for.
///
/// {@category Basic}
enum CooperativeHint {
  /// A one-finger drag scrolled past the map: two fingers move it.
  touch,

  /// A scroll wheel or a trackpad scrolled past the map: Ctrl or Cmd with
  /// the wheel or the trackpad zooms it.
  scrollWheel,
}

/// Leaves one-finger drags and plain scroll wheel turns to the page around
/// the map ([MapGestures.cooperative]), as `cooperativeGestures` of
/// MapLibre GL JS.
///
/// A one-finger drag doesn't pan the map, so a scroll view around the map
/// takes it; two fingers pan, zoom, turn and tilt the map. A scroll wheel
/// zooms the map only while Ctrl or Cmd is held. A trackpad zooms the map
/// by pinching, and its two-finger scroll zooms the map like a wheel while
/// Ctrl or Cmd is held. Mouse drags, taps and the keyboard work as without
/// it. While the map lets a gesture pass, it shows a hint over itself that
/// fades out once the gesture stops.
///
/// ```dart
/// MapOptions(
///   gestures: MapGestures(
///     cooperative: CooperativeGesture(
///       touchHint: 'Zwei Finger bewegen die Karte',
///     ),
///   ),
/// )
/// ```
///
/// {@category Basic}
@immutable
class CooperativeGesture {
  /// Creates the cooperative gestures with an English hint.
  const CooperativeGesture({
    this.touchHint = 'Use two fingers to move the map',
    this.scrollWheelHint,
    this.hintBuilder,
    this.hintDuration = const Duration(milliseconds: 1500),
  });

  /// The text of the hint after a one-finger drag.
  final String touchHint;

  /// The text of the hint after a scroll wheel turn or a trackpad scroll
  /// without Ctrl or Cmd. By default "Use ⌘ + scroll to zoom the map" on
  /// macOS and iOS and "Use Ctrl + scroll to zoom the map" elsewhere, see
  /// [textOf].
  final String? scrollWheelHint;

  /// Builds the hint instead of the default dark overlay with the text,
  /// given which [CooperativeHint] it is and its text ([textOf]). The map
  /// fades it in and out, fills itself with it and lets pointers through
  /// it.
  ///
  /// The map calls the builder it has on each build. It isn't part of `==`,
  /// so that a closure written in `build` doesn't count as a change of the
  /// map's options.
  final Widget Function(
    BuildContext context,
    CooperativeHint hint,
    String text,
  )?
  hintBuilder;

  /// How long the hint stays after the gesture's last event before it
  /// fades out. 1.5 s by default.
  final Duration hintDuration;

  /// The text of [hint] on the current platform.
  String textOf(CooperativeHint hint) => switch (hint) {
    CooperativeHint.touch => touchHint,
    CooperativeHint.scrollWheel =>
      scrollWheelHint ??
          switch (defaultTargetPlatform) {
            TargetPlatform.macOS ||
            TargetPlatform.iOS => 'Use ⌘ + scroll to zoom the map',
            _ => 'Use Ctrl + scroll to zoom the map',
          },
  };

  /// Whether these and [other] are the same, apart from [hintBuilder].
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CooperativeGesture &&
          touchHint == other.touchHint &&
          scrollWheelHint == other.scrollWheelHint &&
          hintDuration == other.hintDuration;

  @override
  int get hashCode => Object.hash(touchHint, scrollWheelHint, hintDuration);

  @override
  String toString() =>
      'CooperativeGesture(touchHint: $touchHint, '
      'scrollWheelHint: $scrollWheelHint, hintDuration: $hintDuration)';
}

/// The distances and times that tell gestures apart
/// ([MapGestures.metrics]), with the defaults of mln-rs.
///
/// The map takes part in Flutter's gesture arena: a scroll view around the
/// map wins a touch drag once it moves 18 logical pixels (`kTouchSlop`), so
/// a [touchSlop] above that leaves every touch drag to the scroll view.
///
/// {@category Basic}
@immutable
class GestureMetrics {
  /// Creates the metrics with the defaults of mln-rs.
  const GestureMetrics({
    this.touchSlop = 8,
    this.mouseSlop = 3,
    this.doubleTapSlop = 40,
    this.doubleTapInterval = const Duration(milliseconds: 300),
    this.longPressDuration = const Duration(milliseconds: 500),
  }) : assert(
         touchSlop >= 0 && touchSlop < double.infinity,
         'touchSlop must be finite and not negative',
       ),
       assert(
         mouseSlop >= 0 && mouseSlop < double.infinity,
         'mouseSlop must be finite and not negative',
       ),
       assert(
         doubleTapSlop >= 0 && doubleTapSlop < double.infinity,
         'doubleTapSlop must be finite and not negative',
       );

  /// Logical pixels that a finger or a pen may move before its press is a
  /// drag or a two-finger gesture rather than a tap. 8 by default.
  final double touchSlop;

  /// Logical pixels that a mouse may move while a button is down before
  /// its press is a drag rather than a click, the click tolerance. 3 by
  /// default.
  final double mouseSlop;

  /// Logical pixels that the second tap of a double tap may be away from
  /// the first, and that the fingers of a two-finger tap may travel. 40 by
  /// default.
  final double doubleTapSlop;

  /// The longest time between the two taps of a double tap, or between
  /// the fingers of a two-finger tap. It is also how long a click waits
  /// while a double tap means something. Not negative; 300 ms by default.
  final Duration doubleTapInterval;

  /// How long a press stays still before it is a long click. Positive;
  /// 500 ms by default.
  final Duration longPressDuration;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GestureMetrics &&
          touchSlop == other.touchSlop &&
          mouseSlop == other.mouseSlop &&
          doubleTapSlop == other.doubleTapSlop &&
          doubleTapInterval == other.doubleTapInterval &&
          longPressDuration == other.longPressDuration;

  @override
  int get hashCode => Object.hash(
    touchSlop,
    mouseSlop,
    doubleTapSlop,
    doubleTapInterval,
    longPressDuration,
  );

  @override
  String toString() =>
      'GestureMetrics(touchSlop: $touchSlop, mouseSlop: $mouseSlop, '
      'doubleTapSlop: $doubleTapSlop, doubleTapInterval: $doubleTapInterval, '
      'longPressDuration: $longPressDuration)';
}
