import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Image;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';
import 'package:maplibre_platform_interface/src/widget/inherited_model.dart';

/// The [StyleController] can be used to manipulate the style of
/// a [MapLibreMap]. It can be accessed via [MapController.style], and in
/// [MapLibreMap.children] via [StyleController.of].
///
/// It notifies its listeners when its [layers] or [sources] notify theirs,
/// and when its [attributions] change. A newly loaded style is a new
/// [StyleController].
///
/// {@category Basic}
abstract class StyleController implements Listenable {
  /// Abstract base constructor for implementations.
  StyleController();

  /// The [StyleController] of the closest [MapLibreMap] around [context],
  /// or null if there is none or its style hasn't loaded yet.
  ///
  /// The widget of [context] rebuilds when a new style loads, when layers
  /// or sources are added, removed or moved, and when the attributions
  /// change. It doesn't rebuild when the properties of a layer or the data
  /// of a source change, nor when the camera moves.
  static StyleController? maybeOf(BuildContext context) =>
      MapLibreInheritedModel.maybeStyleOf(context);

  /// Like [maybeOf], but throws a [StateError] if there is no map or its
  /// style hasn't loaded yet.
  static StyleController of(BuildContext context) =>
      maybeOf(context) ??
      (throw StateError('Unable to find a loaded StyleController'));

  final ValueNotifier<int> _attributionsChanged = ValueNotifier(0);

  @override
  void addListener(VoidCallback listener) {
    layers.addListener(listener);
    sources.addListener(listener);
    _attributionsChanged.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    layers.removeListener(listener);
    sources.removeListener(listener);
    _attributionsChanged.removeListener(listener);
  }

  /// Notifies the listeners that [attributions] changed. Platforms call it.
  @protected
  void notifyAttributionsChanged() => _attributionsChanged.value++;

  /// The layers of the style, from bottom to top. Get, add, move and remove
  /// them here, and change their properties on the [StyleLayer] objects.
  StyleLayers get layers;

  /// The sources of the style. Get, add, update and remove them here.
  StyleSources get sources;

  /// The light of the style, which shades the sides of
  /// [FillExtrusionStyleLayer] features. Change it through its setters.
  ///
  /// ```dart
  /// style.light
  ///   ..anchor = const .literal(.map)
  ///   ..intensity = const .literal(0.8);
  /// ```
  StyleLight get light;

  /// The sky of the style: the sky and horizon above a pitched map, the fog
  /// over [terrain] and the atmosphere around the globe. Change it through
  /// its setters.
  ///
  /// ```dart
  /// style.sky
  ///   ..skyColor = const .literal(Color(0xFF199EF3))
  ///   ..horizonColor = const .literal(Color(0xFFFFFFFF));
  /// ```
  StyleSky get sky;

  /// The global state of the style: the defaults of the style's `state`,
  /// overridden by [MapOptions.globalState]. Layers read it with
  /// [Expression.globalState].
  ///
  /// It is read only. Change [MapOptions.globalState] to change it.
  StyleGlobalState get globalState;

  /// The default transition of the style, which paint properties without a
  /// transition of their own, such as [FillStyleLayer.colorTransition], use
  /// when they change.
  ///
  /// It starts as the style's `transition`, 300 milliseconds without a delay
  /// unless the style sets one. Setting it reaches the map without waiting
  /// and applies to the changes made after it. A newly loaded style has its
  /// own.
  ///
  /// Labels also fade over its duration as they are placed, as
  /// [setPlacementTransitions] describes.
  StyleTransition get transition;

  set transition(StyleTransition value);

  /// Runs [updates], whose changes to the style show in one frame.
  ///
  /// [updates] runs at once and must be synchronous: changes made after an
  /// `await` in it are not part of the batch. If it throws, the batch still
  /// ends and the error is rethrown at once. The future completes when the
  /// map has made every change of the batch. That is the way to wait for
  /// changes that don't return a future, such as the setters of a
  /// [StyleLayer]:
  ///
  /// ```dart
  /// final roads = style.layers.get<LineStyleLayer>('roads')!;
  /// await style.batch(() {
  ///   roads.color = const .literal(Color(0xFFFF0000));
  ///   roads.width = const .literal(4);
  /// });
  /// ```
  ///
  /// A change of the batch that the map rejects goes to [MapLibreLog], and
  /// the others still apply.
  Future<void> batch(void Function() updates);

