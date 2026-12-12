import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre/src/location/user_location_style_layers.dart';

/// Shows the user location on the [MapLibreMap] by using it in
/// [MapLibreMap.children], and moves the camera with it while [tracking].
/// It is a [MapPlugin] of the map.
///
/// The layer takes its locations from a stream, so it works the same on
/// every platform and with any location source. It asks for no permission;
/// use a package such as `permission_handler` or `geolocator` for that, and
/// `maplibre_geolocator` to turn `geolocator` positions into locations.
///
/// A gesture that moves the map, such as a drag, a pinch or a scroll wheel
/// zoom, stops the tracking and reports [UserLocationTracking.none] to
/// [onTrackingChanged]. [trackingAlignment] keeps the location away from
/// the center of the map while tracking, for example low on the screen for
/// navigation.
///
/// The location shows as a dot, a circle of its accuracy and a cone of its
/// heading, which [style] changes. They are style layers of the map, so the
/// map draws them in the same frame as everything else, and the accuracy and
/// the heading lie flat on a tilted map. [anchor] places them among the
/// layers of the style, for example below its labels.
///
/// {@category Location}
class UserLocationLayer extends StatefulWidget {
  /// Creates a layer that shows the latest of [locations].
  const UserLocationLayer({
    required this.locations,
    this.tracking = UserLocationTracking.none,
    this.onTrackingChanged,
    this.trackingZoom,
    this.trackingDuration = const Duration(milliseconds: 500),
    this.trackingAlignment,
    this.style = const UserLocationStyle(),
    this.anchor = const LayerAnchor.top(),
    this.onClick,
    super.key,
  });

  /// The locations of the user. The layer shows the latest one.
  final Stream<UserLocation> locations;

  /// How the camera moves with the user location.
  final UserLocationTracking tracking;

  /// Called when the tracking changes because the user moved the map.
  final ValueChanged<UserLocationTracking>? onTrackingChanged;

  /// The zoom the camera moves to when the tracking starts, or null to keep
  /// the zoom.
  final double? trackingZoom;

  /// How long the camera takes to follow a new location.
  final Duration trackingDuration;

  /// Where on the map the location stays while tracking, or null to center
  /// it in the [CameraPosition.padding] of the app.
  ///
  /// [Alignment.center] is the center of the map and [Alignment.bottomCenter]
  /// the middle of its bottom edge, so `Alignment(0, 0.5)` keeps the location
  /// halfway between them and shows more of the map ahead of it, as
  /// navigation apps do. The layer sets the [CameraPosition.padding] for it,
  /// which also moves the horizon of a pitched map, so the map tilts around
  /// the location. The padding stays when the tracking stops, and goes back
  /// to the one from before the first alignment when the alignment becomes
  /// null.
  ///
  /// The alignment is within the whole map, so put the layer straight into
  /// [MapLibreMap.children], not into a widget such as [Positioned] or
  /// [SafeArea] that makes it smaller.
  final Alignment? trackingAlignment;

  /// How the location is drawn.
  final UserLocationStyle style;

  /// Where the layers of the location go among the layers of the style, on
  /// top of them by default, see [Layer.anchor].
  final LayerAnchor anchor;

  /// Called when the user taps or clicks the location.
  final ValueChanged<UserLocation>? onClick;

  @override
  State<UserLocationLayer> createState() => _UserLocationLayerState();
}

class _UserLocationLayerState extends State<UserLocationLayer> {
  StreamSubscription<UserLocation>? _subscription;
  UserLocation? _location;
  late UserLocationTracking _tracking = widget.tracking;

  /// Whether the camera has moved to the location since the tracking
  /// started, so [UserLocationLayer.trackingZoom] applies only once.
  var _tracked = false;

  /// The size of the map, once it is laid out, for
  /// [UserLocationLayer.trackingAlignment].
  Size? _mapSize;

  /// The [CameraPosition.padding] from before the layer set one for
  /// [UserLocationLayer.trackingAlignment], which it restores once the
  /// alignment is null again.
  EdgeInsets? _appPadding;

  /// The PNGs of the heading cone, by color, the most recently used last.
  static final _headingImages = <Color, Future<Uint8List>>{};

  /// How many colors [_headingImages] keeps.
  static const _maxHeadingImages = 8;

  /// The heading cone in the color of [UserLocationLayer.style], once it is
  /// drawn.
  Uint8List? _headingImage;
  Color? _headingColor;

  /// The layers that show the location, which change only with the location,
  /// the widget and the heading image, so that a rebuild of the parent hands
  /// the plugin the same layers.
  List<Layer> _layers = const [];

  @override
  void initState() {
    super.initState();
    _subscribe();
    _loadHeadingImage();
  }

