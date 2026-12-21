import 'package:maplibre_native/src/mln.dart' as mln;
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

/// The registry builder as [NativeRegistrationPlugin.registerNative] gets it,
/// which web doesn't have.
extension MlnRegistryBuilderHandleExt on mln.RegistryBuilderHandle {
  /// Throws an [UnsupportedError]: on web, no native code can register on a
  /// registry builder, and plugins never load.
  NativeRegistration toNativeRegistration() =>
      throw UnsupportedError('Plugins are not supported on web');
}
