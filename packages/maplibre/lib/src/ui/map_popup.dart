import 'package:flutter/widgets.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre/src/widget_layer.dart';

/// Shows [child] at a location of the map, such as the name of a place the
/// user tapped, by using it in [MapLibreMap.children].
///
/// The app opens a popup by adding it, usually in the tap callback of a
/// marker or a layer, and closes it by removing it. [onDismiss] reports a
/// tap on the map outside of the popup, which usually closes it:
///
/// ```dart
/// MapLibreMap(
///   layers: [
///     MarkerLayer(
///       points: [for (final place in places) Feature(geometry: Point(place))],
///       onClick: (event) => setState(() => _selected = event.index),
///     ),
///   ],
///   children: [
///     if (_selected case final selected?)
///       MapPopup(
///         point: places[selected],
///         onDismiss: () => setState(() => _selected = null),
///         child: const Card(child: Text('Hello')),
///       ),
///   ],
/// )
/// ```
///
/// The popup follows its location as the camera moves, and hides while the
/// location lies on the far side of a globe. It takes the pointers on the
/// whole box of [child], so its buttons work, and lets the others through
/// to the map.
///
/// {@category UI}
@immutable
class MapPopup extends StatelessWidget {
  /// Shows [child] at [point].
  const MapPopup({
    required this.point,
    required this.child,
    this.anchor = Alignment.bottomCenter,
    this.offset = Offset.zero,
    this.onDismiss,
    super.key,
  });

  /// The location that the popup points at.
  final Geographic point;

  /// The point of [child] that lies on [point]. Defaults to
  /// [Alignment.bottomCenter], which shows the popup above its location.
  final Alignment anchor;

  /// How far the popup moves from its [anchor] on the screen, in logical
  /// pixels, for example to leave room for a marker. Defaults to none.
  final Offset offset;

  /// Called when the user taps the map outside of the popup.
  final VoidCallback? onDismiss;

  /// The content of the popup, which sizes itself.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final controller = MapController.maybeOf(context);
    final camera = CameraPosition.maybeOf(context);
    if (controller == null || camera == null) return const SizedBox.shrink();
    final location = visibleScreenLocation(controller, camera, point);
    final dismiss = onDismiss;
    return MapPlugin(
      onClick: dismiss == null ? null : (_) => dismiss(),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (location != null)
            Positioned(
              left: location.dx + offset.dx,
              top: location.dy + offset.dy,
              child: FractionalTranslation(
                translation: Offset(-(anchor.x + 1) / 2, -(anchor.y + 1) / 2),
                // The whole box takes the pointers, also where the content
                // draws nothing, such as its padding.
                child: Listener(behavior: HitTestBehavior.opaque, child: child),
              ),
            ),
        ],
      ),
    );
  }
}
