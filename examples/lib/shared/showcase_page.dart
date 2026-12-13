import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/app/kiosk/scene_player.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:maplibre_example/shared/showcase.dart';
import 'package:material_ui/material_ui.dart';

/// The page of a [Showcase]: its map, and its scenes in the info panel to
/// pick from or to play as a tour.
class ShowcasePage extends StatefulWidget {
  const ShowcasePage({required this.showcase, super.key});

  final Showcase showcase;

  @override
  State<ShowcasePage> createState() => _ShowcasePageState();
}

class _ShowcasePageState extends State<ShowcasePage> {
  late final ScenePlayer _player = ScenePlayer(
    holds: [
      [for (final scene in widget.showcase.scenes) scene.hold],
    ],
  );

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _player,
      builder: (context, _) {
        final theme = Theme.of(context);
        return ExampleScaffold(
          body: Listener(
            onPointerDown: (_) => _player.interact(),
            onPointerSignal: (_) => _player.interact(),
            child: widget.showcase.map(_player.scene),
          ),
          options: [
            OptionSwitch(
              label: 'Play as a tour',
              subtitle: _player.paused
                  ? 'Paused while you use the map'
                  : 'Moves on to the next scene by itself',
              value: _player.playing,
              onChanged: (play) => play ? _player.play() : _player.stop(),
            ),
            const OptionHeading('Scenes'),
            for (final (i, scene) in widget.showcase.scenes.indexed)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                selected: i == _player.scene,
                selectedTileColor: theme.colorScheme.secondaryContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
                title: Text(scene.title),
                subtitle: Text(scene.caption),
                onTap: () => _player.select(i),
              ),
          ],
        );
      },
    );
  }
}
