import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
import 'package:maplibre_web/src/loader.dart';
import 'package:maplibre_web/src/logging.dart';
import 'package:maplibre_web/src/mln/runtime.dart';
import 'package:web/web.dart' as web;

/// Renders one MapLibre map into a canvas that an `HtmlElementView` shows.
///
/// The session renders on the runtime's core worker into the canvas, which
/// the browser composites with Flutter's own canvas. The renderer drives the
/// session as on the other platforms: it demands a frame, takes each rendered
/// one, and demands the next.
final class MapRenderer {
  MapRenderer._(
    this._runtime,
    this._map,
    this._session,
    this.viewType,
    this._canvas,
    this._extent,
  );

  final web.HTMLCanvasElement _canvas;

  static var _nextViewId = 0;

  final RuntimeHandle _runtime;
  final MapHandle _map;
  final RenderSessionHandle _session;

  /// The platform view type of the map's canvas, for an `HtmlElementView`.
  final String viewType;

  var _nextToken = 1;
  int? _pendingToken;
  var _disposed = false;
  LogicalExtent _extent;
  LogicalExtent? _pendingExtent;
  var _resizing = false;

  /// The map, for camera, style, and projection calls.
  MapHandle get map => _map;

  /// The session, for queries of its latest frame.
  RenderSessionHandle? get session => _disposed ? null : _session;

  /// Queries the features rendered at [geometry], in logical pixels.
  Future<List<RenderedFeature>> queryRenderedFeatures(
    RenderedQueryGeometry geometry, {
    List<String>? layerIds,
    Object? filter,
  }) => _session.queryRenderedFeatures(
    geometry,
    options: layerIds == null && filter == null
        ? null
        : RenderedFeatureQueryOptions(layerIds: layerIds, filter: filter),
  );

  /// Queries the features that the source [sourceId] loaded for rendering.
  Future<List<SourceFeature>> querySourceFeatures(
    String sourceId, {
    List<String>? sourceLayerIds,
    Object? filter,
  }) => _session.querySourceFeatures(
    sourceId,
    options: sourceLayerIds == null && filter == null
        ? null
        : SourceFeatureQueryOptions(
            sourceLayerIds: sourceLayerIds,
            filter: filter,
          ),
  );

  /// Asks the session [query].
  Future<T?> querySession<T>(
    Future<T> Function(RenderSessionHandle session) query,
  ) async => _disposed ? null : query(_session);

  /// Whether the renderer was disposed.
  bool get disposed => _disposed;

  /// The current logical extent of the map.
  LogicalExtent get extent => _pendingExtent ?? _extent;

  /// Receives every runtime event the map queues.
  void Function(RuntimeEvent event)? onEvent;

  /// Receives the projection and render result of each frame once the
  /// canvas shows it. The receiver owns the projection.
  void Function(MapProjectionHandle projection, RenderFrameResult frame)?
  onFrameShown;

  /// Creates a renderer of [extent] whose map queues the events of
  /// [eventMask]. [setUp] submits the map's first commands, such as its
  /// camera and style, before the session renders its first frame.
  static Future<MapRenderer> create({
    required LogicalExtent extent,
    required bool localIdeographs,
    RuntimeEventFlag? eventMask,
    bool fastPforEnabled = false,
    Future<void> Function(MapHandle map)? setUp,
    void Function(RuntimeEvent event)? onEvent,
    void Function(MapProjectionHandle projection, RenderFrameResult frame)?
    onFrameShown,
  }) async {
    await loadNativeFfi();
    listenToLog();
    MapRenderer? renderer;
    final early = <RuntimeEvent>[];
    RuntimeHandle? runtime;
    MapHandle? map;
    final RenderSessionHandle session;
    final canvas = web.HTMLCanvasElement()
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.display = 'block'
      ..style.touchAction = 'none'
      // Flutter hit-tests every pointer and recognizes the gestures.
      ..style.pointerEvents = 'none';
    final viewType = 'maplibre-native-ffi-${_nextViewId++}';
    ui_web.platformViewRegistry.registerViewFactory(viewType, (_) => canvas);
    try {
      runtime = createRuntime();
      await runtime.setEventHandler(
        RuntimeEventHandler(
          callback: (events) => renderer?._started ?? false
              ? renderer!._onEvents(events)
              : early.addAll(events),
        ),
      );
      map = runtime.createMap(
        MapOptions(
          initialExtent: extent,
          eventMask: eventMask,
          localIdeographsEnabled: localIdeographs,
        ),
      );
      await Future.wait([map.ready, ?setUp?.call(map)]);
      final handle = webObjectOf(canvas);
      try {
        session = map.attach(
          RenderTarget.webCanvas(
            WebCanvasTarget(
              logicalSize: LogicalSize(
                width: extent.width,
                height: extent.height,
              ),
              canvas: handle.pointer.address,
            ),
          ),
          RenderSessionAttachOptions(
            driver: RenderDriverKind.coreWorker,
            frameWake: Wake(callback: () => renderer?._drainFrames()),
          ),
        );
      } finally {
        handle.close();
      }
      await session.ready;
    } on Object {
      await map?.release();
      await runtime?.release();
      rethrow;
    }
    return renderer =
        MapRenderer._(runtime, map, session, viewType, canvas, extent)
          ..onEvent = onEvent
          ..onFrameShown = onFrameShown
          .._early = early
          ..demandFrame();
  }

