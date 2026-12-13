import 'dart:math';

import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Moves an app layer between the layers of the style and changes the
/// layers of the style.
@immutable
class LayerOrderPage extends StatefulWidget {
  const LayerOrderPage({super.key});

  @override
  State<LayerOrderPage> createState() => _LayerOrderPageState();
}

enum _Position { top, belowLabels, belowRoads, belowWater }

class _LayerOrderPageState extends State<LayerOrderPage> {
  StyleController? _style;
  _Position _position = .belowLabels;
  var _waterColor = const Color(0xFFA0C8F0);
  var _buildings = true;
  var _layerCount = 0;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        "The blue area is the app's own fill layer. layers.move places it "
        'above or below layers of the style, such as below the first symbol '
        'layer so that labels stay readable. The layers of the style are '
        'controllers too: their visibility and paint change in place.',
      ),
      options: [
        OptionChoice<_Position>(
          label: 'Area',
          values: const {
            _Position.top: 'On top',
            _Position.belowLabels: 'Below labels',
            _Position.belowRoads: 'Below roads',
            _Position.belowWater: 'Below water',
          },
          selected: _position,
          onChanged: (value) {
            setState(() => _position = value);
            final style = _style;
            if (style != null) {
              style.layers.move('area', belowLayerId: _below(style));
            }
          },
        ),
        const OptionHeading('Layers of the style'),
        OptionSwitch(
          label: 'Buildings',
          value: _buildings,
          onChanged: (value) {
            setState(() => _buildings = value);
            _style?.batch(() {
              for (final id in ['building', 'building-3d']) {
                _style?.layers[id]?.visible = value;
              }
            });
          },
        ),
        OptionChoice<Color>(
          label: 'Water',
          values: {
            const Color(0xFFA0C8F0): 'Blue',
            const Color(0xFF285DAA): 'Brand',
            const Color(0xFF1B2333): 'Dark',
          },
          selected: _waterColor,
          onChanged: (value) {
            setState(() => _waterColor = value);
            _style?.layers.get<FillStyleLayer>('water')?.color = .literal(
              value,
            );
          },
        ),
        OptionStatus('The style has $_layerCount layers.'),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.liberty,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: 9.175, lat: 47.664),
            zoom: 13.5,
          ),
        ),
        onStyleLoaded: _onStyleLoaded,
        children: const [SourceAttribution()],
      ),
    );
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    _style = style;
    await style.sources.add(
      GeoJsonSource.data(
        id: 'area',
        data: .json({
          'type': 'Polygon',
          'coordinates': [
            [
              // A circle of about 1.5 km around Konstanz.
              for (var i = 0; i <= 64; i++)
                [
                  9.175 + 0.02 * cos(i / 64 * 2 * pi),
                  47.664 + 0.0135 * sin(i / 64 * 2 * pi),
                ],
            ],
          ],
        }),
      ),
    );
    await style.layers.add(
      FillStyleLayer(
        id: 'area',
        sourceId: 'area',
        color: const .literal(Color(0xFF285DAA)),
        opacity: const .literal(0.5),
      ),
      belowLayerId: _below(style),
    );
    if (mounted) setState(() => _layerCount = style.layers.length);
  }

  /// The id of the layer that the area goes below, or null for the top.
  String? _below(StyleController style) => switch (_position) {
    _Position.top => null,
    _Position.belowLabels =>
      style.layers.whereType<SymbolStyleLayer>().firstOrNull?.id,
    _Position.belowRoads => 'tunnel_motorway_link_casing',
    _Position.belowWater => 'water',
  };
}
