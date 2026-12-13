import 'package:flutter/services.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Lake Constance as a filled polygon, darker under the mouse.
@immutable
class FillLayerPage extends StatefulWidget {
  const FillLayerPage({super.key});

  @override
  State<FillLayerPage> createState() => _FillLayerPageState();
}

class _FillLayerPageState extends State<FillLayerPage> {
  static const _layerId = 'lake-constance';
  static const _sourceId = 'lake-constance';

  MapController? _controller;
  String _status = 'Tap the map.';

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'A fill layer draws the polygons of a GeoJSON source. Feature state '
        'darkens the lake under the mouse; a query tells whether a tap hit '
        'it.',
      ),
      options: [OptionStatus(_status)],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.positron,
          initCamera: CameraUpdate.position(
            zoom: 9.3,
            center: Geographic(lon: 9.35, lat: 47.62),
          ),
        ),
        onMapCreated: (controller) => _controller = controller,
        onStyleLoaded: _onStyleLoaded,
        onClick: (event) async {
          final features = await _controller?.queryRenderedFeatures(
            .point(event.screenPoint),
            layerIds: [_layerId],
          );
          if (!mounted || features == null) return;
          setState(
            () => _status = features.isEmpty
                ? 'Tapped outside of Lake Constance.'
                : 'Tapped on Lake Constance.',
          );
        },
        children: const [SourceAttribution()],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    final geojson = await rootBundle.loadString(
      'assets/geojson/lake-constance.json',
    );
    await style.sources.add(
      GeoJsonSource.data(id: _sourceId, data: .text(geojson)),
    );
    await style.layers.add(
      FillStyleLayer(
        id: _layerId,
        sourceId: _sourceId,
        // Darker while the mouse is over the lake: the feature state changes
        // the color without touching the data of the source.
        color: .select([
          (
            Expression.equal(.featureState('hover'), const .literal(true)),
            const .literal(Color(0xFF285DAA)),
          ),
        ], fallback: const .literal(Color(0xFF95BEFA))),
        opacity: const .literal(0.7),
        outlineColor: const .literal(Color(0xFF285DAA)),
        onEnter: (event) =>
            style.sources.setFeatureState(.of(event.feature), {'hover': true}),
        onLeave: (event) =>
            style.sources.setFeatureState(.of(event.feature), {'hover': false}),
      ),
    );
  }
}
