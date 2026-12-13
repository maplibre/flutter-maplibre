import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/map_styles.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Switches between styles of several tile providers.
@immutable
class MapStylesPage extends StatefulWidget {
  const MapStylesPage({super.key});

  @override
  State<MapStylesPage> createState() => _MapStylesPageState();
}

class _MapStylesPageState extends State<MapStylesPage> {
  MapStyles _style = MapStyles.openMapTilesLiberty;
  var _globe = true;
  StyleController? _controller;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'The map loads the new style when MapOptions.style changes. Styles '
        'with a key need your own key in your app.',
      ),
      options: [
        DropdownMenu<MapStyles>(
          label: const Text('Style'),
          initialSelection: _style,
          expandedInsets: EdgeInsets.zero,
          dropdownMenuEntries: [
            for (final style in MapStyles.values)
              DropdownMenuEntry(value: style, label: style.name),
          ],
          onSelected: (style) {
            if (style != null) setState(() => _style = style);
          },
        ),
        OptionSwitch(
          label: 'Globe',
          value: _globe,
          onChanged: (value) {
            setState(() => _globe = value);
            _applyProjection();
          },
        ),
      ],
      body: MapLibreMap(
        options: MapOptions(
          style: _style.style,
          initCamera: const CameraUpdate.position(
            center: Geographic(lon: 9.17, lat: 47.68),
            zoom: 2,
          ),
        ),
        onStyleLoaded: (style) {
          _controller = style;
          _applyProjection();
        },
        children: const [MapScalebar(), SourceAttribution(), MapCompass()],
      ),
    );
  }

  /// Every style that loads starts with its own projection.
  void _applyProjection() => _controller?.setProjection(
    .literal(_globe ? MapProjection.globe : MapProjection.mercator),
  );
}
