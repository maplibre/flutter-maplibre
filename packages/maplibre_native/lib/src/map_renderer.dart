import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:maplibre_native/src/android/android_target.dart';
import 'package:maplibre_native/src/darwin/darwin_target.dart';
import 'package:maplibre_native/src/database.dart';
import 'package:maplibre_native/src/desktop/desktop_target.dart';
import 'package:maplibre_native/src/frame_target.dart';
import 'package:maplibre_native/src/logging.dart';
import 'package:maplibre_native/src/render_recovery.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart'
    show MapLibreLog, MapLogCategory;

/// Creates the frame target of the current platform.
FrameTarget _createTarget(LogicalExtent extent) {
  if (Platform.isAndroid) return createAndroidTarget(extent);
  if (Platform.isIOS || Platform.isMacOS) return createDarwinTarget();
  return createDesktopTarget();
}

/// Renders one MapLibre map into a Flutter texture.
///
/// The [FrameTarget] of each platform decides how frames reach Flutter: see
/// `createDesktopTarget` (Windows and Linux), `createAndroidTarget`, and
/// `createDarwinTarget` (iOS and macOS). The renderer drives the map the same
/// way on every platform: it demands a frame, hands each rendered one to its
/// target, and demands the next.
final class MapRenderer implements FrameTargetHost {
  MapRenderer._(this._runtime, this._map, this._target, this._extent)
    : _scaleFactor = _extent.scaleFactor {
    _target.host = this;
  }

  final RuntimeHandle _runtime;
  final MapHandle _map;
  final FrameTarget _target;

  /// The Flutter texture id to show in a `Texture` widget. It can change
  /// over the renderer's life: on iOS and macOS, a map that wakes shows a new
  /// texture, and [onTextureChanged] runs then; see [setAsleep].
  int get textureId => _target.textureId;

  /// Whether frames reach Flutter without a CPU copy.
  bool get isZeroCopy => _target.isZeroCopy;

  var _nextToken = 1;
  int? _pendingToken;
  var _disposed = false;
  LogicalExtent _extent;
  LogicalExtent? _pendingExtent;
  var _resizing = false;

  /// The scale factor that the map renders at, which a resize sets and which
  /// stays with the map while it sleeps.
  double _scaleFactor;

  /// Serializes frame presentation and target changes, because a frame must
  /// not be acquired while the map replaces its target.
  Future<void> _gpuQueue = Future.value();

  /// The map, for camera, style, and projection calls.
  MapHandle get map => _map;

  /// Queries the features rendered at [geometry], in logical pixels. The
  /// C API answers asynchronously from the map's latest frame. Finds none
  /// while the renderer sleeps, see [queryFrame].
  Future<List<RenderedFeature>> queryRenderedFeatures(
    RenderedQueryGeometry geometry, {
    List<String>? layerIds,
    Object? filter,
  }) async =>
      await queryFrame(
        (map) => map.queryRenderedFeatures(
          geometry,
          options: layerIds == null && filter == null
              ? null
              : RenderedFeatureQueryOptions(layerIds: layerIds, filter: filter),
        ),
      ) ??
      const [];

  /// Queries the features that the source [sourceId] loaded for rendering.
  /// Finds none while the renderer sleeps, see [queryFrame].
  Future<List<SourceFeature>> querySourceFeatures(
    String sourceId, {
    List<String>? sourceLayerIds,
    Object? filter,
  }) async =>
      await queryFrame(
        (map) => map.querySourceFeatures(
          sourceId,
          options: sourceLayerIds == null && filter == null
              ? null
              : SourceFeatureQueryOptions(
                  sourceLayerIds: sourceLayerIds,
                  filter: filter,
                ),
        ),
      ) ??
      const [];

  /// Whether the map renders into the target now, so that queries of its
  /// latest frame, such as clusters of a GeoJSON source, find anything.
  /// False while the renderer sleeps.
  bool get attached => !_asleep;

