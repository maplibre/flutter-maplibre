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

  test('reads every list type strictly', () async {
    expect(await const Expression<List<int>>.literal([1, 2]).evaluate(), [
      1,
      2,
    ]);
    expect(
      await const Expression<List<bool>>.literal([true, false]).evaluate(),
      [true, false],
    );
    expect(
      await const Expression<List<Offset>>.literal([Offset(1, 2)]).evaluate(),
      [const Offset(1, 2)],
    );
    await expectLater(
      const Expression<List<num>>.raw([
        'literal',
        ['a', 'b'],
      ]).evaluate(),
      throwsArgumentError,
    );
    await expectLater(
      const Expression<List<num>>.literal([1]).cast<Offset>().evaluate(),
      throwsArgumentError,
    );
  });

  test('never rounds an int', () async {
    final width = Expression.interpolate<num>(const .linear(), .zoom(), {
      0: const .literal(1),
      10: const .literal(11),
    });
    expect(await width.cast<int>().evaluate(zoom: 5), 6);
    await expectLater(
      width.cast<int>().evaluate(zoom: 5.5),
      throwsArgumentError,
    );
  });

  test('reads null for a nullable type', () async {
    const feature = Feature(geometry: Point(Geographic(lon: 0, lat: 0)));
    expect(
      await Expression.get('x').cast<num?>().evaluate(feature: feature),
      isNull,
    );
  });

  test('reads the camera', () async {
    const camera = CameraPosition(
      center: Geographic(lon: 0, lat: 0),
      zoom: 4,
      pitch: 30,
      bearing: 0,
    );
    expect(await Expression.pitch().evaluate(camera: camera), 30);
    expect(await Expression.zoom().evaluate(camera: camera), 4);
  });

  test('reads the geometry of a feature for within and distance', () async {
    const feature = Feature(geometry: Point(Geographic(lon: 0.5, lat: 0.5)));
    const square = {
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
    };
    expect(
      await const Expression<bool>.raw(['within', square])
          .evaluate(feature: feature, zoom: 10),
      isTrue,
    );
    final distance = await const Expression<num>.raw([
      'distance',
      {
        'type': 'Point',
        'coordinates': [0, 0],
      },
    ]).evaluate(feature: feature, zoom: 10);
    expect(distance, closeTo(78600, 500));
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
