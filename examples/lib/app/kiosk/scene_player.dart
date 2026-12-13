import 'dart:async';

import 'package:flutter/foundation.dart';

/// Plays the scenes of one or more showcases in turn, and pauses while the
/// user interacts.
///
/// [holds] has, per showcase, how long each of its scenes shows. After the
/// last scene of a showcase the player goes on with the first scene of the
/// next one, and after the last showcase with the first again.
class ScenePlayer extends ChangeNotifier {
  ScenePlayer({
    required this.holds,
    this.idle = const Duration(seconds: 15),
    int showcase = 0,
  }) : assert(
         holds.isNotEmpty && holds.every((s) => s.isNotEmpty),
         'Every showcase needs a scene.',
       ),
       _showcase = showcase.clamp(0, holds.length - 1);

  /// How long each scene shows, per showcase.
  final List<List<Duration>> holds;

  /// How long the player waits after the last interaction before it plays
  /// on.
  final Duration idle;

  Timer? _timer;

  /// The index of the showcase in [holds] that plays.
  int get showcase => _showcase;
  int _showcase;

  /// The index of the scene in the showcase that plays.
  int get scene => _scene;
  int _scene = 0;

  /// Whether the player moves on to the next scene by itself.
  bool get playing => _playing;
  bool _playing = false;

  /// Whether the player waits for the user to stop interacting.
  bool get paused => _paused;
  bool _paused = false;

  /// Starts to move on from the current scene by itself.
  void play() {
    _playing = true;
    _paused = false;
    _schedule(_holdOfScene);
    notifyListeners();
  }

  /// Stops moving on by itself.
  void stop() {
    _timer?.cancel();
    _playing = false;
    _paused = false;
    notifyListeners();
  }

  /// Reports a user interaction, e.g. a touch on the map. A playing player
  /// pauses and plays on with the next scene once the user did nothing for
  /// [idle].
  void interact() {
    if (!_playing) return;
    final notify = !_paused;
    _paused = true;
    _schedule(idle);
    if (notify) notifyListeners();
  }

  /// Shows [scene] of the current showcase, e.g. one the user picked.
  void select(int scene) {
    _scene = scene.clamp(0, holds[_showcase].length - 1);
    if (_playing) {
      _paused = false;
      _schedule(_holdOfScene);
    }
    notifyListeners();
  }

  /// Moves on to the next scene.
  void next() {
    _paused = false;
    if (_scene + 1 < holds[_showcase].length) {
      _scene++;
    } else {
      _scene = 0;
      _showcase = (_showcase + 1) % holds.length;
    }
    if (_playing) _schedule(_holdOfScene);
    notifyListeners();
  }

  Duration get _holdOfScene => holds[_showcase][_scene];

  void _schedule(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, next);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
