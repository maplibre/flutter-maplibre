import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:maplibre_native/src/desktop/bindings.g.dart';
import 'package:maplibre_native/src/engine.dart';
import 'package:maplibre_native/src/plugin_error.dart';

/// The maplibre_native Windows or Linux plugin, called through the C API in
/// `desktop/include/maplibre_native/maplibre_native_api.h`. Each plugin
/// library exports the shared functions and its own.
final class DesktopPlugin {
  DesktopPlugin._();

  static final _bindings = MaplibreNativeDesktopBindings(
    // The app links the plugin, so the library is loaded already.
    DynamicLibrary.open(
      Platform.isWindows
          ? 'maplibre_native_plugin.dll'
          : 'libmaplibre_native_plugin.so',
    ),
  );

  /// The ID of the GPU that Flutter renders on (the adapter LUID on
  /// Windows, the OpenGL device UUID on Linux), or the reason frames can't
  /// reach Flutter without a CPU copy.
  static (Uint8List?, String?) gpuId() => using((arena) {
    const capacity = 16;
    final id = arena<Uint8>(capacity);
    final error = arena<Char>(pluginErrorSize);
    final size = _bindings.maplibre_native_gpu_id(
      engineId,
      id,
      capacity,
      error,
      pluginErrorSize,
    );
    if (size < 0) return (null, _message(error));
    return (Uint8List.fromList(id.asTypedList(size)), null);
  });

  /// Registers a pixel buffer texture and returns its Flutter texture id.
  static int createPixelTexture() {
    final id = _bindings.maplibre_native_create_pixel_texture(engineId);
    if (id < 0) {
      throw StateError('The maplibre_native plugin is not registered.');
    }
    return id;
  }

  /// Copies an RGBA8 frame into a pixel buffer texture.
  static void updatePixelTexture(
    int textureId, {
    required int width,
    required int height,
    required int stride,
    required Uint8List pixels,
  }) => using((arena) {
    final buffer = arena<Uint8>(pixels.length)
      ..asTypedList(pixels.length).setAll(0, pixels);
    final error = arena<Char>(pluginErrorSize);
    if (!_bindings.maplibre_native_update_pixel_texture(
      engineId,
      textureId,
      width,
      height,
      stride,
      buffer,
      pixels.length,
      error,
      pluginErrorSize,
    )) {
      throw StateError(_message(error));
    }
  });

  /// Windows: registers a texture that shows a ring of DXGI shared
  /// textures, or returns the reason it is unavailable.
  static (int?, String?) createSharedTexture() => using((arena) {
    final error = arena<Char>(pluginErrorSize);
    final id = _bindings.maplibre_native_create_shared_texture(
      engineId,
      error,
      pluginErrorSize,
    );
    return id < 0 ? (null, _message(error)) : (id, null);
  });

  /// Windows: copies the finished frame in the DXGI shared texture [handle],
  /// at [slot] of the ring [ring], into the texture that Flutter shows.
  static void presentSharedTexture(
    int textureId, {
    required int ring,
    required int slot,
    required int handle,
  }) => using((arena) {
    final error = arena<Char>(pluginErrorSize);
    if (!_bindings.maplibre_native_present_shared_texture(
      engineId,
      textureId,
      ring,
      slot,
      handle,
      error,
      pluginErrorSize,
    )) {
      throw StateError(_message(error));
    }
  });

  /// Linux: registers a zero-copy texture whose images Flutter's OpenGL
  /// context imports, or returns the reason it is unavailable on this GPU.
  static (int?, String?) createGpuTexture() => using((arena) {
    final error = arena<Char>(pluginErrorSize);
    final id = _bindings.maplibre_native_create_gpu_texture(
      engineId,
      error,
      pluginErrorSize,
    );
    return id < 0 ? (null, _message(error)) : (id, null);
  });

  /// Linux: has Flutter sample the finished frame at [slot] of the ring
  /// [ring], whose memory is the file descriptor [fd] of [size] bytes, until
  /// [slotInUse] reports it free. The plugin imports a duplicate of [fd] the
  /// first time it sees a slot of a ring.
  static void presentGpuTexture(
    int textureId, {
    required int ring,
    required int slot,
    required int fd,
    required int size,
    required bool dedicated,
    required int width,
    required int height,
  }) => using((arena) {
    final error = arena<Char>(pluginErrorSize);
    if (!_bindings.maplibre_native_present_gpu_texture(
      engineId,
      textureId,
      ring,
      slot,
      fd,
      size,
      dedicated,
      width,
      height,
      error,
      pluginErrorSize,
    )) {
      throw StateError(_message(error));
    }
  });

  /// Linux: whether Flutter may still sample [slot] of a GPU texture.
  static bool slotInUse(int textureId, int slot) => _bindings
      .maplibre_native_gpu_texture_slot_in_use(engineId, textureId, slot);

  /// Unregisters a texture of any kind.
  static void disposeTexture(int textureId) =>
      _bindings.maplibre_native_dispose_texture(engineId, textureId);

  static String _message(Pointer<Char> error) => pluginErrorMessage(error);
}
