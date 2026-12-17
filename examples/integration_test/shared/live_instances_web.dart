/// The web has no VM service to count instances with.
class LiveInstances {
  /// Returns null: there is no VM service on the web.
  static Future<LiveInstances?> connect() async => null;

  /// Never called.
  Future<int> count(String name) async => 0;

  /// Never called.
  Future<String> retainingPaths(String name) async => '';

  /// Never called.
  Future<void> dispose() async {}
}
