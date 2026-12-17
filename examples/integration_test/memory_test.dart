import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:maplibre/maplibre.dart';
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
      final states = <WeakReference<State>>[];
      late String stateClass;

      // In a function of its own, so that no variable of the test keeps
      // the last map.
      Future<void> showAndDispose() async {
        final map = await pumpMap(tester);
        await map.waitForLatestFrame();
        final state = tester.state(find.byType(MapLibreMap));
        stateClass = state.runtimeType.toString();
        states.add(WeakReference(state));
        await tester.pumpWidget(const SizedBox());
      }

      for (var i = 0; i < 3; i++) {
        await showAndDispose();
      }
      // Disposing lets go of the native resources over a few frames.
      int live() => states.where((state) => state.target != null).length;
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (live() > 0 && DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 200));
        await forceGarbageCollection();
      }
      if (live() > 0) {
        fail(
          '${live()} disposed maps are still in memory, retained by:\n'
          '${await describeRetainingPaths(stateClass)}',
        );
      }
    }, skip: kIsWeb);
  });
}
