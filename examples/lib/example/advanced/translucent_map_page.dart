import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/app/theme.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// A map with a transparent background over a Flutter widget.
@immutable
class TranslucentMapPage extends StatefulWidget {
  const TranslucentMapPage({super.key});

  @override
  State<TranslucentMapPage> createState() => _TranslucentMapPageState();
}

class _TranslucentMapPageState extends State<TranslucentMapPage> {
  var _globe = true;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'The style has no background layer and transparent water, so the '
        'widgets behind the map show through.',
      ),
      options: [
        OptionSwitch(
          label: 'Globe',
          value: _globe,
          onChanged: (value) => setState(() => _globe = value),
        ),
      ],
      body: Stack(
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Brand.darkBackground, Brand.blue],
              ),
            ),
            child: Center(
              child: Text(
                'A widget behind the map',
                style: TextStyle(
                  fontFamily: Brand.font,
                  fontSize: 32,
                  color: Brand.lightBlue,
                ),
              ),
            ),
          ),
          MapLibreMap(
            key: ValueKey(_globe),
            options: const MapOptions(
              style: MapStyle.asset('assets/styles/translucent_style.json'),
              initCamera: CameraUpdate.position(
                center: Geographic(lon: 9.17, lat: 47.68),
                zoom: 2,
              ),
            ),
            children: const [MapScalebar(), SourceAttribution(), MapCompass()],
            onStyleLoaded: (style) {
              if (_globe) style.setProjection(const .literal(.globe));
            },
          ),
        ],
      ),
    );
  }
}
