import 'package:flutter/widgets.dart' show Alignment;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// Checks the values of a [CameraUpdate] before they reach the map.
extension CameraUpdateCheckExt on CameraUpdate {
  /// Throws an [ArgumentError] that names the value the map can't take: a
  /// number that isn't finite or a negative fit margin. The map rejects
  /// these too, but checked here first, a rejected update stops nothing that
  /// runs, such as an animation or a fling.
  void check() {
    switch (this) {
      case CameraUpdatePosition(
        :final center,
        :final zoom,
        :final bearing,
        :final pitch,
        :final roll,
        :final focus,
        :final anchor,
        :final fieldOfView,
        :final centerAltitude,
      ):
        center?._check('center');
        zoom?._checkFinite('zoom');
        bearing?._checkFinite('bearing');
        pitch?._checkFinite('pitch');
        roll?._checkFinite('roll');
        focus?._check('focus');
        if (anchor != null && !anchor.isFinite) {
          throw ArgumentError.value(anchor, 'anchor', 'must be finite');
        }
        fieldOfView?._checkFinite('fieldOfView');
        centerAltitude?._checkFinite('centerAltitude');
      case CameraUpdateLookAt(:final target, :final from):
        target._check('target', altitude: true);
        from._check('from', altitude: true);
      case final CameraUpdateFit update:
        final margin = update.margin;
        if (![
          margin.left,
          margin.top,
          margin.right,
          margin.bottom,
        ].every((value) => value.isFinite && value >= 0)) {
          throw ArgumentError.value(
            margin,
            'margin',
            'must be finite and not negative',
          );
        }
        update.focus?._check('focus');
        update.center?._check('center');
        update.bearing?._checkFinite('bearing');
        update.pitch?._checkFinite('pitch');
        update.maxZoom?._checkFinite('maxZoom');
        switch (update) {
          case CameraUpdateBounds(:final bounds):
            bounds._check();
          case CameraUpdatePoints(:final points):
            for (final point in points) {
              point._check('points');
            }
          case CameraUpdateGeometry():
            // The map checks the coordinates of the GeoJSON.
            break;
        }
    }
  }
}

extension on double {
  void _checkFinite(String name) {
    if (!isFinite) throw ArgumentError.value(this, name, 'must be finite');
  }
}

extension on Geographic {
  /// Checks a position the map takes: a finite longitude and latitude, and
  /// with [altitude] a finite altitude. Geographic clamps the latitude to
  /// ±90 itself.
  void _check(String name, {bool altitude = false}) {
    if (!lon.isFinite || !lat.isFinite) {
      throw ArgumentError.value(
        this,
        name,
        'must have a finite longitude and latitude',
      );
    }
    if (altitude && !elev.isFinite) {
      throw ArgumentError.value(this, name, 'must have a finite altitude');
    }
  }
}

extension on Alignment {
  void _check(String name) {
    if (!x.isFinite || !y.isFinite) {
      throw ArgumentError.value(this, name, 'must be finite');
    }
  }
}

extension on GeoBox {
  void _check() {
    if (![west, south, east, north].every((value) => value.isFinite)) {
      throw ArgumentError.value(
        this,
        'bounds',
        'must have finite longitudes and latitudes',
      );
    }
  }
}

/// Checks the values of a [CameraAnimation] before they reach the map.
extension CameraAnimationCheckExt on CameraAnimation {
  /// Throws an [ArgumentError] for a value that the map can't take: a
  /// negative duration, a fly speed that isn't positive and finite, or a
  /// peak zoom that isn't finite. See [CameraUpdateCheckExt.check].
  void check() {
    switch (this) {
      case CameraAnimationEase(:final duration):
        duration._check('duration');
      case CameraAnimationFly(
        :final duration,
        :final speed,
        :final peakZoom,
        :final maxDuration,
      ):
        duration?._check('duration');
        maxDuration?._check('maxDuration');
        if (duration == null && !(speed.isFinite && speed > 0)) {
          throw ArgumentError.value(
            speed,
            'speed',
            'must be positive and finite',
          );
        }
        peakZoom?._checkFinite('peakZoom');
    }
  }
}

extension on Duration {
  void _check(String name) {
    if (isNegative) {
      throw ArgumentError.value(this, name, 'must not be negative');
    }
  }
}
