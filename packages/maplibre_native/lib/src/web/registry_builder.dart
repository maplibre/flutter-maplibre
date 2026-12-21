import 'package:maplibre_native/src/mln.dart' as mln;

/// Throws an [UnsupportedError]: on web, no native code can register on a
/// registry builder.
int registryBuilderAddress(mln.RegistryBuilderHandle builder) =>
    throw UnsupportedError('Plugins are not supported on web');
