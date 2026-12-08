import 'package:maplibre_native/src/android/android_plugin.dart';
import 'package:maplibre_native/src/frame_target.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart';

/// Creates the target of an Android map, which presents to the window of a
/// Flutter SurfaceProducer texture's Surface on its session's core worker,
/// through an OpenGL ES device that the C library creates; see `android.md`.
FrameTarget createAndroidTarget(LogicalExtent extent) {
  AndroidPlugin.initialize();
  return _SurfaceTarget(extent);
}

/// The OpenGL ES device that every map renders with, which lives as long as
/// the process. Vulkan would work too, but OpenGL ES runs on every device that
/// Flutter supports; see `android.md`.
final GpuDeviceHandle _device = GpuDeviceHandle.create(
  options: GpuDeviceOptions(backend: RenderBackend.openGl),
);

final class _SurfaceTarget extends FrameTarget {
  _SurfaceTarget(LogicalExtent extent) {
    final (width, height) = physicalSize(extent);
    _texture = AndroidPlugin.createSurfaceTexture(
      width,
      height,
      onSurfaceAvailable: _onSurfaceAvailable,
      onSurfaceCleanup: _onSurfaceCleanup,
    );
  }

  late final SurfaceTexture _texture;

  /// The attached session, or null while the map sleeps.
  RenderSessionHandle? _session;

  /// Whether the Surface accepts frames: false from [_onSurfaceCleanup] until
  /// [_onSurfaceAvailable].
  var _surfaceAvailable = true;

  @override
  int get textureId => _texture.textureId;

  @override
  bool get acceptsFrames => _surfaceAvailable;

  @override
  RenderSessionHandle attach(
    MapHandle map,
    LogicalExtent extent,
    Wake frameWake,
  ) => _session = AndroidPlugin.withWindow<RenderSessionHandle>(
    textureId,
    (window) => map.attach(
      _windowTarget(extent, window),
      attachOptions(frameWake),
      device: _device,
    ),
  );

  /// Sizes the SurfaceProducer's buffers and the session. Flutter may hand
  /// out a new Surface for the new size, which the session then moves to.
  /// A new target carries only the logical size, so the session is resized
  /// after the move too, which sets the scale factor.
  @override
  Future<void> resize(RenderSessionHandle session, LogicalExtent extent) async {
    final (width, height) = physicalSize(extent);
    if (AndroidPlugin.resizeSurfaceTexture(textureId, width, height)) {
      await _setSurface(session, extent);
    }
    await session.resize(extent);
  }

  /// The session presented the frame to the Surface, and Flutter takes the
  /// newest image there.
  @override
  Future<bool> present(RenderSessionHandle session) async => true;

  /// Moves [session] to the texture's current Surface.
  Future<void> _setSurface(RenderSessionHandle session, LogicalExtent extent) =>
      AndroidPlugin.withWindow(
        textureId,
        (window) => session.setTarget(_windowTarget(extent, window)),
      );

  /// The render target of the Surface's [window] at [extent].
  static RenderTarget _windowTarget(
    LogicalExtent extent,
    NativePointer window,
  ) => RenderTarget.androidWindow(
    AndroidWindowTarget(logicalSize: logicalSize(extent), window: window),
  );

  /// The Surface callbacks act on the session that is attached when their
  /// turn on the GPU queue comes, so none reaches a released one.
  @override
  Future<void> endSession(RenderSessionHandle session) {
    if (identical(session, _session)) _session = null;
    return super.endSession(session);
  }

  /// The Surface goes away: the session lets go of it, and frames pause until
  /// it is back. The session keeps its own reference to the window, so a frame
  /// in flight finishes.
  ///
  /// Flutter keeps the Surface of a SurfaceProducer with the `manual`
  /// lifecycle, which `createSurfaceProducer()` gives, also while the app is
  /// in the background: it calls this only for a `resetInBackground` one,
  /// when Android asks the app to trim memory. Here it is a guard.
  void _onSurfaceCleanup() {
    _surfaceAvailable = false;
    final host = this.host;
    if (host == null || host.disposed) return;
    host.onGpuQueue(() async {
      await _session?.releaseTarget();
    }).ignore();
  }

  /// The Surface is back, maybe as a new one: the session presents to it and
  /// rendering resumes. Without a session, as while the map sleeps, the next
  /// [attach] takes the current Surface.
  void _onSurfaceAvailable() {
    final host = this.host;
    if (host == null || host.disposed) return;
    host.onGpuQueue(() async {
      if (host.disposed) return;
      if (_session case final session?) {
        await _setSurface(session, host.extent);
      }
      _surfaceAvailable = true;
      host.demandFrame();
    }).ignore();
  }

  /// The session closed, so nothing presents to the surface anymore.
  @override
  void dispose() {
    AndroidPlugin.disposeTexture(_texture);
  }
}
