import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/maplibre_plugin.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

void main() {
  setUpAll(MapLibrePluginNative.registerWith);

  test('evaluates numbers at a zoom level', () async {
    final width = Expression.interpolate<num>(const .linear(), .zoom(), {
      0: const .literal(1),
      10: const .literal(11),
    });
    expect(await width.evaluate(zoom: 5), 6);
    expect(await width.cast<double>().evaluate(zoom: 0), 1.0);
    expect(await width.cast<int>().evaluate(zoom: 10), 11);
  });

  test('evaluates colors', () async {
    final color = Expression.interpolate<Color>(const .linear(), .zoom(), {
      0: const .literal(Color(0xff0000ff)),
      10: const .literal(Color(0xffff0000)),
    });
    expect(await color.evaluate(zoom: 0), const Color(0xff0000ff));
    expect(await color.evaluate(zoom: 10), const Color(0xffff0000));
  });

  test('reads the feature, its state and the global state', () async {
    const feature = Feature(
      id: 7,
      geometry: Point(Geographic(lon: 1, lat: 2)),
      properties: {'name': 'Konstanz', 'population': 85000},
    );
    expect(
      await Expression.get('name').asString().evaluate(feature: feature),
      'Konstanz',
    );
    expect(
      await (Expression.get('population').asNumber() > const .literal(50000))
          .evaluate(feature: feature),
      isTrue,
    );
    expect(
      await Expression.featureState('hover')
          .asBoolean()
          .evaluate(featureState: {'hover': true}),
      isTrue,
    );
    expect(
      await Expression.globalState('units')
          .asString()
          .evaluate(globalState: {'units': 'metric'}),
      'metric',
    );
  });

  test('reads lists and offsets', () async {
    expect(await const Expression<List<num>>.literal([1, 2, 3]).evaluate(), [
      1,
      2,
      3,
    ]);
    expect(
      await const Expression<Offset>.literal(Offset(1, -2)).evaluate(),
      const Offset(1, -2),
    );
  });

  test('rejects an expression that has the wrong type', () async {
    await expectLater(
      const Expression<num>.raw(['concat', 'a', 'b']).evaluate(),
      throwsArgumentError,
    );
  });

  test('rejects an expression that needs a missing input', () async {
    await expectLater(
      Expression.get('population').asNumber().evaluate(),
      throwsArgumentError,
    );
  });
}
