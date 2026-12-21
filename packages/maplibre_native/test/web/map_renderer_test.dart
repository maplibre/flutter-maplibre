@TestOn('browser')
library;

import 'dart:convert';

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_native/src/web/map_renderer.dart';
import 'package:maplibre_native/src/web/mln/runtime.dart';

const _style = '''
{
  "version": 8,
  "sources": {},
  "layers": [
    {"id": "background", "type": "background", "paint": {"background-color": "#ff0000"}}
  ]
}
''';

// Loads the WebAssembly runtime from the CDN, as an app does.
void main() {
  // The canvas draws a frame in the same browser frame as the widgets that
  // follow its camera only if the frame renders, and is reported, while
  // Flutter's frame runs its transient callbacks, before it builds.
  testWidgets('renders and reports each frame within a Flutter frame', (
    tester,
  ) async {
    final phases = <SchedulerPhase>[];
    final renderer = (await tester.runAsync(
      () => MapRenderer.create(
        extent: const LogicalExtent(width: 64, height: 48, scaleFactor: 1),
        localIdeographs: false,
        setUp: (map) => map.setStyle(JsonDocument.text(jsonDecode(_style))),
        onFrameShown: (_) =>
            phases.add(SchedulerBinding.instance.schedulerPhase),
      ),
    ))!;
    addTearDown(() => tester.runAsync(renderer.dispose));
    // Pumps far more often than the browser's animation frames, so that
    // the Flutter frame runs before the renderer's fallback to them would.
    final stopwatch = Stopwatch()..start();
    while (phases.length < 2 &&
        stopwatch.elapsed < const Duration(minutes: 1)) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
    expect(phases, isNotEmpty);
    expect(phases, everyElement(SchedulerPhase.transientCallbacks));
  });
}
