import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:maplibre/maplibre.dart';

/// How a [UserLocationLayer] draws the user location: a dot, a circle of
/// its accuracy and a cone of its heading, see [UserLocationLayer.style].
///
/// ```dart
/// UserLocationLayer(
///   locations: locations,
///   style: const UserLocationStyle(color: Color(0xFF2E7D32), radius: 10),
/// )
/// ```
///
/// {@category Location}
@immutable
class UserLocationStyle with Diagnosticable {
  /// Creates a style of the user location.
  const UserLocationStyle({
    this.color = const Color(0xFF1A73E8),
    this.radius = 8,
    this.borderColor = const Color(0xFFFFFFFF),
    this.borderWidth = 2,
    this.shadowColor = const Color(0x40000000),
    this.showAccuracy = true,
    this.showHeading = true,
    this.icon,
    this.rotateIcon = true,
  }) : assert(radius > 0, 'radius must be positive'),
       assert(borderWidth >= 0, 'borderWidth must not be negative');

  /// The color of the dot, of its accuracy circle and of its heading.
  final Color color;

  /// The radius of the dot in logical pixels, the same on a tilted map. The
  /// heading scales with it.
  final double radius;

  /// The color of the border around the dot.
  final Color borderColor;

  /// The width of the border around the dot in logical pixels, or 0 for
  /// none.
  final double borderWidth;

  /// The color of the soft shadow around the dot, or null for none.
  final Color? shadowColor;

  /// Whether the accuracy of the location shows as a circle around it.
  final bool showAccuracy;

  /// Whether the heading of the location shows as a cone. The cone is as
  /// wide as the [UserHeading.accuracy] of a compass heading.
  final bool showHeading;

  /// The image that replaces the dot, such as an arrow, or null for the dot.
  ///
  /// While it turns with the heading, see [rotateIcon], it shows the heading
  /// instead of the cone.
  final MarkerIcon? icon;

  /// Whether [icon] turns with the heading of the location. If not, it
  /// stays upright on the screen.
  final bool rotateIcon;

  /// Creates a copy of this style with the given fields replaced.
  ///
  /// A null [icon] or [shadowColor] keeps it. To go back to the dot or to no
  /// shadow, create a new [UserLocationStyle] instead.
  UserLocationStyle copyWith({
    Color? color,
    double? radius,
    Color? borderColor,
    double? borderWidth,
    Color? shadowColor,
    bool? showAccuracy,
    bool? showHeading,
    MarkerIcon? icon,
    bool? rotateIcon,
  }) => UserLocationStyle(
    color: color ?? this.color,
    radius: radius ?? this.radius,
    borderColor: borderColor ?? this.borderColor,
    borderWidth: borderWidth ?? this.borderWidth,
    shadowColor: shadowColor ?? this.shadowColor,
    showAccuracy: showAccuracy ?? this.showAccuracy,
    showHeading: showHeading ?? this.showHeading,
    icon: icon ?? this.icon,
    rotateIcon: rotateIcon ?? this.rotateIcon,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserLocationStyle &&
          color == other.color &&
          radius == other.radius &&
          borderColor == other.borderColor &&
          borderWidth == other.borderWidth &&
          shadowColor == other.shadowColor &&
          showAccuracy == other.showAccuracy &&
          showHeading == other.showHeading &&
          icon == other.icon &&
          rotateIcon == other.rotateIcon;

  @override
  int get hashCode => Object.hash(
    color,
    radius,
    borderColor,
    borderWidth,
    shadowColor,
    showAccuracy,
    showHeading,
    icon,
    rotateIcon,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ColorProperty('color', color))
      ..add(DoubleProperty('radius', radius))
      ..add(ColorProperty('borderColor', borderColor))
      ..add(DoubleProperty('borderWidth', borderWidth))
      ..add(ColorProperty('shadowColor', shadowColor, defaultValue: null))
      ..add(
        FlagProperty(
          'showAccuracy',
          value: showAccuracy,
          ifFalse: 'no accuracy',
        ),
      )
      ..add(
        FlagProperty('showHeading', value: showHeading, ifFalse: 'no heading'),
      )
      ..add(DiagnosticsProperty<MarkerIcon>('icon', icon, defaultValue: null))
      ..add(
        FlagProperty('rotateIcon', value: rotateIcon, ifFalse: 'upright icon'),
      );
  }
}
