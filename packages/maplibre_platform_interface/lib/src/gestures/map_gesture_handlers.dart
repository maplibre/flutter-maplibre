import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// Wraps [child], the map's platform widget, in a platform's gesture
/// detector, which moves the camera as [handlers] allow and reports their
/// events. See [MapLibreMapState.gestureDetector].
typedef MapGestureDetectorBuilder = Widget Function(
  BuildContext context,
  MapGestureHandlers handlers,
  Widget child,
);

/// What the gestures of a map may do, and the map events they report, for
/// the gesture detector of a platform ([MapLibreMapState.gestureDetector]).
///
/// The shared map state decides which events it needs: a callback is null
/// while nothing listens, so that the detector can skip the work, such as
/// waiting for a double tap before it reports a click.
@immutable
class MapGestureHandlers {
  /// Creates the handlers of a map's gestures.
  const MapGestureHandlers({
    required this.gestures,
    required this.movements,
    required this.toLngLat,
    this.onClick,
    this.onDoubleClick,
    this.onSecondaryClick,
    this.onLongClick,
    this.onDragStart,
    this.onDrag,
    this.onDragEnd,
    this.onPointerMove,
    this.onPointerLeave,
  });

  /// The gestures that are on.
  final MapGestures gestures;

  /// The parts of the camera that gestures may change.
  final MapMovements movements;

  /// The location at a point of the map, or null while the map can't tell.
  final Geographic? Function(Offset screenPoint) toLngLat;

  /// A tap or a click.
  final MapEventCallback<MapEventClick>? onClick;

  /// A double tap or double click, before the map zooms in.
  /// [MapEventDoubleClick.preventDefault] keeps the map from zooming, also
  /// once a returned [Future] completes.
  final FutureOr<void> Function(MapEventDoubleClick event)? onDoubleClick;

  /// A click with the secondary mouse button.
  final MapEventCallback<MapEventSecondaryClick>? onSecondaryClick;

  /// A long press of one finger, or a long click.
  final MapEventCallback<MapEventLongClick>? onLongClick;

  /// A one-finger or primary-mouse drag starts, where its pointer went down.
  /// [MapEventDragStart.preventDefault] keeps it from panning the map, also
  /// once a returned [Future] completes; until then the map holds the pan,
  /// and a pan that wasn't prevented catches up.
  final FutureOr<void> Function(MapEventDragStart event)? onDragStart;

  /// The pointer of the drag moved.
  final MapEventCallback<MapEventDrag>? onDrag;

  /// The drag ended, also when a second pointer went down.
  final MapEventCallback<MapEventDragEnd>? onDragEnd;

  /// A mouse or stylus without a pressed button moved over the map.
  final MapEventCallback<MapEventPointerMove>? onPointerMove;

  /// The mouse left the map.
  final MapEventCallback<MapEventPointerLeave>? onPointerLeave;

  /// Whether a drag reports its events.
  bool get reportsDrags =>
      onDragStart != null || onDrag != null || onDragEnd != null;

  /// Calls [emit] with the location at [screenPoint], if the map can tell
  /// it.
  void emit(
    Offset screenPoint,
    void Function(Geographic point, Offset screenPoint) emit,
  ) {
    final point = toLngLat(screenPoint);
    if (point != null) emit(point, screenPoint);
  }
}
