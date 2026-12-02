import 'dart:ffi';

import 'package:jni/jni.dart';
import 'package:maplibre_native/src/android/bindings.g.dart';
import 'package:maplibre_native/src/engine.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart';

/// A SurfaceProducer texture: its Flutter texture id, and the listener that
/// the plugin calls on Surface changes, which [AndroidPlugin.disposeTexture]
/// releases.
final class SurfaceTexture {
  SurfaceTexture._(this._onSurfaceAvailable, this._onSurfaceCleanup);

  /// The Flutter texture id.
  late final int textureId;

  late final SurfaceListener _listener;

  /// What the listener calls, until [AndroidPlugin.disposeTexture] empties
  /// them.
  void Function()? _onSurfaceAvailable;
  void Function()? _onSurfaceCleanup;
}

final DynamicLibrary _android = DynamicLibrary.open('libandroid.so');

/// `ANativeWindow_fromSurface` of the NDK.
final Pointer<Void> Function(Pointer<Void>, Pointer<Void>) _windowFromSurface =
    _android.lookupFunction<
      Pointer<Void> Function(Pointer<Void>, Pointer<Void>),
      Pointer<Void> Function(Pointer<Void>, Pointer<Void>)
    >('ANativeWindow_fromSurface');

/// `ANativeWindow_release` of the NDK.
final void Function(Pointer<Void>) _releaseWindow = _android
    .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
      'ANativeWindow_release',
    );

/// The maplibre_native Android plugin, called through the jnigen bindings to
/// its Kotlin `MaplibreNativeApi`.
final class AndroidPlugin {
  AndroidPlugin._();

  static var _initialized = false;

  /// Hands the C library the Java VM and the app context once, before its
  /// first use.
  static void initialize() {
    if (_initialized) return;
    final context = MaplibreNativeApi.applicationContext();
    try {
      initAndroid(jniEnv, _pointer(context));
    } finally {
      context.release();
    }
    _initialized = true;
  }

  /// The `jobject` of [object], for the C library, which takes its own
  /// reference where it keeps one. `package:jni` has no public accessor for
  /// it.
  static NativePointer _pointer(JObject object) =>
      // ignore: invalid_use_of_internal_member
      NativePointer(object.reference.pointer.address);

  /// The `JNIEnv*` of the calling thread, which `package:jni` attached to
  /// the Java VM before its first call. JNI's invocation interface puts
  /// `GetEnv` at index 6 of the VM's function table. `package:jni` has no
  /// public accessor for it.
  static NativePointer get jniEnv => using((arena) {
    final vm = arena<Pointer<Void>>();
    // ignore: invalid_use_of_internal_member
    if (Jni.env.GetJavaVM(vm.cast()) != 0) {
      throw StateError('JNI has no Java VM.');
    }
    final getEnv = vm.value
        .cast<
          Pointer<
            Pointer<
              NativeFunction<
                Int32 Function(Pointer<Void>, Pointer<Pointer<Void>>, Int32)
              >
            >
          >
        >()
        .value[6]
        .asFunction<int Function(Pointer<Void>, Pointer<Pointer<Void>>, int)>();
    final env = arena<Pointer<Void>>();
    const jniVersion1_6 = 0x00010006;
    if (getEnv(vm.value, env, jniVersion1_6) != 0) {
      throw StateError('This thread is not attached to the Java VM.');
    }
    return NativePointer(env.value.address);
  });

  /// Creates a SurfaceProducer texture of [width] x [height] pixels.
  ///
  /// [onSurfaceAvailable] runs when the Surface is back after
  /// [onSurfaceCleanup] took it away, maybe as a new one. Both run
  /// asynchronously on the isolate.
  static SurfaceTexture createSurfaceTexture(
    int width,
    int height, {
    required void Function() onSurfaceAvailable,
    required void Function() onSurfaceCleanup,
  }) {
    final texture = SurfaceTexture._(onSurfaceAvailable, onSurfaceCleanup);
    // jnigen keeps the listener until the Java VM collects its proxy, so it
    // reaches the callbacks only through [texture], which dispose empties.
    texture._listener = SurfaceListener.implement(
      $SurfaceListener(
        onSurfaceAvailable: () => texture._onSurfaceAvailable?.call(),
        onSurfaceAvailable$async: true,
        onSurfaceCleanup: () => texture._onSurfaceCleanup?.call(),
        onSurfaceCleanup$async: true,
      ),
    );
    texture.textureId = MaplibreNativeApi.createSurfaceTexture(
      engineId,
      width,
      height,
      texture._listener,
    );
    return texture;
  }

  /// Runs [use] with the `ANativeWindow*` of a texture's current Surface,
  /// and releases the window and the Surface after. The C library takes its
  /// own reference to the window.
  static T withWindow<T>(int textureId, T Function(NativePointer window) use) {
    final surface = MaplibreNativeApi.surface(engineId, textureId);
    try {
      final window = _windowFromSurface(
        Pointer.fromAddress(jniEnv.address),
        // ignore: invalid_use_of_internal_member
        surface.reference.pointer,
      );
      if (window == nullptr) {
        throw StateError('The Surface has no native window.');
      }
      try {
        return use(NativePointer(window.address));
      } finally {
        _releaseWindow(window);
      }
    } finally {
      surface.release();
    }
  }

  /// Sizes a texture's buffers. Returns whether Flutter handed out a new
  /// Surface for them.
  static bool resizeSurfaceTexture(int textureId, int width, int height) =>
      MaplibreNativeApi.resizeSurfaceTexture(
        engineId,
        textureId,
        width,
        height,
      );

  /// Releases a texture and its listener. The listener calls nothing after
  /// this.
  static void disposeTexture(SurfaceTexture texture) {
    texture
      .._onSurfaceAvailable = null
      .._onSurfaceCleanup = null;
    MaplibreNativeApi.disposeTexture(engineId, texture.textureId);
    texture._listener.release();
  }
}
