import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre/src/ui/map_button.dart';

/// A pin at the edge of the map that points towards a [position] outside
/// the view, such as the location of the user after they moved the map
/// away from it.
///
/// Use it in [MapLibreMap.children]. The pin hides while [position] lies
/// in the visible part of the map: inside [MapOptions.padding] and
/// [padding]. It slides along the edges of that part while the camera
/// moves, pointing from its middle. A press moves the camera to [position], or
/// calls [onPressed] instead.
///
/// ```dart
/// MapLibreMap(
///   children: [
///     MapPointerPin(
///       position: home,
///       label: 'Show home',
///     ),
///   ],
/// )
/// ```
///
/// {@category UI}
@immutable
class MapPointerPin extends StatelessWidget {
  /// Shows a pin that points towards [position] while it is off screen.
  const MapPointerPin({
    required this.position,
    this.child,
    this.onPressed,
    this.animation = const CameraAnimation.ease(
      duration: Duration(milliseconds: 500),
    ),
    this.label = 'Show the position',
    this.padding = const EdgeInsets.all(10),
    this.radius = 20,
    this.backgroundColor = MapButton.defaultBackgroundColor,
    this.iconColor = MapButton.defaultIconColor,
    super.key,
  });

  /// The position that the pin points towards.
  final Geographic position;

  /// The content of the pin, such as an icon, which stays upright while
  /// the pin turns. Defaults to a dot in [iconColor].
  final Widget? child;

  /// Called when the pin is pressed, instead of moving the camera to
  /// [position].
  final VoidCallback? onPressed;

  /// The animation that moves the camera to [position] when the pin is
  /// pressed. Defaults to a 500 ms ease.
  final CameraAnimation animation;

  /// The semantic label of the pin.
  final String label;

  /// The space between the pin and the edges of the map, inside the safe
  /// area of the screen and [MapOptions.padding]. The pin shows until
  /// [position] is inside the map minus this padding.
  final EdgeInsets padding;

  /// The radius of the round part of the pin. Its tip reaches half of this
  /// further out. Defaults to 20.
  final double radius;

  /// The background color of the pin. Defaults to white.
  final Color backgroundColor;

  /// The color of the default dot in the pin. Defaults to dark grey.
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final controller = MapController.maybeOf(context);
    final camera = CameraPosition.maybeOf(context);
    if (controller == null || camera == null) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (!size.isFinite) return const SizedBox.shrink();
        // The part of the map that the user sees, such as above a bottom
        // sheet that MapOptions.padding leaves out.
        final insets =
            padding +
            MediaQuery.paddingOf(context) +
            (MapOptions.maybeOf(context)?.padding ?? EdgeInsets.zero);
        final area = insets.deflateRect(Offset.zero & size);
        final placement = pointerPinPlacement(
          area: area,
          target: controller.toScreenLocation(position),
          occluded: controller.isOccluded(position),
          extent: radius * 1.5,
        );
        if (placement == null) return const SizedBox.shrink();
        final (center, angle) = placement;

        return Stack(
          children: [
            Positioned(
              left: center.dx - radius * 1.5,
              top: center.dy - radius * 1.5,
              child: MapTapTarget(
                label: label,
                onPressed:
                    onPressed ??
                    () => controller.animateCamera(
                      CameraUpdate.position(center: position),
                      animation: animation,
                    ),
                child: SizedBox.square(
                  dimension: radius * 3,
                  child: CustomPaint(
                    painter: _PinPainter(
                      radius: radius,
                      angle: angle,
                      color: backgroundColor,
                    ),
                    child: Center(
                      child: SizedBox.square(
                        dimension: radius * 2,
                        child: Center(
                          child:
                              child ??
                              Container(
                                width: radius * .6,
                                height: radius * .6,
                                decoration: BoxDecoration(
                                  color: iconColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Where a pin goes that points from the middle of [area] towards
/// [target], a screen location, and the angle it points in, in radians
/// clockwise from the right; null while [target] lies in [area] and is not
/// [occluded]. The pin, [extent] from its center to its tip, stays inside
/// [area].
@visibleForTesting
(Offset, double)? pointerPinPlacement({
  required Rect area,
  required Offset target,
  required bool occluded,
  required double extent,
}) {
  if (area.isEmpty) return null;
  final visible = target.isFinite && area.contains(target);
  if (visible && !occluded) return null;

  final inner = area.deflate(min(extent, area.shortestSide / 2));
  final from = inner.center;
  // Without a screen location, such as behind the camera, the pin points
  // down.
  final direction = target.isFinite ? target - from : const Offset(0, 1);
  if (direction.distanceSquared == 0) {
    // The target lies right behind the middle of a globe.
    return (Offset(from.dx, inner.bottom), pi / 2);
  }
  // How far along the direction the edge of the inner rectangle is.
  final scaleX = direction.dx == 0
      ? double.infinity
      : inner.width / 2 / direction.dx.abs();
  final scaleY = direction.dy == 0
      ? double.infinity
      : inner.height / 2 / direction.dy.abs();
  final scale = min(scaleX, scaleY);
  return (from + direction * scale, direction.direction);
}

/// The pin: a circle with a tip at [angle].
class _PinPainter extends CustomPainter {
  _PinPainter({required this.radius, required this.angle, required this.color});

  final double radius;
  final double angle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    // The tip, half the radius beyond the circle, and the points where its
    // sides touch the circle.
    final tip = radius * 1.5;
    final touch = acos(radius / tip);
    Offset at(double distance, double a) =>
        center + Offset.fromDirection(angle + a, distance);
    final path = Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
      Path()
        ..addPolygon([at(radius, -touch), at(tip, 0), at(radius, touch)], true),
    );
    canvas
      ..drawShadow(path, const Color(0xFF000000), 2, false)
      ..drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PinPainter oldDelegate) =>
      radius != oldDelegate.radius ||
      angle != oldDelegate.angle ||
      color != oldDelegate.color;
}