  /// Asks [query] of the map's latest frame, or returns null while the
  /// renderer sleeps, also when a sleep detaches the target before the map
  /// answers.
  Future<T?> queryFrame<T>(Future<T> Function(MapHandle map) query) async {
    if (_asleep) return null;
    final attachment = _attachment;
    try {
      return await query(_map);
    } on Object {
      if (_asleep || attachment != _attachment) return null;
      rethrow;
    }
  }

  /// Counts the attaches, so that a query knows whether the target it asked
  /// was detached meanwhile.
  var _attachment = 0;

  @override
  bool get disposed => _disposed;

  /// The current logical extent of the map.
  @override
  LogicalExtent get extent => _pendingExtent ?? _extent;

  /// Receives every runtime event the map queues.
  void Function(RuntimeEvent event)? onEvent;

  /// Receives the view converter and render result of each frame once
  /// Flutter can show it, so overlays can follow what is on screen rather than
  /// the latest camera, which the map image reaches a frame or two later. The
  /// converter converts for the view the frame drew, and the receiver owns
  /// it.
  ///
  /// On Windows, Linux, iOS, and macOS Flutter shows the frame in its next
  /// frame. On Android the frame went to the Surface, and Flutter takes the
  /// newest image there, which is nearly always the same one.
  void Function(ViewConverterHandle converter, RenderFrameResult frame)?
  onFrameShown;

