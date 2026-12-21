import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart';

import 'shared/recording_style_backend.dart';

final class _Plugin extends MapLibrePlugin {
  const _Plugin(this.name, {this.entryPoint});

  @override
  final String name;

  @override
  final int? entryPoint;

  @override
  Map<String, PluginLayerFactory> get layerTypes => {
    '$name-layer': _TestLayer.fromJson,
  };
}

/// A plugin that registers only native code with a source type.
final class _SourcePlugin extends MapLibrePlugin with NativeRegistrationPlugin {
  const _SourcePlugin();

  @override
  String get name => 'source';

  @override
  bool get isIncluded => true;

  @override
  Set<String> get sourceTypes => const {'native-points'};

  @override
  void registerNative(NativeRegistration registration) {}
}

final class _TestLayer extends PluginStyleLayer {
  _TestLayer({required super.id, super.sourceId, Expression<Color>? color}) {
    this.color = color;
  }

  _TestLayer.fromJson(super.json) : super.fromJson();

  @override
  String get type => 'test-layer';

  @override
  Set<String> get layoutProperties => const {'test-size'};

  Expression<Color> get color =>
      property('test-color', const Literal(Color(0xFFFF0000)));

  set color(Expression<Color>? value) => setProperty('test-color', value);

  Expression<num> get size => property('test-size', const Literal(1));

  set size(Expression<num>? value) => setProperty('test-size', value);
}

void main() {
  tearDown(PlatformRegistry.reset);

  group('MapLibreRegistry.addPlugin', () {
    test('keeps the plugins in order', () {
      const a = _Plugin('a', entryPoint: 1);
      const b = _Plugin('b');
      MapLibreRegistry.addPlugin(a);
      MapLibreRegistry.addPlugin(b);
      expect(PlatformRegistry.plugins, [a, b]);
      expect(a.isAvailable, isTrue);
      expect(b.isAvailable, isFalse);
    });

    test('rejects a plugin twice and taken layer types', () {
      const a = _Plugin('a');
      MapLibreRegistry.addPlugin(a);
      expect(() => MapLibreRegistry.addPlugin(a), throwsArgumentError);
      const copy = _Plugin('a', entryPoint: 2);
      expect(() => MapLibreRegistry.addPlugin(copy), throwsArgumentError);
    });

    test('reports a plugin that failed to load as unavailable', () {
      const a = _Plugin('a', entryPoint: 1);
      MapLibreRegistry.addPlugin(a);
      PlatformRegistry.markFailed(a);
      expect(PlatformRegistry.hasFailed(a), isTrue);
      expect(a.isAvailable, isFalse);
      PlatformRegistry.reset();
      expect(a.isAvailable, isTrue);
    });

    test('reads the sources of a plugin source type as PluginSource', () {
      MapLibreRegistry.addPlugin(const _SourcePlugin());
      expect(const _SourcePlugin().isAvailable, isTrue);
      expect(
        Source.fromJson('s', const {'type': 'native-points', 'unit': 'ft'}),
        isA<PluginSource>()
            .having((s) => s.type, 'type', 'native-points')
            .having((s) => s.options, 'options', {'unit': 'ft'}),
      );
    });

    test('rejects taken plugin source types', () {
      MapLibreRegistry.addSourceType(
        SourceType.raster(
          name: 'native-points',
          fetchTile: (_) => const .empty(),
        ),
      );
      expect(
        () => MapLibreRegistry.addPlugin(const _SourcePlugin()),
        throwsArgumentError,
      );
      PlatformRegistry.reset();
      MapLibreRegistry.addPlugin(const _SourcePlugin());
      expect(
        () => MapLibreRegistry.addSourceType(
          SourceType.raster(
            name: 'native-points',
            fetchTile: (_) => const .empty(),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('takes no plugin once built', () {
      PlatformRegistry.build();
      expect(
        () => MapLibreRegistry.addPlugin(const _Plugin('a')),
        throwsStateError,
      );
    });
  });

  group('PluginStyleLayer', () {
    test('reads the layers of a plugin type as its class', () {
      MapLibreRegistry.addPlugin(const _Plugin('test'));
      final layer = StyleLayer.fromJson({
        'id': 'l',
        'type': 'test-layer',
        'source': 's',
        'paint': {'test-color': 'rgba(0, 0, 255, 1)'},
      });
      expect(layer, isA<_TestLayer>());
      layer as _TestLayer;
      expect(layer.sourceId, 's');
      expect(layer.color, const Literal(Color(0xFF0000FF)));
      expect(layer.size, const Literal<num>(1));
    });

    test('reads other unknown types as UnknownStyleLayer', () {
      expect(
        StyleLayer.fromJson({'id': 'l', 'type': 'test-layer'}),
        isA<UnknownStyleLayer>(),
      );
    });

    test('writes typed properties to layout and paint', () async {
      final backend = RecordingStyleBackend();
      final layers = StyleLayers(backend, sources: StyleSources(backend));
      final layer = _TestLayer(
        id: 'l',
        color: const Literal(Color(0xFF00FF00)),
      );
      expect(layer.toJson(), {
        'id': 'l',
        'type': 'test-layer',
        'paint': {'test-color': '#00ff00'},
      });
      await layers.add(layer);
      layer.size = const Literal(3);
      expect(backend.calls.last, 'setLayout l test-size 3');
    });

    test('keep the source they use', () async {
      final backend = RecordingStyleBackend();
      late StyleLayers layers;
      final sources = StyleSources(backend, layers: () => layers);
      layers = StyleLayers(backend, sources: sources);
      await expectLater(
        layers.add(_TestLayer(id: 'l', sourceId: 'missing')),
        throwsArgumentError,
      );
      await sources.add(const GeoJsonSource.url(id: 's', url: 'https://s'));
      await layers.add(_TestLayer(id: 'l', sourceId: 's'));
      await expectLater(sources.remove('s'), throwsStateError);
      await layers.remove('l');
      await sources.remove('s');
      expect(sources['s'], isNull);
    });
  });
}
