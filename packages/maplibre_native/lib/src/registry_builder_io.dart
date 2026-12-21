import 'package:maplibre_native/src/mln.dart' as mln;

/// The value of the C handle of a registry builder.
extension MlnRegistryBuilderHandleExt on mln.RegistryBuilderHandle {
  /// The value of the `mln_registry_builder` handle, for
  /// `MapLibrePlugin.registerNative`.
  int get address => id;
}
