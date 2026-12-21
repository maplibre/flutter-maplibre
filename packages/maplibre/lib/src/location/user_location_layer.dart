import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre/src/location/user_location_puck.dart';
import 'package:maplibre/src/location/user_location_style_layers.dart';

/// Shows the user location on the [MapLibreMap] by using it in
/// [MapLibreMap.children], and moves the camera with it while [tracking].
/// It is a [MapChild] of the map.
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
/// The heading comes from the course of the locations or from a compass in
/// [headings], see [headingSource]. The location glides from one position
/// and heading to the next over [animationDuration].
///
/// {@category Location}
class UserLocationLayer extends StatefulWidget {
  /// Creates a layer that shows the latest of [locations].
  const UserLocationLayer({
    required this.locations,
    this.headings,
    this.headingSource = UserHeadingSource.automatic,
    this.animationDuration = const Duration(milliseconds: 500),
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

  /// The compass headings of the device, or null for none. The layer shows
  /// the latest one, as [headingSource] picks.
  final Stream<UserHeading>? headings;

  /// Which heading the cone shows and
  /// [UserLocationTracking.positionAndHeading] turns the camera to: the
  /// course of the [locations], the compass of [headings], or by default the
  /// course while the user moves and the compass while the user stands
  /// still.
  final UserHeadingSource headingSource;

  /// How long the location takes to glide to a new position, accuracy and
  /// heading, or [Duration.zero] to jump. While tracking, the camera moves
  /// with it in each frame. The glide is much shorter while the platform
  /// asks to reduce animations.
  final Duration animationDuration;

  /// How the camera moves with the user location.
  final UserLocationTracking tracking;

  /// Called when the tracking changes because the user moved the map.
  final ValueChanged<UserLocationTracking>? onTrackingChanged;

  /// The zoom the camera moves to when the tracking starts, or null to keep
  /// the zoom.
  final double? trackingZoom;

  /// How long the camera takes to fly to the location when the tracking
  /// starts or its alignment changes, and to follow a new location while
  /// [animationDuration] is zero.
  final Duration trackingDuration;

  /// Where in the visible area of the map the location stays while
  /// tracking, or null to keep the [CameraPosition.focus] of the app.
  ///
  /// [Alignment.center] is the middle of the area inside
  /// [MapOptions.padding] and [Alignment.bottomCenter] the middle of its
  /// bottom edge, so `Alignment(0, 0.5)` keeps the location halfway between
  /// them and shows more of the map ahead of it, as navigation apps do. The
  /// layer sets the [CameraPosition.focus] to it, so a pitched map tilts
  /// around the location. The focus stays when the tracking stops, and goes
  /// back to the one from before the first alignment when the alignment
  /// becomes null.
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

class _UserLocationLayerState extends State<UserLocationLayer>
    with TickerProviderStateMixin {
  StreamSubscription<UserLocation>? _subscription;
  StreamSubscription<UserHeading>? _headingSubscription;

  /// The latest location of the stream.
  UserLocation? _location;

  /// The latest compass heading of the stream.
  UserHeading? _compass;

  /// The location as the layer shows it, which glides towards [_to].
  UserLocation? _shown;

  /// Where the glide of the position and accuracy to [_to] started, or null
  /// after a jump.
  UserLocation? _from;

  /// Where the glide of the heading to the one of [_to] started, or null
  /// after a jump.
  double? _headingFrom;

  /// The location the glide ends at, with the heading of
  /// [UserLocationLayer.headingSource].
  UserLocation? _to;

  /// The accuracy of the heading of [_to] in degrees, or null if unknown.
  double? _headingAccuracy;

  /// The glide of the position and accuracy, and the one of the heading,
  /// so that compass readings don't hold back the position.
  late final AnimationController _positionGlide = AnimationController(
    vsync: this,
    duration: widget.animationDuration,
  )..addListener(_onGlide);
  late final AnimationController _headingGlide = AnimationController(
    vsync: this,
    duration: widget.animationDuration,
  )..addListener(_onGlide);

  late UserLocationTracking _tracking = widget.tracking;

  /// Whether the camera has moved to the location since the tracking
  /// started, so [UserLocationLayer.trackingZoom] applies only once.
  var _tracked = false;

  /// Whether the camera flies to the location, which the moves of each
  /// frame of the glide wait for.
  var _flying = false;

  /// Counts the flies, so that only the latest one clears [_flying].
  var _flies = 0;

  /// The [CameraPosition.focus] that the tracking keeps the location at, or
  /// null for the one of the app.
  Alignment? _focus;

  /// The [CameraPosition.focus] from before the layer set one for
  /// [UserLocationLayer.trackingAlignment], which it restores once the
  /// alignment is null again.
  Alignment? _appFocus;

  /// The PNGs of the heading cone, by color and width, the most recently
  /// used last.
  static final _headingImages = <(Color, double), Future<Uint8List>>{};

  /// How many cones [_headingImages] keeps.
  static const _maxHeadingImages = 16;

  /// The heading cone in the color of [UserLocationLayer.style], once it is
  /// drawn. It stays while a cone of another width is drawn.
  Uint8List? _headingImage;
  (Color, double)? _headingKey;

  /// The layers that show the location, which change only with the location,
  /// the widget and the heading image, so that a rebuild of the parent hands
  /// the map child the same layers.
  List<Layer> _layers = const [];

  @override
  void initState() {
    super.initState();
    _loadHeadingImage();
    _subscribe();
    _subscribeHeadings();
  }

  @override
  void didUpdateWidget(UserLocationLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _positionGlide.duration = widget.animationDuration;
    _headingGlide.duration = widget.animationDuration;
    if (widget.locations != oldWidget.locations) {
      unawaited(_subscription?.cancel());
      _subscribe();
    }
    if (widget.headings != oldWidget.headings) {
      unawaited(_headingSubscription?.cancel());
      _compass = null;
      _subscribeHeadings();
    }
    if (widget.headingSource != oldWidget.headingSource ||
        widget.headings != oldWidget.headings) {
      _retarget(follow: false);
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
    unawaited(_headingSubscription?.cancel());
    _positionGlide.dispose();
    _headingGlide.dispose();
    super.dispose();
  }

  void _subscribe() {
    _subscription = widget.locations.listen((location) {
      if (!mounted) return;
      _location = location;
      _retarget();
    });
  }

  void _subscribeHeadings() {
    _headingSubscription = widget.headings?.listen((heading) {
      if (!mounted) return;
      _compass = heading;
      _retarget();
    });
  }

  /// The location to show: the latest location with the heading of
  /// [UserLocationLayer.headingSource], and the accuracy of that heading.
  (UserLocation, double?)? get _target {
    final location = _location;
    if (location == null) return null;
    final compass = _compass;
    final course = location.heading;
    final (heading, accuracy) = switch (widget.headingSource) {
      UserHeadingSource.course => (course, null),
      UserHeadingSource.compass => (compass?.heading, compass?.accuracy),
      UserHeadingSource.automatic when course != null => (course, null),
      UserHeadingSource.automatic => (compass?.heading, compass?.accuracy),
    };
    return (
      UserLocation(
        position: location.position,
        accuracy: location.accuracy,
        heading: heading,
        timestamp: location.timestamp,
      ),
      accuracy,
    );
  }

  /// Shows the latest location and heading if they changed: glides to
  /// them, or jumps without a [UserLocationLayer.animationDuration] or a
  /// location shown before. A jump to a new position [follow]s it with the
  /// camera, and a jump to a new heading turns the camera while it tracks
  /// the heading.
  void _retarget({bool follow = true}) {
    final (target, accuracy) = _target ?? (null, null);
    if (target == null) return;
    if (accuracy != _headingAccuracy) {
      _headingAccuracy = accuracy;
      _loadHeadingImage();
    }
    final last = _to;
    _to = target;
    final moved =
        last == null ||
        target.position != last.position ||
        target.accuracy != last.accuracy;
    final turned = last == null || target.heading != last.heading;
    if (!moved && !turned) return;
    final shown = _shown;
    if (shown == null || widget.animationDuration == Duration.zero) {
      _positionGlide.stop();
      _headingGlide.stop();
      _from = null;
      _headingFrom = null;
      _show(target);
      if (moved && follow) {
        _follow();
      } else if (turned &&
          _tracking == UserLocationTracking.positionAndHeading) {
        _moveCamera();
      }
      return;
    }
    if (moved) {
      _from = shown;
      _positionGlide.forward(from: 0);
    }
    if (turned) {
      _headingFrom = shown.heading;
      _headingGlide.forward(from: 0);
    }
  }

  void _onGlide() {
    final to = _to;
    if (to == null) return;
    final from = _from;
    final position = from == null
        ? to
        : lerpUserLocation(from, to, _positionGlide.value);
    final last = _shown;
    _show(
      UserLocation(
        position: position.position,
        accuracy: position.accuracy,
        heading: lerpHeading(_headingFrom, to.heading, _headingGlide.value),
        timestamp: to.timestamp,
      ),
    );
    // A heading moves the camera only while it tracks the heading.
    if (last?.position != position.position ||
        _tracking == UserLocationTracking.positionAndHeading) {
      _moveCamera();
    }
  }

  void _show(UserLocation location) => setState(() {
    _shown = location;
    _updateLayers();
  });

  /// The bearing of the camera that tracks [location].
  double? _bearingOf(UserLocation location) => switch (_tracking) {
    UserLocationTracking.positionAndHeading => location.heading,
    UserLocationTracking.positionNorthUp => 0,
    _ => null,
  };

  /// Flies the camera to the latest location while tracking.
  void _follow() {
    final location = _to;
    final controller = MapController.maybeOf(context);
    if (location == null ||
        controller == null ||
        _tracking == UserLocationTracking.none) {
      return;
    }
    final zoom = _tracked ? null : widget.trackingZoom;
    _tracked = true;
    var focus = widget.trackingAlignment;
    if (focus != null) {
      _appFocus ??= controller.getCamera().focus;
    } else {
      focus = _appFocus;
      _appFocus = null;
    }
    _focus = focus;
    final update = CameraUpdate.position(
      center: location.position,
      zoom: zoom,
      bearing: _bearingOf(location),
      focus: focus,
    );
    final fly = ++_flies;
    _flying = true;
    unawaited(
      controller
          .animateCamera(
            update,
            animation: CameraAnimation.fly(duration: widget.trackingDuration),
          )
          .whenComplete(() {
            // A newer fly cancelled this one and still runs.
            if (fly != _flies || !mounted) return;
            _flying = false;
            // Catches up with a glide that moved on during the fly, or
            // ended in it.
            if (_shown?.position != location.position ||
                _bearingOf(_shown!) != _bearingOf(location)) {
              _moveCamera();
            }
          }),
    );
  }

  /// Moves the camera to the gliding location in each frame while tracking.
  void _moveCamera() {
    final location = _shown;
    final controller = MapController.maybeOf(context);
    if (location == null ||
        controller == null ||
        _tracking == UserLocationTracking.none ||
        !_tracked ||
        _flying) {
      return;
    }
    unawaited(
      controller.moveCamera(
        CameraUpdate.position(
          center: location.position,
          bearing: _bearingOf(location),
          focus: _focus,
        ),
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

  /// Draws the heading cone in the color of [UserLocationLayer.style] and
  /// the width of the heading accuracy, once per color and width.
  void _loadHeadingImage() {
    final style = widget.style;
    if (!style.showHeading) return;
    final key = (style.color, headingSweep(_headingAccuracy));
    if (_headingKey == key) return;
    _headingKey = key;
    // Reinserting the key makes it the most recently used.
    final image =
        _headingImages.remove(key) ?? drawHeadingImage(key.$1, sweep: key.$2);
    _headingImages[key] = image;
    while (_headingImages.length > _maxHeadingImages) {
      _headingImages.remove(_headingImages.keys.first);
    }
    unawaited(
      image.then(
        (bytes) {
          if (mounted && _headingKey == key) {
            setState(() {
              _headingImage = bytes;
              _updateLayers();
            });
          }
        },
        onError: (Object error, StackTrace stack) {
          // A later layer of this cone draws it again.
          if (identical(_headingImages[key], image)) {
            _headingImages.remove(key);
          }
          if (mounted && _headingKey == key) _headingKey = null;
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
    final location = _shown;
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

  @override
  Widget build(BuildContext context) =>
      MapChild(onCameraMoveStart: _onCameraMoveStart, layers: _layers);
}
