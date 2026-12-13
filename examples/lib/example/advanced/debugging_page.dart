import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the messages of the map log, [MapLibreLog].
@immutable
class DebuggingPage extends StatefulWidget {
  const DebuggingPage({super.key});

  @override
  State<DebuggingPage> createState() => _DebuggingPageState();
}

class _DebuggingPageState extends State<DebuggingPage> {
  final _messages = <MapLogMessage>[];
  var _brokenSource = false;

  @override
  void initState() {
    super.initState();
    MapLibreLog.onMessage = (message) {
      if (!mounted) return;
      setState(() {
        _messages.insert(0, message);
        if (_messages.length > 200) _messages.removeLast();
      });
    };
  }

  @override
  void dispose() {
    MapLibreLog.onMessage = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'MapLibreLog.onMessage receives the warnings and errors of the map, '
        'such as tiles that fail to load or style changes that the map '
        'rejects. Add a source with a broken URL to see one.',
      ),
      options: [
        OptionSwitch(
          label: 'Broken source',
          subtitle: 'Tiles from a host that does not exist',
          value: _brokenSource,
          onChanged: (value) => setState(() => _brokenSource = value),
        ),
        OptionHeading('${_messages.length} messages'),
        for (final message in _messages.take(50))
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(switch (message.severity) {
              MapLogSeverity.info => Icons.info_outline,
              MapLogSeverity.warning => Icons.warning_amber,
              MapLogSeverity.error => Icons.error_outline,
            }),
            title: Text(message.message),
            subtitle: Text(message.category.name),
          ),
      ],
      body: MapLibreMap(
        key: ValueKey(_brokenSource),
        options: const MapOptions(
          style: ExampleData.positron,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: 9.17, lat: 47.68),
            zoom: 7,
          ),
        ),
        onStyleLoaded: (style) async {
          if (!_brokenSource) return;
          await style.sources.add(
            const RasterSource.tiles(
              id: 'broken',
              tiles: ['https://tiles.invalid/{z}/{x}/{y}.png'],
            ),
          );
          await style.layers.add(
            RasterStyleLayer(id: 'broken', sourceId: 'broken'),
          );
        },
        children: const [SourceAttribution()],
      ),
    );
  }
}
