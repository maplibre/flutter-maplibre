import 'package:maplibre_native/src/frame_target.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart' as mln;

/// A target that renders offscreen, without a Flutter texture.
final class OffscreenTarget extends FrameTarget {
  @override
  int get textureId => 0;

  @override
  mln.RenderSessionHandle attach(
    mln.MapHandle map,
    mln.LogicalExtent extent,
    mln.Wake frameWake,
  ) => map.attach(
    mln.RenderTarget.offscreen(
      mln.OffscreenTarget(logicalSize: logicalSize(extent)),
    ),
    mln.RenderSessionAttachOptions(
      driver: mln.RenderDriverKind.coreWorker,
      frameWake: frameWake,
    ),
  );

  @override
  Future<void> resize(
    mln.RenderSessionHandle session,
    mln.LogicalExtent extent,
  ) => session.resize(extent);

  @override
  Future<bool> present(mln.RenderSessionHandle session) async => true;

  @override
  void releaseTexture() {}

  @override
  void restoreTexture() {}

  @override
  void dispose() {}
}
