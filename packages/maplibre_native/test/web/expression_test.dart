@TestOn('browser')
library;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/web/maplibre_plugin.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

// Loads the WebAssembly runtime from the CDN, as an app does.
void main() {
  setUpAll(() => MapLibrePlatform.instance = MapLibrePluginWeb());

  test('evaluates an expression with the runtime', () async {
    final color = Expression.interpolate<Color>(const .linear(), .zoom(), {
      0: const .literal(Color(0xff0000ff)),
      10: const .literal(Color(0xffff0000)),
    });
    expect(await color.evaluate(zoom: 10), const Color(0xffff0000));
    expect(
      await Expression.get('name').asString().evaluate(
        feature: const Feature(
          geometry: Point(Geographic(lon: 0, lat: 0)),
          properties: {'name': 'Konstanz'},
        ),
      ),
      'Konstanz',
    );
    await expectLater(
      const Expression<num>.raw(['concat', 'a', 'b']).evaluate(),
      throwsArgumentError,
    );
  });

  test('passes the camera, a tile and the expected list type', () async {
    const camera = CameraPosition(
      center: Geographic(lon: 0, lat: 0),
      zoom: 4,
      bearing: 0,
      pitch: 30,
    );
    expect(await Expression.pitch().evaluate(camera: camera), 30);
    expect(
      await const Expression<bool>.raw([
        'within',
        {
          'type': 'Polygon',
          'coordinates': [
            [
              [-1, -1],
              [1, -1],
              [1, 1],
              [-1, 1],
              [-1, -1],
            ],
          ],
        },
      ]).evaluate(
        feature: const Feature(geometry: Point(Geographic(lon: 0.5, lat: 0.5))),
        zoom: 10,
      ),
      isTrue,
    );
    expect(
      await const Expression<List<Offset>>.literal([Offset(1, 2)]).evaluate(),
      [const Offset(1, 2)],
    );
  });
}