  @override
  void didUpdateWidget(UserLocationLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.locations != oldWidget.locations) {
      unawaited(_subscription?.cancel());
      _subscribe();
    }
    if (widget.tracking != oldWidget.tracking) {
      _tracking = widget.tracking;
      _tracked = false;
      _follow();
    } else if (widget.trackingAlignment != oldWidget.trackingAlignment) {
      _follow();
    }
    if (widget.style != oldWidget.style ||
        widget.anchor != oldWidget.anchor ||
        (widget.onClick == null) != (oldWidget.onClick == null)) {
      _loadHeadingImage();
      _updateLayers();
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _subscribe() {
    _subscription = widget.locations.listen((location) {
      if (!mounted) return;
      setState(() {
        _location = location;
        _updateLayers();
      });
      _follow();
    });
  }

  /// Moves the camera to the latest location while tracking, in a jump if
  /// [jump] is true.
  void _follow({bool jump = false}) {
    final location = _location;
    final controller = MapController.maybeOf(context);
    if (location == null ||
        controller == null ||
        _tracking == UserLocationTracking.none) {
      return;
    }
    final zoom = _tracked ? null : widget.trackingZoom;
    _tracked = true;
    final alignment = widget.trackingAlignment;
    final size = _mapSize;
    EdgeInsets? padding;
    if (alignment != null && size != null) {
      _appPadding ??= controller.getCamera().padding;
      padding = trackingPadding(alignment, size);
    } else if (alignment == null) {
      padding = _appPadding;
      _appPadding = null;
    }
    final update = CameraUpdate.position(
      center: location.position,
      zoom: zoom,
      bearing: _tracking == UserLocationTracking.positionAndHeading
          ? location.heading
          : null,
      padding: padding,
    );
    unawaited(
      jump
          ? controller.moveCamera(update)
          : controller.animateCamera(
              update,
              animation: CameraAnimation.fly(duration: widget.trackingDuration),
            ),
    );
  }

  /// Stops the tracking when the user moves the map.
  void _onCameraMoveStart(MapEventCameraMoveStart event) {
    if (event.reason != CameraChangeReason.gesture ||
        _tracking == UserLocationTracking.none) {
      return;
    }
    _tracking = UserLocationTracking.none;
    widget.onTrackingChanged?.call(UserLocationTracking.none);
  }

  /// Reports a tap on the location. A method, so that the layers of every
  /// location get the same callback.
  void _onClick(LayerFeatureEvent event) {
    if (_location case final location?) widget.onClick?.call(location);
  }

  /// Draws the heading cone in the color of [UserLocationLayer.style], once
  /// per color.
  void _loadHeadingImage() {
    final style = widget.style;
    if (!style.showHeading) return;
    final color = style.color;
    if (_headingColor == color) return;
    _headingColor = color;
    _headingImage = null;
    // Reinserting the color makes it the most recently used.
    final image = _headingImages.remove(color) ?? drawHeadingImage(color);
    _headingImages[color] = image;
    while (_headingImages.length > _maxHeadingImages) {
      _headingImages.remove(_headingImages.keys.first);
    }
    unawaited(
      image.then(
        (bytes) {
          if (mounted && _headingColor == color) {
            setState(() {
              _headingImage = bytes;
              _updateLayers();
            });
          }
        },
        onError: (Object error, StackTrace stack) {
          // A later layer of this color draws it again.
          if (identical(_headingImages[color], image)) {
            _headingImages.remove(color);
          }
          if (mounted && _headingColor == color) _headingColor = null;
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'maplibre',
              context: ErrorDescription(
                'while drawing the user location heading',
              ),
            ),
          );
        },
      ),
    );
  }

  /// Makes the layers that show the location.
  void _updateLayers() {
    final location = _location;
    _layers = location == null
        ? const []
        : userLocationStyleLayers(
            location: location,
            style: widget.style,
            anchor: widget.anchor,
            onClick: widget.onClick == null ? null : _onClick,
            headingImage: _headingImage,
          );
  }

  /// Follows the location again when the map changes its size, so that it
  /// stays at [UserLocationLayer.trackingAlignment]. It jumps, so that it
  /// stays there while the map keeps resizing, for example while a window
  /// is dragged.
  void _onMapSize(Size size) {
    if (size == _mapSize) return;
    final hadSize = _mapSize != null;
    _mapSize = size;
    if (!hadSize || widget.trackingAlignment == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _follow(jump: true);
    });
  }

  @override
  Widget build(BuildContext context) => MapPlugin(
    onCameraMoveStart: _onCameraMoveStart,
    layers: _layers,
    child: LayoutBuilder(
      builder: (context, constraints) {
        _onMapSize(constraints.biggest);
        return const SizedBox.shrink();
      },
    ),
  );
}

/// The [CameraPosition.padding] that puts the center of the camera at
/// [alignment] on a map of [size].
@visibleForTesting
EdgeInsets trackingPadding(Alignment alignment, Size size) {
  // The padded center lies halfway between the insets: the inset on the far
  // side is twice the distance from the point to the center of the map.
  final dx = alignment.x.clamp(-1.0, 1.0) * size.width;
  final dy = alignment.y.clamp(-1.0, 1.0) * size.height;
  return EdgeInsets.fromLTRB(
    math.max(0, dx),
    math.max(0, dy),
    math.max(0, -dx),
    math.max(0, -dy),
  );
}
