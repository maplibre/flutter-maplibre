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

    testWidgets('logs why a style failed to load', (tester) async {
      final messages = <MapLogMessage>[];
      MapLibreLog.onMessage = messages.add;
      final map = await pumpMap(tester);
      messages.clear();
      await map.setOptions(
        const MapOptions(
          style: MapStyle.url('https://maplibre.invalid/style.json'),
        ),
      );
      await map.pumpUntil(
        () => messages.any((m) => m.severity == MapLogSeverity.error),
        reason: () => 'no error arrived: $messages',
      );
    });
  });
}
