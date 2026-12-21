import 'dart:async';
import 'dart:convert';

import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// A map whose style and GeoJSON the app serves on the `app://` scheme with
/// [MapLibreNetwork.resourceProvider].
@immutable
class ResourceProviderPage extends StatefulWidget {
  const ResourceProviderPage({super.key});

  @override
  State<ResourceProviderPage> createState() => _ResourceProviderPageState();
}

class _ResourceProviderPageState extends State<ResourceProviderPage> {
  static const _center = Geographic(lon: 18.42, lat: -33.93);

  /// The style: imagery from the network, and a grid from the app.
  static final Map<String, Object> _style = {
    'version': 8,
    'sources': {
      'imagery': {
        'type': 'raster',
        'tiles': [ExampleData.imageryTiles],
        'tileSize': 512,
        'maxzoom': ExampleData.imageryMaxZoom,
        'attribution': ExampleData.imageryAttribution,
      },
      'grid': {'type': 'geojson', 'data': 'app://grid.json'},
    },
    'layers': [
      {'id': 'imagery', 'type': 'raster', 'source': 'imagery'},
      {
        'id': 'grid',
        'type': 'line',
        'source': 'grid',
        'paint': {'line-color': '#95BEFA', 'line-width': 1.5},
      },
    ],
  };

  final _served = <String>[];

  @override
  void initState() {
    super.initState();
    MapLibreNetwork.resourceProvider = ResourceProvider(
      routes: const [ResourceRoute(urlPrefix: 'app://')],
      callback: _serve,
    );
  }

  @override
  void dispose() {
    MapLibreNetwork.resourceProvider = null;
    super.dispose();
  }

  /// Serves the style and the grid. The imagery tiles match no route, so
  /// they load from the network as usual.
  Future<ResourceResponse> _serve(ResourceRequest request) async {
    // A request can start while the app builds, so rebuild afterwards.
    unawaited(
      Future.microtask(() {
        if (mounted) setState(() => _served.add(request.url));
      }),
    );
    return switch (request.url) {
      'app://style.json' => .bytes(utf8.encode(jsonEncode(_style))),
      'app://grid.json' => .bytes(utf8.encode(jsonEncode(_grid()))),
      _ => const .notFound(),
    };
  }

  /// Lines every 0.02° around [_center], generated in Dart.
  static Map<String, Object> _grid() {
    const step = 0.02;
    const count = 10;
    final west = _center.lon - step * count;
    final east = _center.lon + step * count;
    final south = _center.lat - step * count;
    final north = _center.lat + step * count;
    return {
      'type': 'FeatureCollection',
      'features': [
        for (var i = -count; i <= count; i++) ...[
          _line([
            [_center.lon + step * i, south],
            [_center.lon + step * i, north],
          ]),
          _line([
            [west, _center.lat + step * i],
            [east, _center.lat + step * i],
          ]),
        ],
      ],
    };
  }

  static Map<String, Object> _line(List<List<double>> coordinates) => {
    'type': 'Feature',
    'properties': <String, Object>{},
    'geometry': {'type': 'LineString', 'coordinates': coordinates},
  };

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'MapLibreNetwork.resourceProvider answers the requests of its routes '
        'from Dart. Here the app serves the style and the grid on the '
        'app:// scheme, while the imagery loads from the network.',
      ),
      options: [
        const OptionHeading('Served by the app'),
        for (final url in _served) OptionStatus(url),
      ],
      body: const MapLibreMap(
        options: MapOptions(
          style: MapStyle.url('app://style.json'),
          initCamera: CameraUpdate.position(center: _center, zoom: 11),
        ),
        children: [SourceAttribution()],
      ),
    );
  }
}
