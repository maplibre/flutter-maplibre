import 'package:maplibre_native/src/frame_target.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart' as mln;

/// A target that renders offscreen, without a Flutter texture.
final class OffscreenTarget extends FrameTarget {
  @override
  int get textureId => 0;

  @override
  Future<void> attach(
    mln.MapHandle map,
    mln.LogicalExtent extent,
    mln.Wake frameWake,
  ) => map.attachTarget(
    mln.RenderTarget.offscreen(
      mln.OffscreenTarget(logicalSize: logicalSize(extent)),
    ),
    attachOptions(frameWake),
  );

  @override
  Future<void> resize(mln.MapHandle map, mln.LogicalExtent extent) =>
      map.resize(extent);

  @override
  Future<bool> present(mln.MapHandle map) async => true;

  @override
  void releaseTexture() {}

  @override
  void restoreTexture() {}

  @override
  void dispose() {}
}
