import 'package:flutter/services.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Lines and multi-lines of GeoJSON sources.
@immutable
class LineLayerPage extends StatefulWidget {
  const LineLayerPage({super.key});

  @override
  State<LineLayerPage> createState() => _LineLayerPageState();
}

class _LineLayerPageState extends State<LineLayerPage> {
  MapController? _controller;
  final _layers = <LineStyleLayer>[];
  var _width = 4.0;
  var _dashed = false;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'A line layer draws the lines of a source. Its paint properties '
        'change on the map as soon as they are set.',
      ),
      options: [
        OptionButtons(
          children: [
            OutlinedButton(
              onPressed: () => _controller?.animateCamera(
                const CameraUpdate.position(
                  center: Geographic(lon: 9.17, lat: 47.9),
                  zoom: 8.5,
                ),
              ),
              child: const Text('Line'),
            ),
            OutlinedButton(
              onPressed: () => _controller?.animateCamera(
                const CameraUpdate.position(
                  center: Geographic(lon: 19.6, lat: 49.5),
                  zoom: 7,
                ),
              ),
              child: const Text('Multi-line'),
            ),
          ],
        ),
        OptionSlider(
          label: 'Width',
          value: _width,
          min: 1,
          max: 12,
          format: (value) => '${value.round()} px',
          onChanged: (value) {
            setState(() => _width = value);
            for (final layer in _layers) {
              layer.width = .literal(value);
            }
          },
        ),
        OptionSwitch(
          label: 'Dashed',
          value: _dashed,
          onChanged: (value) {
            setState(() => _dashed = value);
            for (final layer in _layers) {
              layer.dasharray = value ? const .literal([2, 1]) : null;
            }
          },
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.positron,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: 9.17, lat: 47.9),
            zoom: 8.5,
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        onMapCreated: (controller) => _controller = controller,
        children: const [SourceAttribution()],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    final line = await rootBundle.loadString('assets/geojson/path.json');
    final multiLine = await rootBundle.loadString(
      'assets/geojson/multiline-path.json',
    );
    await style.sources.add(GeoJsonSource.data(id: 'line', data: .text(line)));
    await style.sources.add(
      GeoJsonSource.data(
        id: 'multi-line',
        data: .text(multiLine),
        tolerance: 0,
      ),
    );
    _layers
      ..clear()
      ..addAll([
        for (final source in ['line', 'multi-line'])
          LineStyleLayer(
            id: source,
            sourceId: source,
            color: const .literal(Color(0xFF285DAA)),
            width: .literal(_width),
            dasharray: _dashed ? const .literal([2, 1]) : null,
            cap: const .literal(.round),
            join: const .literal(.round),
          ),
      ]);
    for (final layer in _layers) {
      await style.layers.add(layer);
    }
  }
}
