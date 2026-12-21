import 'package:maplibre_native/src/mln.dart' as mln;

/// The value of the `mln_registry_builder` handle of [builder].
int registryBuilderAddress(mln.RegistryBuilderHandle builder) => builder.id;