  /// Switch label placement transitions on or off.
  ///
  /// On, a symbol fades in or out as its collisions with other symbols
  /// change: over the style's transition duration, 300 ms unless the style
  /// sets one. Off, a symbol shows or hides
  /// at once: one added over others displaces them on the frame it first
  /// appears, and they return on the frame it is gone. They are on by
  /// default, and on again in every newly loaded style.
  Future<void> setPlacementTransitions({required bool enabled});

  /// The attributions of the sources in the map style.
  ///
  /// The list follows the sources of the style. A source that loads its
  /// attribution from a TileJSON adds it once the TileJSON has loaded.
  List<String> get attributions;

  /// Add an image to the map.
  ///
  /// [pixelRatio] is the number of image pixels per logical pixel. An image
  /// that is N pixels wide shows N / [pixelRatio] logical pixels wide at an
  /// icon size of 1, on every platform and screen. Pass 2 for an image made
  /// for screens with a device pixel ratio of 2.
  ///
  /// [options] make it an SDF image or one that fits the text of a symbol.
  Future<void> addImage(
    String id,
    Uint8List bytes, {
    double pixelRatio = 1,
    StyleImageOptions options = const StyleImageOptions(),
  });

  /// Add multiple images to the map where the key is the image ID and the
  /// value is the image bytes. See [addImage] for [pixelRatio] and
  /// [options].
  Future<void> addImages(
    Map<String, Uint8List> images, {
    double pixelRatio = 1,
    StyleImageOptions options = const StyleImageOptions(),
  }) => Future.wait(
    images.entries.map(
      (e) => addImage(e.key, e.value, pixelRatio: pixelRatio, options: options),
    ),
  );

  /// Add a [dart:ui Image](Image) to the map. See [addImage] for
  /// [pixelRatio] and [options].
  ///
  /// The pixels of [image] go to the map as they are, without an encoding to
  /// PNG. The caller keeps [image] and disposes it.
  Future<void> addImageFromUiImage({
    required String id,
    required Image image,
    double pixelRatio = 1,
    StyleImageOptions options = const StyleImageOptions(),
  });

  /// Load an image from the Flutter assets to the map by its [asset] path.
  /// See [addImage] for [pixelRatio] and [options].
  Future<void> addImageFromAssets({
    required String id,
    required String asset,
    double pixelRatio = 1,
    StyleImageOptions options = const StyleImageOptions(),
  }) async {
    final byteData = await rootBundle.load(asset);
    final bytes = Uint8List.sublistView(byteData);
    await addImage(id, bytes, pixelRatio: pixelRatio, options: options);
  }

  /// Create an image from a [Canvas] and add it to the map with the given [id].
  ///
  /// The [painter] function receives a [Canvas] to draw on, in logical
  /// pixels.
  ///
  /// The [width] and [height] define the size of the image in logical
  /// pixels, which it has on the map at an icon size of 1. The image is
  /// rendered at the device pixel ratio, so that it stays sharp.
  ///
  /// The positions of [options] are logical pixels too.
  Future<void> addImageFromCanvas({
    required String id,
    required void Function(Canvas canvas) painter,
    required double width,
    required double height,
    StyleImageOptions options = const StyleImageOptions(),
  }) async {
    final pixelRatio = PlatformDispatcher.instance.views.first.devicePixelRatio;
    final pictureRecorder = PictureRecorder();
    final canvas = Canvas(pictureRecorder)..scale(pixelRatio);
    painter(canvas);
    final picture = pictureRecorder.endRecording();
    final image = await picture.toImage(
      (width * pixelRatio).ceil(),
      (height * pixelRatio).ceil(),
    );
    picture.dispose();
    try {
      await addImageFromUiImage(
        id: id,
        image: image,
        pixelRatio: pixelRatio,
        options: options.scaled(pixelRatio),
      );
    } finally {
      image.dispose();
    }
  }

