import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:maplibre/maplibre.dart';

import 'shared/test_map.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  runTests();
}

void runTests() {
  group('debugging', () {
    tearDown(() => MapLibreLog.onMessage = null);

    testWidgets('dumps the debug logs into MapLibreLog', (tester) async {
      final messages = <MapLogMessage>[];
      MapLibreLog.onMessage = messages.add;
      final map = await pumpMap(tester);
      await map.pumpFuture(
        map.controller.dumpDebugLogs(),
        reason: 'dumpDebugLogs never completed',
      );
      await map.pumpUntil(
        () => messages.isNotEmpty,
        reason: () => 'no log message arrived',
      );
    });
  });
}
