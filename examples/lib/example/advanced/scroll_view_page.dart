import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:material_ui/material_ui.dart';

/// Maps in a list that scrolls.
@immutable
class ScrollViewPage extends StatelessWidget {
  const ScrollViewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExampleScaffold(
      info: const Text(
        'The first map takes every drag that starts on it, as it can pan, and '
        'the scroll wheel zooms it. The second map turns its gestures off, so '
        'drags and the scroll wheel scroll the list over it.',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (var i = 0; i < 3; i++) _Paragraph(i),
          Text('An interactive map', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const _MapCard(
            options: MapOptions(
              style: ExampleData.liberty,
              initCamera: CameraUpdate.position(
                center: Geographic(lon: 9.17, lat: 47.66),
                zoom: 11,
              ),
            ),
          ),
          for (var i = 3; i < 6; i++) _Paragraph(i),
          Text('A static map', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const _MapCard(
            options: MapOptions(
              style: ExampleData.positron,
              initCamera: CameraUpdate.position(
                center: Geographic(lon: 9.48, lat: 47.65),
                zoom: 10,
              ),
              movements: .none(),
              gestures: .none(),
            ),
          ),
          for (var i = 6; i < 10; i++) _Paragraph(i),
        ],
      ),
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({required this.options});

  final MapOptions options;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 320,
        child: MapLibreMap(
          options: options,
          children: const [SourceAttribution()],
        ),
      ),
    ),
  );
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.index);

  final int index;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Text(
      'Paragraph ${index + 1}. Lake Constance lies where Germany, Austria '
      'and Switzerland meet. The Rhine flows into it near Bregenz and leaves '
      'it at Stein am Rhein, on its way to the North Sea. Scroll past the '
      'maps to see how they share the gestures with the list.',
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}