  /// Create an image from [IconData] and add it to the map with the given [id].
  ///
  /// The [size] parameter defines the width and height of the image in
  /// logical pixels, which it has on the map at an icon size of 1.
  ///
  /// The [color] parameter defines the color of the icon. By default, it is
  /// black. Draw an icon in one color and pass `StyleImageOptions(sdf: true)`
  /// as [options] to color it with `icon-color` instead.
  ///
  /// The positions of [options] are logical pixels.
  Future<void> addImageFromIconData({
    required String id,
    required IconData iconData,
    double size = 48,
    Color color = const Color(0xFF000000),
    StyleImageOptions options = const StyleImageOptions(),
  }) async {
    await addImageFromCanvas(
      id: id,
      width: size,
      height: size,
      options: options,
      painter: (canvas) {
        TextPainter(textDirection: TextDirection.ltr)
          ..text = TextSpan(
            text: String.fromCharCode(iconData.codePoint),
            style: TextStyle(
              letterSpacing: 0,
              fontSize: size,
              fontFamily: iconData.fontFamily,
              package: iconData.fontPackage,
              color: color,
            ),
          )
          ..layout()
          ..paint(canvas, Offset.zero);
      },
    );
  }

  /// Create an image from a [Widget] and add it to the map with the given [id].
  ///
  /// The image has the logical size of the [widget], which it has on the map
  /// at an icon size of 1. It is rendered at [imageSize] / [logicalSize],
  /// the device pixel ratio by default, so that it stays sharp.
  ///
  /// The positions of [options] are logical pixels.
  ///
  /// This method is inspired by the
  /// [widget_to_marker](https://pub.dev/packages/widget_to_marker) package.
  Future<void> addImageFromWidget({
    required String id,
    required Widget widget,
    Size? logicalSize,
    Size? imageSize,
    TextDirection textDirection = TextDirection.ltr,
    StyleImageOptions options = const StyleImageOptions(),
  }) async {
    final rb = RepaintBoundary(
      child: MediaQuery(
        data: const MediaQueryData(),
        child: Directionality(textDirection: textDirection, child: widget),
      ),
    );

    final view = PlatformDispatcher.instance.views.first;

    final repaintBoundary = RenderRepaintBoundary();
    logicalSize ??= view.physicalSize / view.devicePixelRatio;
    imageSize ??= view.physicalSize;

    final renderView = RenderView(
      view: view,
      child: RenderPositionedBox(child: repaintBoundary),
      configuration: ViewConfiguration(
        physicalConstraints:
            BoxConstraints.tight(logicalSize) * view.devicePixelRatio,
        logicalConstraints: BoxConstraints.tight(logicalSize),
        devicePixelRatio: view.devicePixelRatio,
      ),
    );

    final pipelineOwner = PipelineOwner();
    final buildOwner = BuildOwner(focusManager: FocusManager());

    pipelineOwner.rootNode = renderView;
    renderView.prepareInitialFrame();

    final rootElement = RenderObjectToWidgetAdapter<RenderBox>(
      container: repaintBoundary,
      child: rb,
    ).attachToRenderTree(buildOwner);

    buildOwner.buildScope(rootElement);
    buildOwner.finalizeTree();

    pipelineOwner.flushLayout();
    pipelineOwner.flushCompositingBits();
    pipelineOwner.flushPaint();

    final pixelRatio = imageSize.width / logicalSize.width;
    final image = await repaintBoundary.toImage(pixelRatio: pixelRatio);
    buildOwner.finalizeTree();
    try {
      await addImageFromUiImage(
        id: id,
        image: image,
        pixelRatio: pixelRatio,
        options: options.scaled(pixelRatio),
      );
    } finally {
      image.dispose();
    }
  }

  /// Removes an image from the map
  Future<void> removeImage(String id);

  /// Whether the style has the image [id], from its sprite or added with
  /// [addImage] and the other `addImage…` methods.
  Future<bool> hasImage(String id);

  /// Reads the image [id] of the style, from its sprite or added with
  /// [addImage] and the other `addImage…` methods, or null if the style has
  /// no such image.
  Future<StyleImage?> getImage(String id);

  /// Replaces the pixels of the image [id] with the encoded image [bytes],
  /// for example the next frame of an animated icon. The image keeps its
  /// pixel ratio and [StyleImageOptions].
  ///
  /// The new image must have the size of the old one. Throws a [StateError]
  /// if the style has no image [id], and an [ArgumentError] if the size
  /// differs. Use [addImage] for a new image or one of another size.
  Future<void> updateImage(String id, Uint8List bytes);