  /// Creates a renderer of [extent] whose map queues the events of
  /// [eventMask] and draws CJK ideographs, kana and Hangul with the system's
  /// fonts if [localIdeographs], or the style's glyphs otherwise, in the
  /// forms of the BCP 47 [textLanguage] where fonts have them. [setUp]
  /// submits the map's first commands, such as its camera and style, which
  /// the map runs once it is created and before it renders its first frame.
  /// Tests can render into the target that [createTarget] creates instead of
  /// the platform's.
  static Future<MapRenderer> create({
    required LogicalExtent extent,
    required bool localIdeographs,
    String textLanguage = '',
    RuntimeEventFlag? eventMask,
    Future<void> Function(MapHandle map)? setUp,
    void Function(RuntimeEvent event)? onEvent,
    void Function(ViewConverterHandle converter, RenderFrameResult frame)?
    onFrameShown,
    @visibleForTesting FrameTarget Function(LogicalExtent extent)? createTarget,
  }) async {
    // Also initializes the platform's graphics context, which Android needs
    // before the C library's first use.
    final target = createTarget?.call(extent) ?? _createTarget(extent);

    // Wakes can arrive before the renderer exists; their work waits for the
    // next wake then. Events are delivered once, so the ones that arrive
    // before the renderer starts are kept until then.
    MapRenderer? renderer;
    final early = <RuntimeEvent>[];
    RuntimeHandle? runtime;
    MapHandle? map;
    try {
      runtime = await createRuntime();
      await runtime.setEventHandler(
        handler: RuntimeEventHandler(
          callback: (events) => renderer?._started ?? false
              ? renderer!._onEvents(events)
              : early.addAll(events),
        ),
      );
      map = runtime.createMap(
        MapCreateOptions(
          initialExtent: extent,
          eventMask: eventMask,
          localIdeographsEnabled: localIdeographs,
          textLanguage: textLanguage,
        ),
      );
      // Commands run once the map is created, so they need not wait for it.
      await Future.wait([map.ready, ?setUp?.call(map)]);
      try {
        await target.attach(
          map,
          extent,
          Wake(callback: () => renderer?._drainFrames()),
        );
      } on Object {
        await _detachQuietly(target, map);
        rethrow;
      }
    } on Object {
      await map?.release();
      await runtime?.release();
      target.dispose();
      rethrow;
    }

    return renderer = MapRenderer._(runtime, map, target, extent)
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

  /// Runs [action] after every earlier queued GPU action.
  @override
  Future<T> onGpuQueue<T>(Future<T> Function() action) {
    final result = _gpuQueue.then((_) => action());
    _gpuQueue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Resizes the map and its texture. Resizes that arrive while one is in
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
        await onGpuQueue(() async {
          // A sleeping renderer takes the extent when it wakes.
          if (_disposed || _asleep) return;
          await _target.resize(_map, extent);
          _scaleFactor = extent.scaleFactor;
        });
      }
    } on Object catch (error) {
      debugPrint('maplibre_native: resize failed: $error');
    } finally {
      _resizing = false;
    }
  }

  /// Whether the renderer stops demanding frames. The map, its target and
  /// the texture stay, and the texture keeps the last frame. A demand that is
  /// already armed still renders one more frame. On resume, the next frame
  /// shows the map's latest update. A woken renderer renders until its first
  /// complete frame even while paused, see [setAsleep].
  bool get paused => _paused;
  var _paused = false;
  set paused(bool paused) {
    if (paused == _paused) return;
    _paused = paused;
    if (!paused) demandFrame();
  }

  /// Whether the target is detached and the texture given up, see
  /// [setAsleep].
  var _asleep = false;

  /// What the last [setAsleep] asked for, which [_settle] brings the renderer
  /// to on the GPU queue.
  var _wantAsleep = false;

  /// Whether the woken renderer renders even while [paused], as its texture
  /// does not show the whole map yet: until its first complete frame.
  var _owesCompleteFrame = false;

  /// Called after a wake replaced the texture, so the [textureId] shown has to
  /// change with it.
  void Function()? onTextureChanged;

  final GlobalKey _snapshotBoundary = GlobalKey();

  /// The widget that shows the map's frames.
  ///
  /// A repaint boundary around the texture gives [takeSnapshot] a layer it
  /// can draw, holding the map alone and none of the widgets over it.
  Widget buildView() => _SnapshotBoundary(
    key: _snapshotBoundary,
    child: Texture(textureId: textureId),
  );

  /// The frame on screen as a PNG of [pixelRatio] image pixels per logical
  /// pixel, or null while the view has yet to paint.
  Future<Uint8List?> takeSnapshot(double pixelRatio) async {
    final boundary = _snapshotBoundary.currentContext?.findRenderObject();
    // Waiting for the map to paint would deadlock a caller that drives the
    // frames itself, such as a widget test, so a map that has yet to paint
    // gives null instead.
    if (boundary is! _RenderSnapshotBoundary ||
        !boundary.hasPainted ||
        // A boundary that was dirtied since it painted still holds the
        // layer of the frame before, which toImage asserts against.
        boundary.debugNeedsPaint ||
        boundary.size.isEmpty) {
      return null;
    }
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data == null ? null : Uint8List.sublistView(data);
    } finally {
      image.dispose();
    }
  }

  /// Puts the map to sleep while the app is hidden, or wakes it; the last
  /// call wins however the transitions queued before it interleave.
  ///
  /// Asleep, the target is detached, which frees the renderer's GPU memory,
  /// the target gives up its texture where the platform keeps memory for it,
  /// and [attached] is false; the map keeps its style, sources and camera.
  /// Awake again, the target attaches and renders the map's loaded data,
  /// under a new
  /// [textureId] on iOS and macOS, and renders even while [paused] until its
  /// first complete frame. A wake that fails is logged to [MapLibreLog] and
  /// leaves the renderer asleep, and the next wake tries again. See "A map
  /// sleeps while the app is hidden" in `.agents/decisions/architecture.md`.
  void setAsleep({required bool asleep}) {
    if (asleep == _wantAsleep) return;
    _wantAsleep = asleep;
    unawaited(onGpuQueue(_settle));
  }

  Future<void> _settle() async {
    if (_disposed || _wantAsleep == _asleep) return;
    if (_wantAsleep) return _sleep();
    // Asleep is where a failed wake leaves the renderer, so the next wake
    // tries again.
    if (!await _wake()) _wantAsleep = true;
  }

  /// Detaches the target and gives up the texture.
  Future<void> _sleep() async {
    _asleep = true;
    _pendingToken = null;
    await _turnOffPlacementTransitions();
    try {
      await _target.detach(_map);
    } on Object catch (error) {
      _logError('detaching the render target failed: $error');
    }
    _target.releaseTexture();
  }

  /// Attaches the target again, and tells whether it did; a failure is
  /// logged and leaves the renderer asleep.
  Future<bool> _wake() async {
    final extent = this.extent;
    try {
      _target.restoreTexture();
      await _target.attach(_map, extent, Wake(callback: _drainFrames));
      // A target takes only the logical size, and the map keeps the scale
      // factor it had, so a scale factor that changed during the sleep needs
      // a resize.
      if (extent.scaleFactor != _scaleFactor) {
        await _target.resize(_map, extent);
      }
    } on Object catch (error) {
      _logError('waking the map failed: $error');
      await _detachQuietly(_target, _map);
      _target.releaseTexture();
      return false;
    }
    _attachment++;
    _extent = extent;
    _scaleFactor = extent.scaleFactor;
    _pendingExtent = null;
    _asleep = false;
    _owesCompleteFrame = true;
    onTextureChanged?.call();
    demandFrame();
    return true;
  }

  /// Detaches [target] from [map] after an attach that failed, which leaves
  /// the map failed until it detaches.
  static Future<void> _detachQuietly(FrameTarget target, MapHandle map) async {
    try {
      await target.detach(map);
    } on Object {
      // The target never attached.
    }
  }

  static void _logError(String message) =>
      logError(MapLogCategory.setup, message);

  /// Whether the app wants label placement transitions, see
  /// [setPlacementTransitions].
  var _placementTransitions = true;

  /// Whether placement transitions are off for a sleep, until the woken map
  /// is idle; see [_turnOffPlacementTransitions].
  var _placementOff = false;

  /// Switches label placement transitions on or off, a setting of the map
  /// that styles leave as it is. While the renderer sleeps and until the
  /// woken map is idle, they stay off and turn to [enabled] then.
  Future<void> setPlacementTransitions({required bool enabled}) async {
    if (enabled == _placementTransitions) return;
    _placementTransitions = enabled;
    if (_placementOff) return;
    await _map.setOptions(MapOptions(enablePlacementTransitions: enabled));
  }

  /// Turns placement transitions off while the map sleeps, so that the woken
  /// map shows the labels with the rest of the map; see `ffi-gaps.md`.
  Future<void> _turnOffPlacementTransitions() async {
    if (_placementOff) return;
    _placementOff = true;
    if (!_placementTransitions) return;
    try {
      await _map.setOptions(
        const MapOptions(enablePlacementTransitions: false),
      );
    } on Object catch (error) {
      _logError('turning placement transitions off failed: $error');
    }
  }

  /// Turns placement transitions back to what the app wants, once the woken
  /// map is idle.
  void _restorePlacementTransitions() {
    if (!_placementOff || _asleep) return;
    _placementOff = false;
    if (!_placementTransitions) return;
    _map.discarding.setOptions(
      const MapOptions(enablePlacementTransitions: true),
    );
  }

  /// Arms a demand that renders the map's next update, and waits for one
  /// when there is none yet.
  @override
  void demandFrame() {
    if (_disposed ||
        _asleep ||
        (_paused && !_owesCompleteFrame) ||
        _pendingToken != null ||
        !_target.acceptsFrames) {
      return;
    }
    final token = _nextToken++;
    _pendingToken = token;
    try {
      _map.demandFrame(FrameDemand(flags: _target.demandFlags, token: token));
    } on MaplibreException catch (error) {
      // Rendering failed before the demand, which the next drain reports.
      _pendingToken = null;
      _recover('a frame demand failed: $error');
    }
  }

  void _drainFrames() {
    if (_disposed || _asleep) return;
    final attachment = _attachment;
    RenderFrameResult? result;
    for (final candidate in _map.drainFrameResults()) {
      if (candidate.token == _pendingToken) result = candidate;
    }
    if (result == null) return;
    _pendingToken = null;
    if (result.disposition == RenderResult.rendered) {
      final frame = result;
      unawaited(onGpuQueue(() => _present(attachment, frame)));
    } else if (result.disposition == RenderResult.targetNotReady) {
      Timer(const Duration(milliseconds: 16), demandFrame);
    } else if (result.disposition == RenderResult.failed) {
      _recover(_map.getRenderFailure());
    } else {
      demandFrame();
    }
  }

  /// Whether a recovery from a render failure is queued, see [_recover].
  var _recovering = false;

  final _recovery = RenderRecovery();

  /// Detaches the failed target and attaches it again, as a sleep and a wake
  /// do, after the map reported a render failure such as a lost GPU device.
  /// Failures in a row wait longer, see [RenderRecovery]. The failure goes
  /// to [MapLibreLog].
  void _recover(String failure) {
    if (_recovering || _disposed || _asleep) return;
    _scheduleReattach(failure);
  }

  void _scheduleReattach(String failure) {
    final delay = _recovery.failed();
    if (delay == null) {
      _logError('rendering keeps failing, giving up: $failure');
      // A wake of the app tries again, as after a failed wake.
      if (_asleep) _wantAsleep = true;
      return;
    }
    _recovering = true;
    _logError('rendering failed, attaching the target again: $failure');
    final attachment = _attachment;
    Timer(delay, () => unawaited(onGpuQueue(() => _reattach(attachment))));
  }

  /// Attaches the target of [attachment] again, unless a wake attached a
  /// new one meanwhile.
  Future<void> _reattach(int attachment) async {
    _recovering = false;
    // A sleep that the app asked for wins: it detaches the target anyway.
    if (_disposed || _wantAsleep || attachment != _attachment) return;
    if (!_asleep) await _sleep();
    // The app may have asked for a sleep while the target detached; its
    // settle, queued after this, finds the renderer asleep already.
    if (_disposed || _wantAsleep) return;
    if (!await _wake()) _scheduleReattach('the target did not attach');
  }

  /// Hands the latest frame of the map to Flutter through the target, then
  /// demands the next one. A frame of an [attachment] that a sleep detached
  /// meanwhile presents nothing.
  Future<void> _present(int attachment, RenderFrameResult result) async {
    try {
      if (_disposed || _asleep || attachment != _attachment) return;
      if (!await _target.present(_map) || _disposed) return;
      if (result.mode == RenderMode.full) _owesCompleteFrame = false;
      _recovery.succeeded();
      _showFrame(result);
    } on Object catch (error) {
      debugPrint('maplibre_native: present failed: $error');
    } finally {
      demandFrame();
    }
  }

  /// Hands [frame] and the converter of the view it drew to [onFrameShown]
  /// once the frame reached Flutter.
  void _showFrame(RenderFrameResult frame) {
    final onFrameShown = this.onFrameShown;
    if (_disposed || onFrameShown == null) return;
    onFrameShown(_map.viewConverterCreate(view: frame.view), frame);
  }

  void _onEvents(List<RuntimeEvent> events) {
    if (_disposed) return;
    if (_placementOff &&
        !_asleep &&
        events.any((event) => event.type == RuntimeEventType.mapIdle)) {
      unawaited(onGpuQueue(() async => _restorePlacementTransitions()));
    }
    final onEvent = this.onEvent;
    if (onEvent == null) return;
    events.forEach(onEvent);
  }

  /// Detaches the target and releases the map, runtime, and texture.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    // A frame in presentation is released before the target detaches.
    await _gpuQueue;
    if (!_asleep) await _detachQuietly(_target, _map);
    await _map.release();
    await _runtime.release();
    _target.dispose();
  }
}

/// A [RepaintBoundary] that tells whether it has painted, which
/// [MapRenderer.takeSnapshot] needs in every build mode:
/// `debugNeedsPaint` answers that in debug builds alone.
///
/// It is what [RenderRepaintBoundary.toImage] draws. A [Texture] is a
/// repaint boundary already, but its render object is a [RenderBox] with no
/// `toImage`, so a capture needs a boundary that offers one.
class _SnapshotBoundary extends SingleChildRenderObjectWidget {
  const _SnapshotBoundary({super.key, super.child});

  @override
  _RenderSnapshotBoundary createRenderObject(BuildContext context) =>
      _RenderSnapshotBoundary();
}

class _RenderSnapshotBoundary extends RenderRepaintBoundary {
  /// Whether the boundary painted and so holds the layer that
  /// [RenderRepaintBoundary.toImage] draws.
  bool get hasPainted => layer != null;
}
