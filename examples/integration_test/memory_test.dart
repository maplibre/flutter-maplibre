import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shared/live_instances.dart'
    if (dart.library.js_interop) 'shared/live_instances_web.dart';
import 'shared/test_map.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  runTests();
}

void runTests() {
  group('memory', () {
    // A native callback that keeps a map, such as a listener of a platform
    // texture, leaks every disposed map without any other sign.
    testWidgets('disposed maps are garbage collected', (tester) async {
      final instances = await LiveInstances.connect();
      if (instances == null) {
        markTestSkipped('There is no VM service, as on web and in release.');
        return;
      }
      addTearDown(instances.dispose);

      // In a function of its own, so that no variable of the test keeps
      // the last map.
      Future<void> showAndDispose() async {
        final map = await pumpMap(tester);
        await map.waitForLatestFrame();
        await tester.pumpWidget(const SizedBox());
      }

      for (var i = 0; i < 3; i++) {
        await showAndDispose();
      }
      // Disposing lets go of the native resources over a few frames.
      var live = await instances.count('MapLibreMapStateNative');
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (live > 0 && DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 200));
        live = await instances.count('MapLibreMapStateNative');
      }
      if (live > 0) {
        fail(
          '$live disposed maps are still in memory, retained by:\n'
          '${await instances.retainingPaths('MapLibreMapStateNative')}',
        );
      }
    });
  });
}
