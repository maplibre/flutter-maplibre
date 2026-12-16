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
    final color = Expression.interpolate<Color>(.linear(), .zoom(), {
      0: .literal(const Color(0xff0000ff)),
      10: .literal(const Color(0xffff0000)),
    });
    expect(await color.evaluate(zoom: 10), const Color(0xffff0000));
    expect(
      await Expression.get('name').asString().evaluate(
        feature: Feature(
          geometry: Point(const Geographic(lon: 0, lat: 0)),
          properties: const {'name': 'Konstanz'},
        ),
      ),
      'Konstanz',
    );
    await expectLater(
      const Expression<num>.raw(['concat', 'a', 'b']).evaluate(),
      throwsArgumentError,
    );
  });
}
