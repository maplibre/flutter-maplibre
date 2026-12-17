/// The web can't force a garbage collection: the memory test skips there.
Future<void> forceGarbageCollection({int cycles = 2}) async {}

/// The web has no VM service to ask for retaining paths.
Future<String> describeRetainingPaths(String name) async => '(no VM service)';
