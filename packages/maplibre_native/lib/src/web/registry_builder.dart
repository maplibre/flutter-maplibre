import 'package:maplibre_native/src/mln.dart' as mln;

/// The value of the C handle of a registry builder, which web doesn't have.
extension MlnRegistryBuilderHandleExt on mln.RegistryBuilderHandle {
  /// Throws an [UnsupportedError]: on web, no native code can register on a
  /// registry builder, and plugins never load.
  int get address => throw UnsupportedError('Plugins are not supported on web');
}