  var _started = false;
  List<RuntimeEvent> _early = const [];

  /// Delivers the events that arrived before the renderer existed to
  /// [onEvent], and from then on every event as it arrives.
  void start() {
    if (_started) return;
    _started = true;
    final early = _early;
    _early = const [];
    _onEvents(early);
  }

  /// Resizes the map and its canvas. Resizes that arrive while one is in
  /// flight collapse into the latest.
  void resize(LogicalExtent extent) {
    if (extent == (_pendingExtent ?? _extent)) return;
    _pendingExtent = extent;
    if (_resizing) return;
    unawaited(_applyResizes());
  }

  Future<void> _applyResizes() async {
    _resizing = true;
    try {
      while (_pendingExtent != null && !_disposed) {
        final extent = _pendingExtent!;
        _pendingExtent = null;
        _extent = extent;
        await _session.resize(extent);
      }
    } on Object catch (error) {
      debugPrint('maplibre_web: resize failed: $error');
    } finally {
      _resizing = false;
    }
  }

  /// Whether the renderer stops demanding frames; the canvas keeps the last
  /// frame.
  bool get paused => _paused;
  var _paused = false;
  set paused(bool paused) {
    if (paused == _paused) return;
    _paused = paused;
    if (!paused) demandFrame();
  }

  /// The browser stops the page's animation frames while it is hidden, so
  /// the map needs no sleep of its own.
  void setAsleep({required bool asleep}) {}

  /// Tells the renderer that the style's transition options change; only the
  /// native renderer, which sleeps, needs it.
  void transitionOptionsSet() {}

  /// Arms a demand that renders the map's next update, and waits for one
  /// when there is none yet.
  void demandFrame() {
    if (_disposed || _paused || _pendingToken != null) return;
    final token = _nextToken++;
    _pendingToken = token;
    _session.demandFrame(
      FrameDemand(flags: FrameDemandFlag.waitForUpdate, token: token),
    );
  }

  void _drainFrames() {
    if (_disposed) return;
    RenderFrameResult? result;
    for (final candidate in _session.drainFrameResults()) {
      if (candidate.token == _pendingToken) result = candidate;
    }
    if (result == null) return;
    _pendingToken = null;
    if (result.disposition == RenderResult.rendered) {
      _showFrame(result);
      demandFrame();
    } else if (result.disposition == RenderResult.targetNotReady) {
      Timer(const Duration(milliseconds: 16), demandFrame);
    } else {
      demandFrame();
    }
  }

  void _showFrame(RenderFrameResult frame) {
    final onFrameShown = this.onFrameShown;
    if (_disposed || onFrameShown == null) return;
    onFrameShown(_map.projectionCreate(view: frame.view), frame);
  }

  void _onEvents(List<RuntimeEvent> events) {
    if (_disposed) return;
    final onEvent = this.onEvent;
    if (onEvent == null) return;
    events.forEach(onEvent);
  }

  /// The canvas as a PNG, or null if the browser can't read it back.
  Future<Uint8List?> takeSnapshot() async {
    final blob = Completer<web.Blob?>();
    void onBlob(web.Blob? data) => blob.complete(data);
    _canvas.toBlob(onBlob.toJS, 'image/png');
    final data = await blob.future;
    if (data == null) return null;
    final buffer = await data.arrayBuffer().toDart;
    return buffer.toDart.asUint8List();
  }

  /// Releases the session, map and runtime.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _session.release();
    await _map.release();
    await _runtime.release();
  }
}