  /// Like [updateImage], but with the pixels of a
  /// [dart:ui Image](Image), which go to the map without an encoding to PNG.
  /// The caller keeps [image] and disposes it.
  Future<void> updateImageFromUiImage({
    required String id,
    required Image image,
  });

  /// Sets the projection of the map, a [MapProjection] or an expression that
  /// changes it with the zoom level.
  ///
  /// ```dart
  /// style.setProjection(const .literal(.globe));
  /// // Vertical perspective when zoomed out, Mercator from zoom level 12.
  /// style.setProjection(.interpolate(.linear(), .zoom(), {
  ///   10: const .literal(.verticalPerspective),
  ///   12: const .literal(.mercator),
  /// }));
  /// ```
  ///
  /// https://maplibre.org/maplibre-style-spec/projection/
  void setProjection(Expression<MapProjection> projection);

  /// Draws the map on 3D terrain of a [RasterDemSource], or flat with null.
  ///
  /// ```dart
  /// await style.sources.add(const RasterDemSource.url(id: 'dem', url: …));
  /// style.setTerrain(const StyleTerrain(sourceId: 'dem', exaggeration: 1.5));
  /// ```
  ///
  /// https://maplibre.org/maplibre-style-spec/terrain/
  void setTerrain(StyleTerrain? terrain);

  /// The 3D terrain of the style: the one that the style JSON defines, until
  /// [setTerrain] changes it. Null when the map draws no terrain.
  StyleTerrain? get terrain;

  /// Detaches the controller from the style it belongs to, and cleans up
  /// resources. Implementations call `super.dispose()` last.
  ///
  /// The controller is already detached before this, from the moment a new
  /// style is set on the map: the map's style commands reach that style from
  /// then on, so a call that would change the map does nothing, and debug
  /// builds warn once per collection. [layers] and [sources] still read the
  /// style on screen until the new one loads, and are empty from here on, as
  /// is [attributions].
  ///
  /// Callers may still hold the controller, for instance an operation
  /// suspended on an await, so an implementation checks again after each
  /// await, before it reaches the map.
  @mustCallSuper
  void dispose() => _attributionsChanged.dispose();
}

/// The 3D terrain of a style, which [StyleController.setTerrain] sets.
///
/// https://maplibre.org/maplibre-style-spec/terrain/
///
/// {@category Basic}
@immutable
final class StyleTerrain {
  /// Creates the terrain of the [RasterDemSource] [sourceId], with its
  /// heights scaled by [exaggeration].
  const StyleTerrain({required this.sourceId, this.exaggeration = 1});

  /// The id of the [RasterDemSource] that the terrain's heights come from.
  final String sourceId;

  /// The factor that the heights are scaled by. Defaults to 1.
  final double exaggeration;

  /// The terrain as style JSON.
  Map<String, Object?> toJson() => {
    'source': sourceId,
    'exaggeration': exaggeration,
  };

  @override
  bool operator ==(Object other) =>
      other is StyleTerrain &&
      sourceId == other.sourceId &&
      exaggeration == other.exaggeration;

  @override
  int get hashCode => Object.hash(sourceId, exaggeration);

  @override
  String toString() =>
      'StyleTerrain(sourceId: $sourceId, exaggeration: $exaggeration)';
}

/// The map projections of the style spec.
///
/// https://maplibre.org/maplibre-style-spec/types/#projectiondefinition
///
/// {@category Basic}
enum MapProjection implements StyleEnum {
  /// The Web Mercator projection.
  mercator('mercator'),

  /// The world as seen from a point in space above the center of the map.
  verticalPerspective('vertical-perspective'),

  /// The globe, which is [verticalPerspective] at low zoom levels and
  /// [mercator] from zoom level 12.
  globe('globe');

  const MapProjection(this.value);

  @override
  final String value;
}

/// How an image that [StyleImageOptions.textFitWidth] or
/// [StyleImageOptions.textFitHeight] stretches fits the text of a symbol.
///
/// {@category Basic}
enum ImageTextFit {
  /// Stretches or shrinks the image to the text.
  stretchOrShrink,

