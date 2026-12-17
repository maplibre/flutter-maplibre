import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const points = [
    Feature(geometry: Point(Geographic(lon: 0, lat: 0))),
    Feature(geometry: Point(Geographic(lon: 12.4, lat: -4))),
  ];

  group('Layer', () {
    test('compares its features by identity', () {
      const layer = CircleLayer(points: points, radius: .literal(3));
      expect(layer, const CircleLayer(points: points, radius: .literal(3)));
      expect(
        layer,
        isNot(const CircleLayer(points: points, radius: .literal(4))),
      );
      // An equal, but new list counts as a change.
      expect(
        layer,
        isNot(CircleLayer(points: List.of(points), radius: const .literal(3))),
      );
    });
  });

  group('CircleLayer', () {
    const layer = CircleLayer(
      points: points,
      radius: .literal(10),
      color: .literal(Color(0x80FF0000)),
      blur: .literal(0.5),
      strokeWidth: .literal(2),
      strokeColor: .literal(Color(0xFF00FF00)),
      minZoom: 3,
      maxZoom: 12,
    );

    test('creates a circle style layer on its source', () {
      final style = layer.createStyleLayer(id: 'layer', sourceId: 'source');
      expect(style, isA<CircleStyleLayer>());
      style as CircleStyleLayer;
      expect(style.id, 'layer');
      expect(style.sourceId, 'source');
      expect(style.minZoom, 3);
      expect(style.maxZoom, 12);
    });

    test('maps its properties to the style spec', () {
      expect(
        layer
            .createStyleLayer(id: 'layer', sourceId: 'source')
            .toJson()['paint'],
        {
          'circle-radius': 10,
          'circle-color': startsWith('rgba(255, 0, 0, 0.5'),
          'circle-blur': 0.5,
          'circle-opacity': 1,
          'circle-stroke-width': 2,
          'circle-stroke-color': '#00ff00',
          'circle-stroke-opacity': 1,
        },
      );
      expect(
        layer.createStyleLayer(id: 'layer', sourceId: 'source').toJson(),
        isNot(contains('layout')),
      );
    });
  });

  group('expressions', () {
    test('reach the style layer for per feature styling', () {
      final layer = CircleLayer(
        points: points,
        radius: Expression.get('size').asNumber(),
        color: Expression.get('color').convertToColor(),
      );
      expect(
        layer
            .createStyleLayer(id: 'layer', sourceId: 'source')
            .toJson()['paint'],
        containsPair('circle-radius', [
          'number',
          ['get', 'size'],
        ]),
      );
      expect(
        layer
            .createStyleLayer(id: 'layer', sourceId: 'source')
            .toJson()['paint'],
        containsPair('circle-color', [
          'to-color',
          ['get', 'color'],
        ]),
      );
    });

    test('compare deeply', () {
      CircleLayer layerOf(String name) =>
          CircleLayer(points: points, radius: Expression.get(name).asNumber());
      expect(layerOf('a'), layerOf('a'));
      expect(layerOf('a').hashCode, layerOf('a').hashCode);
      expect(layerOf('a'), isNot(layerOf('b')));
    });
  });

  group('MarkerLayer', () {
    test('compares its icon', () {
      const pin = MarkerLayer(
        points: points,
        icon: .iconData(Icons.place, color: Colors.red),
      );
      expect(
        pin,
        const MarkerLayer(
          points: points,
          icon: .iconData(Icons.place, color: Colors.red),
        ),
      );
      expect(
        pin,
        isNot(
          const MarkerLayer(
            points: points,
            icon: .iconData(Icons.place, color: Colors.blue),
          ),
        ),
      );
      expect(
        pin.icon,
        const MarkerIcon.iconData(Icons.place, color: Colors.red),
      );
    });

    test('compares its id and anchor', () {
      const layer = CircleLayer(points: points, id: 'a');
      expect(layer, isNot(const CircleLayer(points: points, id: 'b')));
      expect(
        layer,
        isNot(const CircleLayer(points: points, id: 'a', anchor: .bottom())),
      );
      expect(layer.anchor, const LayerAnchor.top());
    });

    const layer = MarkerLayer(
      points: points,
      icon: .named('marker'),
      iconSize: .literal(2),
      iconOpacity: .literal(0.5),
      iconTranslate: .literal(Offset(1, 2)),
      iconAnchor: .literal(IconAnchor.bottomLeft),
      textField: .literal('label'),
      textSize: .literal(23),
      textOpacity: .literal(0.8),
      textColor: .literal(Colors.purple),
      textOffset: .literal(Offset(2, 4)),
      textAllowOverlap: .literal(true),
    );

    test('creates a symbol style layer', () {
      final style = layer.createStyleLayer(id: 'layer', sourceId: 'source');
      expect(style, isA<SymbolStyleLayer>());
    });

    test('maps its layout to the style spec', () {
      final layout =
          layer
                  .createStyleLayer(id: 'layer', sourceId: 'source')
                  .toJson()['layout']!
              as Map;
      expect(layout['icon-size'], 2);
      expect(layout['icon-anchor'], 'bottom-left');
      expect(layout['text-field'], 'label');
      expect(layout['text-size'], 23);
      expect(layout['text-offset'], [2, 4]);
      expect(layout['text-allow-overlap'], isTrue);
    });

    test('maps its paint to the style spec', () {
      final paint =
          layer
                  .createStyleLayer(id: 'layer', sourceId: 'source')
                  .toJson()['paint']!
              as Map;
      expect(paint['icon-opacity'], 0.5);
      expect(paint['icon-translate'], [1, 2]);
      expect(paint['text-opacity'], 0.8);
      expect(paint['text-color'], Colors.purple.toHexString().toLowerCase());
    });

    test('leaves out the icon without an image', () {
      expect(
        const MarkerLayer(points: points)
            .createStyleLayer(id: 'layer', sourceId: 'source')
            .toJson()['layout'],
        isNot(contains('icon-image')),
      );
    });
  });

  group('PolygonLayer', () {
    final layer = PolygonLayer(
      polygons: [
        Feature(
          geometry: Polygon.from(const [
            [
              Geographic(lon: 2, lat: 23.4),
              Geographic(lon: 5.2, lat: 32),
              Geographic(lon: 53, lat: 2),
              Geographic(lon: 2, lat: 23.4),
            ],
          ]),
        ),
      ],
      color: const .literal(Color(0x4000FF00)),
    );

    test('creates a fill style layer', () {
      expect(
        layer.createStyleLayer(id: 'layer', sourceId: 'source'),
        isA<FillStyleLayer>(),
      );
    });

    test('maps its properties to the style spec', () {
      expect(
        layer
            .createStyleLayer(id: 'layer', sourceId: 'source')
            .toJson()['paint'],
        {
          'fill-color': startsWith('rgba(0, 255, 0, 0.2'),
          'fill-opacity': 1,
          'fill-outline-color': '#000000',
        },
      );
    });
  });

  group('PolylineLayer', () {
    final layer = PolylineLayer(
      polylines: [
        Feature(
          geometry: LineString.from(const [
            Geographic(lon: 2, lat: 23.4),
            Geographic(lon: 5.2, lat: 32),
          ]),
        ),
      ],
      color: const .literal(Colors.blue),
      width: const .literal(4),
      gapWidth: const .literal(1),
      blur: const .literal(2),
      dashArray: const .literal([2, 1]),
    );

    test('creates a line style layer', () {
      expect(
        layer.createStyleLayer(id: 'layer', sourceId: 'source'),
        isA<LineStyleLayer>(),
      );
    });

    test('maps its properties to the style spec', () {
      expect(
        layer
            .createStyleLayer(id: 'layer', sourceId: 'source')
            .toJson()['paint'],
        {
          'line-color': Colors.blue.toHexString().toLowerCase(),
          'line-opacity': 1,
          'line-width': 4,
          'line-gap-width': 1,
          'line-blur': 2,
          'line-dasharray': [2, 1],
        },
      );
    });

    test('leaves out the dash array when it has none', () {
      expect(
        PolylineLayer(polylines: layer.list)
            .createStyleLayer(id: 'layer', sourceId: 'source')
            .toJson()['paint'],
        isNot(contains('line-dasharray')),
      );
    });
  });

  group('equality', () {
    // A list that isn't const, so that no two layers are one instance.
    final list = List.of(points);
    final lines = [
      Feature(
        geometry: LineString.from(const [
          Geographic(lon: 0, lat: 0),
          Geographic(lon: 1, lat: 1),
        ]),
      ),
    ];
    final polygons = [
      Feature(
        geometry: Polygon.from(const [
          [
            Geographic(lon: 0, lat: 0),
            Geographic(lon: 1, lat: 0),
            Geographic(lon: 1, lat: 1),
            Geographic(lon: 0, lat: 0),
          ],
        ]),
      ),
    ];

    /// Checks that [layer] equals [same] with the same hash, and differs
    /// from every layer of [changed], each of which changes one property.
    void expectCompares(Layer layer, Layer same, Map<String, Layer> changed) {
      expect(identical(layer, same), isFalse);
      expect(layer, same);
      expect(layer.hashCode, same.hashCode);
      changed.forEach((property, other) {
        expect(layer, isNot(other), reason: property);
        expect(other, isNot(layer), reason: property);
      });
    }

    test('of a marker layer takes every property', () {
      MarkerLayer marker() => MarkerLayer(points: list);
      expectCompares(marker(), marker(), {
        'icon': MarkerLayer(points: list, icon: const .named('pin')),
        'iconAllowOverlap': MarkerLayer(
          points: list,
          iconAllowOverlap: const .literal(true),
        ),
        'iconIgnorePlacement': MarkerLayer(
          points: list,
          iconIgnorePlacement: const .literal(true),
        ),
        'iconOptional': MarkerLayer(
          points: list,
          iconOptional: const .literal(true),
        ),
        'iconSize': MarkerLayer(points: list, iconSize: const .literal(2)),
        'iconRotate': MarkerLayer(points: list, iconRotate: const .literal(9)),
        'iconPadding': MarkerLayer(
          points: list,
          iconPadding: const .literal([3]),
        ),
        'iconKeepUpright': MarkerLayer(
          points: list,
          iconKeepUpright: const .literal(true),
        ),
        'iconOffset': MarkerLayer(
          points: list,
          iconOffset: const .literal(Offset(1, 1)),
        ),
        'textField': MarkerLayer(points: list, textField: const .literal('a')),
        'textFont': MarkerLayer(
          points: list,
          textFont: const .literal(['Other Font']),
        ),
        'textSize': MarkerLayer(points: list, textSize: const .literal(9)),
        'textMaxWidth': MarkerLayer(
          points: list,
          textMaxWidth: const .literal(9),
        ),
        'textLineHeight': MarkerLayer(
          points: list,
          textLineHeight: const .literal(9),
        ),
        'textLetterSpacing': MarkerLayer(
          points: list,
          textLetterSpacing: const .literal(9),
        ),
        'textRadialOffset': MarkerLayer(
          points: list,
          textRadialOffset: const .literal(9),
        ),
        'textMaxAngle': MarkerLayer(
          points: list,
          textMaxAngle: const .literal(9),
        ),
        'textRotate': MarkerLayer(points: list, textRotate: const .literal(9)),
        'textPadding': MarkerLayer(
          points: list,
          textPadding: const .literal(9),
        ),
        'textKeepUpright': MarkerLayer(
          points: list,
          textKeepUpright: const .literal(false),
        ),
        'textOffset': MarkerLayer(
          points: list,
          textOffset: const .literal(Offset(1, 1)),
        ),
        'textAllowOverlap': MarkerLayer(
          points: list,
          textAllowOverlap: const .literal(true),
        ),
        'textIgnorePlacement': MarkerLayer(
          points: list,
          textIgnorePlacement: const .literal(true),
        ),
        'textOptional': MarkerLayer(
          points: list,
          textOptional: const .literal(true),
        ),
        'iconOpacity': MarkerLayer(
          points: list,
          iconOpacity: const .literal(0.5),
        ),
        'iconColor': MarkerLayer(
          points: list,
          iconColor: const .literal(Colors.red),
        ),
        'iconHaloColor': MarkerLayer(
          points: list,
          iconHaloColor: const .literal(Colors.red),
        ),
        'iconHaloWidth': MarkerLayer(
          points: list,
          iconHaloWidth: const .literal(1),
        ),
        'iconHaloBlur': MarkerLayer(
          points: list,
          iconHaloBlur: const .literal(1),
        ),
        'iconTranslate': MarkerLayer(
          points: list,
          iconTranslate: const .literal(Offset(1, 1)),
        ),
        'textOpacity': MarkerLayer(
          points: list,
          textOpacity: const .literal(0.5),
        ),
        'textColor': MarkerLayer(
          points: list,
          textColor: const .literal(Colors.red),
        ),
        'textHaloColor': MarkerLayer(
          points: list,
          textHaloColor: const .literal(Colors.red),
        ),
        'textHaloWidth': MarkerLayer(
          points: list,
          textHaloWidth: const .literal(1),
        ),
        'textHaloBlur': MarkerLayer(
          points: list,
          textHaloBlur: const .literal(1),
        ),
        'textTranslate': MarkerLayer(
          points: list,
          textTranslate: const .literal(Offset(1, 1)),
        ),
        'iconAnchor': MarkerLayer(
          points: list,
          iconAnchor: const .literal(IconAnchor.top),
        ),
        'minZoom': MarkerLayer(points: list, minZoom: 3),
        'points': MarkerLayer(points: List.of(points)),
        'type': CircleLayer(points: list),
      });
    });

    test('of a polyline layer takes every property', () {
      PolylineLayer line() => PolylineLayer(polylines: lines);
      expectCompares(line(), line(), {
        'color': PolylineLayer(
          polylines: lines,
          color: const .literal(Colors.red),
        ),
        'opacity': PolylineLayer(
          polylines: lines,
          opacity: const .literal(0.5),
        ),
        'width': PolylineLayer(polylines: lines, width: const .literal(3)),
        'gapWidth': PolylineLayer(
          polylines: lines,
          gapWidth: const .literal(3),
        ),
        'blur': PolylineLayer(polylines: lines, blur: const .literal(3)),
        'dashArray': PolylineLayer(
          polylines: lines,
          dashArray: const .literal([1, 1]),
        ),
        'maxZoom': PolylineLayer(polylines: lines, maxZoom: 10),
        'polylines': PolylineLayer(polylines: List.of(lines)),
      });
    });

    test('of a polygon layer takes every property', () {
      PolygonLayer polygon() => PolygonLayer(polygons: polygons);
      expectCompares(polygon(), polygon(), {
        'color': PolygonLayer(
          polygons: polygons,
          color: const .literal(Colors.red),
        ),
        'opacity': PolygonLayer(
          polygons: polygons,
          opacity: const .literal(0.5),
        ),
        'outlineColor': PolygonLayer(
          polygons: polygons,
          outlineColor: const .literal(Colors.red),
        ),
        'id': PolygonLayer(polygons: polygons, id: 'area'),
        'polygons': PolygonLayer(polygons: List.of(polygons)),
      });
    });
  });

  group('UserLocation', () {
    test('differs in each of its values and names them', () {
      final time = DateTime.utc(2026, 12, 17);
      UserLocation location({
        Geographic position = const Geographic(lon: 9, lat: 47),
        double? accuracy = 5,
        double? heading = 90,
        DateTime? timestamp,
      }) => UserLocation(
        position: position,
        accuracy: accuracy,
        heading: heading,
        timestamp: timestamp ?? time,
      );
      expect(location(), location());
      expect(location().hashCode, location().hashCode);
      for (final other in [
        location(position: const Geographic(lon: 9, lat: 48)),
        location(accuracy: 6),
        location(accuracy: null),
        location(heading: 180),
        location(timestamp: time.add(const Duration(seconds: 1))),
      ]) {
        expect(location(), isNot(other));
      }
      final text = location().toString();
      expect(text, startsWith('UserLocation('));
      expect(text, contains('accuracy: 5.0'));
      expect(text, contains('heading: 90.0'));
      expect(text, contains('2026-12-17'));
    });
  });
}
