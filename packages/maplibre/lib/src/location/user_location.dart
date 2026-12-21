import 'package:flutter/foundation.dart';
import 'package:maplibre/maplibre.dart';

/// A location of the user, as a [UserLocationLayer] shows it.
///
/// Create them from any location source, such as the `geolocator` package,
/// for which `maplibre_geolocator` has an adapter.
///
/// {@category Location}
@immutable
class UserLocation {
  /// Creates a user location at [position].
  const UserLocation({
    required this.position,
    this.accuracy,
    this.heading,
    this.timestamp,
  });

  /// Where the user is.
  final Geographic position;

  /// The radius in meters around [position] that the user is in, or null if
  /// unknown.
  final double? accuracy;

  /// The direction the user moves in (the course), in degrees clockwise
  /// from north, or null if unknown, such as while the user stands still.
  ///
  /// The direction the device points in comes from a compass, see
  /// [UserHeading].
  final double? heading;

  /// When the location was measured.
  final DateTime? timestamp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserLocation &&
          position == other.position &&
          accuracy == other.accuracy &&
          heading == other.heading &&
          timestamp == other.timestamp;

  @override
  int get hashCode => Object.hash(position, accuracy, heading, timestamp);

  @override
  String toString() =>
      'UserLocation(position: $position, accuracy: $accuracy, '
      'heading: $heading, timestamp: $timestamp)';
}

/// The direction the device points in, from its compass, as a
/// [UserLocationLayer] takes it in [UserLocationLayer.headings].
///
/// Create them from any compass source. Unlike [UserLocation.heading], the
/// course, it is known while the user stands still.
///
/// {@category Location}
@immutable
class UserHeading {
  /// Creates a compass heading of [heading] degrees.
  const UserHeading({required this.heading, this.accuracy, this.timestamp});

  /// The direction the device points in, in degrees clockwise from north.
  final double heading;

  /// How far the true heading may be off [heading], in degrees to either
  /// side, or null if unknown.
  final double? accuracy;

  /// When the heading was measured.
  final DateTime? timestamp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserHeading &&
          heading == other.heading &&
          accuracy == other.accuracy &&
          timestamp == other.timestamp;

  @override
  int get hashCode => Object.hash(heading, accuracy, timestamp);

  @override
  String toString() =>
      'UserHeading(heading: $heading, accuracy: $accuracy, '
      'timestamp: $timestamp)';
}

/// Which direction a [UserLocationLayer] shows and turns the camera to,
/// see [UserLocationLayer.headingSource].
///
/// {@category Location}
enum UserHeadingSource {
  /// The course of the locations, [UserLocation.heading].
  course,

  /// The compass of [UserLocationLayer.headings].
  compass,

  /// The course while it is known, as while the user moves, and the compass
  /// otherwise.
  automatic,
}

/// How a [UserLocationLayer] moves the camera with the user location.
///
/// {@category Location}
enum UserLocationTracking {
  /// The camera stays where it is.
  none,

  /// The camera centers on the user location.
  position,

  /// The camera centers on the user location and turns with its heading,
  /// from the [UserLocationLayer.headingSource].
  positionAndHeading,

  /// The camera centers on the user location and turns north up.
  positionNorthUp,
}
