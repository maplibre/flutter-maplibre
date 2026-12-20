import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/examples.dart';
import 'package:maplibre_example/app/kiosk/scene_player.dart';
import 'package:maplibre_example/app/theme.dart';
import 'package:maplibre_example/shared/showcase.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Tours the showcases with a caption per scene, e.g. embedded on the
/// website. Not in the menu: open it by its URL.
///
/// Any touch, scroll or key stops the tour; it plays on after [idle]
/// without input.
///
/// URL parameters: `showcase` (the id to start with), `idle` (seconds),
/// `captions` (`false` hides them) and `wheel` (`false` leaves the mouse
/// wheel to the page around an embedded kiosk instead of zooming the map).
class KioskPage extends StatefulWidget {
  const KioskPage({
    this.start,
    this.idle = const Duration(seconds: 15),
    this.captions = true,
    this.wheel = true,
    super.key,
  });

  /// Reads the URL parameters.
  factory KioskPage.fromParameters(Map<String, String> parameters) {
    final idle = int.tryParse(parameters['idle'] ?? '');
    return KioskPage(
      start: parameters['showcase'],
      idle: Duration(seconds: idle ?? 15),
      captions: parameters['captions'] != 'false',
      wheel: parameters['wheel'] != 'false',
    );
  }

  static const path = '/kiosk';

  /// The id of the showcase to start with.
  final String? start;
  final Duration idle;
  final bool captions;

  /// Whether the mouse wheel zooms the maps.
  final bool wheel;

  @override
  State<KioskPage> createState() => _KioskPageState();
}

class _KioskPageState extends State<KioskPage> {
  late final ScenePlayer _player = ScenePlayer(
    holds: [
      for (final showcase in kioskShowcases)
        [for (final scene in showcase.scenes) scene.hold],
    ],
    idle: widget.idle,
    showcase: kioskShowcases.indexWhere((s) => s.id == widget.start),
  )..play();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: exampleTheme(Brightness.dark),
      child: SceneInputListener(
        player: _player,
        autofocus: true,
        child: ListenableBuilder(
          listenable: _player,
          builder: (context, _) {
            final showcase = kioskShowcases[_player.showcase];
            return Material(
              color: Brand.darkBackground,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 900),
                      child: KeyedSubtree(
                        key: ValueKey(showcase.id),
                        child: ShowcaseGestures(
                          gestures: widget.wheel
                              ? const MapGestures()
                              : const MapGestures.cooperative(),
                          child: showcase.map(_player.scene, _player.revision),
                        ),
                      ),
                    ),
                  ),
                  if (widget.captions)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: _Caption(
                        showcase: showcase,
                        scene: _player.scene,
                        paused: _player.paused,
                        onOpen: () => _open(showcase),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Opens the page of [showcase], in the whole browser tab if the kiosk is
  /// embedded.
  void _open(Showcase showcase) {
    final path = examplePathOf(showcase);
    if (kIsWeb) {
      launchUrl(Uri.base.replace(fragment: path), webOnlyWindowName: '_top');
    } else {
      context.go(path);
    }
  }
}

class _Caption extends StatelessWidget {
  const _Caption({
    required this.showcase,
    required this.scene,
    required this.paused,
    required this.onOpen,
  });

  final Showcase showcase;
  final int scene;
  final bool paused;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = showcase.scenes[scene];
    final maxWidth = (MediaQuery.sizeOf(context).width - 24).clamp(0.0, 380.0);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Material(
        color: Brand.darkBackground.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 250),
            alignment: Alignment.bottomLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showcase.title.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Brand.lightBlue,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(current.title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(current.caption, style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Row(
                  children: [
                    for (var i = 0; i < showcase.scenes.length; i++)
                      Container(
                        width: i == scene ? 16 : 6,
                        height: 6,
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: i == scene
                              ? Brand.lightBlue
                              : Colors.white.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        paused ? 'Paused, continues when you stop' : '',
                        style: theme.textTheme.labelSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: onOpen,
                      child: const Text('Open in the demo'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
