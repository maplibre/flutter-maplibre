import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre_debug_overlays/maplibre_debug_overlays.dart';

import 'shared/test_map.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  runTests();
}

/// Whether [runTests] added the plugin and the source type.
var _added = false;

void runTests() {
  // The registry is built by the first map of the app, so the plugin and
  // the source type of the tile boundaries are added before any test runs.
  if (!_added) {
    _added = true;
    MapLibreRegistry.addPlugin(const DebugOverlaysPlugin());
    MapLibreRegistry.addSourceType(
      SourceType.geometry(
        name: 'plugin-test-empty',
        fetchTile: (_) => const TileResponse.empty(),
      ),
    );
  }

  group('Plugins', () {
    testWidgets(
      'draw the layer types of a plugin',
      skip: !const DebugOverlaysPlugin().isAvailable,
      (tester) async {
        final map = await pumpMap(
          tester,
          options: MapOptions(
            style: MapStyle.json(
              jsonEncode({
                'version': 8,
                'sources': {
                  'empty': {'type': 'plugin-test-empty'},
                },
                'layers': [
                  {
                    'id': 'background',
                    'type': 'background',
                    'paint': {'background-color': '#000000'},
                  },
                ],
              }),
            ),
            initCamera: const CameraUpdate.position(zoom: 3),
          ),
        );
        await map.waitForColorAtCenter('black', -1);

        // Four tiles meet at the center, so their edges and the id of the
        // bottom right one cover it.
        const blue = Literal(Color(0xFF0000FF));
        await map.style.layers.add(
          TileBoundariesStyleLayer(
            id: 'tiles',
            sourceId: 'empty',
            color: blue,
            width: const Literal(40),
            labelColor: blue,
            labelBackgroundColor: blue,
          ),
        );
        await map.waitForColorAtCenter('blue', 2);

        final layer = map.style.layers.get<TileBoundariesStyleLayer>('tiles');
        expect(layer, isNotNull);
        expect(layer!.width, const Literal<num>(40));

        // Layers of the style JSON read as the classes of the plugin too.
        await map.style.layers.add(
          CollisionBoxesStyleLayer(id: 'boxes', width: const Literal(2)),
        );
        expect(
          map.style.layers.get<CollisionBoxesStyleLayer>('boxes')?.width,
          const Literal<num>(2),
        );
      },
    );

    test('are not available on web', () {
      expect(const DebugOverlaysPlugin().isAvailable, isFalse);
    }, skip: !kIsWeb);
  });
}