  /// Only stretches the image to the text, never shrinks it.
  stretchOnly,

  /// Stretches the image to the text and the other side by as much, keeping
  /// its aspect ratio.
  proportional,
}

/// How the map draws an image of the style, for `icon-text-fit` and SDF
/// icons. Positions are in pixels of the image, except for the images that
/// [StyleController.addImageFromCanvas], [StyleController.addImageFromIconData]
/// and [StyleController.addImageFromWidget] draw, where they are logical
/// pixels like their size.
///
/// https://maplibre.org/maplibre-gl-js/docs/API/type-aliases/StyleImageMetadata/
///
/// {@category Basic}
@immutable
final class StyleImageOptions {
  /// Creates the options of an image.
  const StyleImageOptions({
    this.sdf = false,
    this.stretchX = const [],
    this.stretchY = const [],
    this.content,
    this.textFitWidth,
    this.textFitHeight,
    this.keepUnused = false,
  });

  /// Whether the image is a signed distance field, whose color
  /// `icon-color` and `icon-halo-color` set.
  final bool sdf;

  /// The ranges of x positions, from left to right, that stretch when the
  /// icon fits the text of a symbol.
  final List<(double, double)> stretchX;

  /// The ranges of y positions, from top to bottom, that stretch when the
  /// icon fits the text of a symbol.
  final List<(double, double)> stretchY;

  /// The part of the image that the text of a symbol fits into.
  final Rect? content;

  /// How the image fits the width of the text.
  final ImageTextFit? textFitWidth;

  /// How the image fits the height of the text.
  final ImageTextFit? textFitHeight;

  /// Whether the map keeps the image while no layer of the style uses it.
  /// Off, the map may remove an image that [MapLibreMap.resolveStyleImage]
  /// added once no layer uses it.
  final bool keepUnused;

  /// These options with every position multiplied by [factor].
  StyleImageOptions scaled(double factor) => factor == 1
      ? this
      : StyleImageOptions(
          sdf: sdf,
          stretchX: [for (final (a, b) in stretchX) (a * factor, b * factor)],
          stretchY: [for (final (a, b) in stretchY) (a * factor, b * factor)],
          content: content == null
              ? null
              : Rect.fromLTRB(
                  content!.left * factor,
                  content!.top * factor,
                  content!.right * factor,
                  content!.bottom * factor,
                ),
          textFitWidth: textFitWidth,
          textFitHeight: textFitHeight,
          keepUnused: keepUnused,
        );

  @override
  bool operator ==(Object other) =>
      other is StyleImageOptions &&
      sdf == other.sdf &&
      listEquals(stretchX, other.stretchX) &&
      listEquals(stretchY, other.stretchY) &&
      content == other.content &&
      textFitWidth == other.textFitWidth &&
      textFitHeight == other.textFitHeight &&
      keepUnused == other.keepUnused;

  @override
  int get hashCode => Object.hash(
    sdf,
    Object.hashAll(stretchX),
    Object.hashAll(stretchY),
    content,
    textFitWidth,
    textFitHeight,
    keepUnused,
  );
}

/// An image of the style, as [StyleController.getImage] reads it.
///
/// {@category Basic}
@immutable
final class StyleImage {
  /// Creates an image of [width] × [height] [pixels].
  const StyleImage({
    required this.width,
    required this.height,
    required this.pixels,
    this.pixelRatio = 1,
    this.options = const StyleImageOptions(),
  });

  /// The width of the image in pixels.
  final int width;

  /// The height of the image in pixels.
  final int height;

  /// The pixels of the image as RGBA bytes without premultiplied alpha, in
  /// rows of [width] * 4 bytes from the top row down.
  final Uint8List pixels;

  /// The number of image pixels per logical pixel, see
  /// [StyleController.addImage].
  final double pixelRatio;

  /// How the map draws the image.
  final StyleImageOptions options;
}

/// Resolves the image [id] that a layer of [style] uses but the style
/// doesn't have, usually by adding it with [StyleController.addImage].
///
/// See [MapLibreMap.resolveStyleImage].
typedef StyleImageResolver = FutureOr<void> Function(
  StyleController style,
  String id,
);
