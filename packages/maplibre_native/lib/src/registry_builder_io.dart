import 'dart:ffi';
import 'dart:io';

import 'package:maplibre_native/src/mln.dart' as mln;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// The registry builder as [NativeRegistrationPlugin.registerNative] gets it.
extension MlnRegistryBuilderHandleExt on mln.RegistryBuilderHandle {
  /// The value of the handle and the functions of the C library.
  NativeRegistration toNativeRegistration() => _NativeRegistration(id);
}

final class _NativeRegistration implements NativeRegistration {
  _NativeRegistration(this.builder);

  @override
  final int builder;

  /// The C library of `maplibre_native_ffi`, loaded by the time a registry
  /// is built. On Linux and Android, `dlopen` by its soname finds the loaded
  /// library, whose symbols the process doesn't see. On Apple platforms and
  /// Windows, the process looks up symbols in every loaded library.
  static final _library = Platform.isLinux || Platform.isAndroid
      ? DynamicLibrary.open('libmaplibre-native-c.so')
      : DynamicLibrary.process();

  @override
  int? lookup(String symbol) {
    if (!_library.providesSymbol(symbol)) return null;
    return _library.lookup<Void>(symbol).address;
  }
}
