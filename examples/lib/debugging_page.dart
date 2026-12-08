import 'dart:async';

import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';

@immutable
class DebuggingPage extends StatefulWidget {
  const DebuggingPage({super.key});

  static const location = '/debugging';

  @override
  State<DebuggingPage> createState() => _DebuggingPageState();
}

/// Lists the messages of [MapLibreLog] below the map, and dumps the map's
/// debug logs into it.
class _DebuggingPageState extends State<DebuggingPage> {
  MapController? _controller;
  final _messages = <MapLogMessage>[];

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debugging'),
        actions: [
          IconButton(
            tooltip: 'Dump debug logs',
            icon: const Icon(Icons.bug_report),
            onPressed: () => unawaited(_controller?.dumpDebugLogs()),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: MapLibreMap(
              options: const MapOptions(
                initCamera: CameraUpdate.position(
                  center: Geographic(lon: 9.17, lat: 47.68),
                  zoom: 7,
                ),
              ),
              onMapCreated: (controller) => _controller = controller,
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return ListTile(
                  dense: true,
                  leading: Icon(switch (message.severity) {
                    MapLogSeverity.info => Icons.info_outline,
                    MapLogSeverity.warning => Icons.warning_amber,
                    MapLogSeverity.error => Icons.error_outline,
                  }),
                  title: Text(message.message),
                  subtitle: Text(message.category.name),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
