import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../shared/mocks.dart';
import '../shared/ui_app.dart';

const _camera = CameraPosition(
  center: Geographic(lon: 0, lat: 0),
  zoom: 10,
  bearing: 30,
  pitch: 0,
);

void main() {
  setUpAll(() {
    registerFallbackValue(const CameraUpdate.position());
    registerFallbackValue(const CameraAnimation.ease());
    registerFallbackValue(const Geographic(lon: 0, lat: 0));
  });

  group('UserLocationLayer', () {
    late MockMapController controller;
    late StreamController<UserLocation> locations;
    late StreamController<UserHeading> headings;
    late List<UserLocationTracking> trackingChanges;

    setUp(() {
      controller = MockMapController();
      locations = StreamController<UserLocation>();
      headings = StreamController<UserHeading>();
      trackingChanges = [];
      when(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      ).thenAnswer((_) async => CameraAnimationResult.completed);
      when(() => controller.moveCamera(any())).thenAnswer((_) async {});
      when(controller.getCamera).thenReturn(
        const CameraPosition(
          center: Geographic(lon: 0, lat: 0),
          zoom: 10,
          bearing: 30,
          pitch: 0,
          focus: Alignment(0, -0.5),
        ),
      );
    });

    tearDown(() {
      // A stream that nobody listened to never reports its end.
      unawaited(headings.close());
      return locations.close();
    });

    Future<void> pump(
      WidgetTester tester, {
      UserLocationTracking tracking = UserLocationTracking.none,
      double? trackingZoom,
      Alignment? trackingAlignment,
      UserLocationStyle style = const UserLocationStyle(),
      LayerAnchor anchor = const LayerAnchor.top(),
      ValueChanged<UserLocation>? onClick,
      UserHeadingSource headingSource = UserHeadingSource.automatic,
      Duration animationDuration = Duration.zero,
    }) => tester.pumpWidget(
      App(
        camera: _camera,
        controller: controller,
        children: [
          UserLocationLayer(
            locations: locations.stream,
            headings: headings.stream,
            headingSource: headingSource,
            animationDuration: animationDuration,
            tracking: tracking,
            trackingZoom: trackingZoom,
            trackingAlignment: trackingAlignment,
            onTrackingChanged: trackingChanges.add,
            style: style,
            anchor: anchor,
            onClick: onClick,
          ),
        ],
      ),
    );

    Future<void> add(WidgetTester tester, UserLocation location) async {
      locations.add(location);
      await tester.pump();
    }

    testWidgets('does not move the camera without tracking', (tester) async {
      await pump(tester);
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2)),
      );
      verifyNever(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      );
    });

    testWidgets('tracks the position, zooming once', (tester) async {
      await pump(
        tester,
        tracking: UserLocationTracking.position,
        trackingZoom: 15,
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2), heading: 90),
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 3, lat: 4), heading: 90),
      );
      const duration = Duration(milliseconds: 500);
      verifyInOrder([
        () => controller.animateCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            zoom: 15,
          ),
          animation: const CameraAnimation.fly(duration: duration),
        ),
        () => controller.animateCamera(
          const CameraUpdate.position(center: Geographic(lon: 3, lat: 4)),
          animation: const CameraAnimation.fly(duration: duration),
        ),
      ]);
    });

    testWidgets('tracks the heading', (tester) async {
      await pump(tester, tracking: UserLocationTracking.positionAndHeading);
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2), heading: 90),
      );
      verify(
        () => controller.animateCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            bearing: 90,
          ),
          animation: any(named: 'animation'),
        ),
      ).called(1);
    });

    testWidgets('moves to the last location when tracking starts', (
      tester,
    ) async {
      await pump(tester);
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2)),
      );
      await pump(tester, tracking: UserLocationTracking.position);
      verify(
        () => controller.animateCamera(
          const CameraUpdate.position(center: Geographic(lon: 1, lat: 2)),
          animation: any(named: 'animation'),
        ),
      ).called(1);
    });

    testWidgets('keeps the location at the tracking alignment', (tester) async {
      await pump(
        tester,
        tracking: UserLocationTracking.position,
        trackingAlignment: const Alignment(0, 0.5),
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2)),
      );
      verify(
        () => controller.animateCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            focus: Alignment(0, 0.5),
          ),
          animation: any(named: 'animation'),
        ),
      ).called(1);

      // A new alignment follows the location again.
      await pump(
        tester,
        tracking: UserLocationTracking.position,
        trackingAlignment: const Alignment(-0.5, 0),
      );
      verify(
        () => controller.animateCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            focus: Alignment(-0.5, 0),
          ),
          animation: any(named: 'animation'),
        ),
      ).called(1);

      // Without the alignment, the focus of the app comes back.
      await pump(tester, tracking: UserLocationTracking.position);
      verify(
        () => controller.animateCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            focus: Alignment(0, -0.5),
          ),
          animation: any(named: 'animation'),
        ),
      ).called(1);
    });

    testWidgets('tracks north up', (tester) async {
      await pump(tester, tracking: UserLocationTracking.positionNorthUp);
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2), heading: 90),
      );
      verify(
        () => controller.animateCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            bearing: 0,
          ),
          animation: any(named: 'animation'),
        ),
      ).called(1);
    });

    testWidgets('turns with the compass while the course is unknown', (
      tester,
    ) async {
      await pump(tester, tracking: UserLocationTracking.positionAndHeading);
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2)),
      );
      headings.add(const UserHeading(heading: 45, accuracy: 10));
      await tester.pump();
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2), heading: 90),
      );
      // A new position flies there, a new heading only turns the camera.
      verifyInOrder([
        () => controller.animateCamera(
          const CameraUpdate.position(center: Geographic(lon: 1, lat: 2)),
          animation: any(named: 'animation'),
        ),
        () => controller.moveCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            bearing: 45,
          ),
        ),
        () => controller.moveCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            bearing: 90,
          ),
        ),
      ]);
      verifyNever(
        () => controller.animateCamera(
          any(
            that: isNot(
              const CameraUpdate.position(center: Geographic(lon: 1, lat: 2)),
            ),
          ),
          animation: any(named: 'animation'),
        ),
      );

      // Only the compass.
      clearInteractions(controller);
      await pump(
        tester,
        tracking: UserLocationTracking.positionAndHeading,
        headingSource: UserHeadingSource.compass,
      );
      headings.add(const UserHeading(heading: 50));
      await tester.pump();
      verifyInOrder([
        () => controller.moveCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            bearing: 45,
          ),
        ),
        () => controller.moveCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 1, lat: 2),
            bearing: 50,
          ),
        ),
      ]);
    });

    testWidgets('an unchanged compass reading moves nothing', (tester) async {
      await pump(
        tester,
        tracking: UserLocationTracking.positionAndHeading,
        headingSource: UserHeadingSource.compass,
        animationDuration: const Duration(milliseconds: 500),
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2)),
      );
      headings.add(const UserHeading(heading: 45, accuracy: 10));
      await tester.pumpAndSettle();
      clearInteractions(controller);
      for (var i = 0; i < 10; i++) {
        headings.add(const UserHeading(heading: 45, accuracy: 10));
        await tester.pump(const Duration(milliseconds: 100));
      }
      verifyNever(() => controller.moveCamera(any()));
      verifyNever(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('a compass reading does not hold back the position', (
      tester,
    ) async {
      const duration = Duration(milliseconds: 500);
      await pump(
        tester,
        tracking: UserLocationTracking.position,
        headingSource: UserHeadingSource.compass,
        animationDuration: duration,
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 0, lat: 0)),
      );
      await tester.pump();
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 0)),
      );
      await tester.pump();
      // A compass reading every 110 ms, past the end of the glide.
      for (var i = 0; i < 5; i++) {
        headings.add(UserHeading(heading: i * 10.0));
        await tester.pump(const Duration(milliseconds: 110));
      }
      final last =
          verify(() => controller.moveCamera(captureAny())).captured.last
              as CameraUpdatePosition;
      expect(last.center, const Geographic(lon: 1, lat: 0));
      await tester.pumpAndSettle();
    });

    testWidgets('only the latest fly holds back the moves of the glide', (
      tester,
    ) async {
      final flies = <Completer<CameraAnimationResult>>[];
      when(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      ).thenAnswer((_) {
        for (final fly in flies) {
          if (!fly.isCompleted) fly.complete(CameraAnimationResult.cancelled);
        }
        final fly = Completer<CameraAnimationResult>();
        flies.add(fly);
        return fly.future;
      });
      await pump(
        tester,
        tracking: UserLocationTracking.position,
        animationDuration: const Duration(milliseconds: 500),
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 0, lat: 0)),
      );
      // Another mode flies again and cancels the first fly.
      await pump(
        tester,
        tracking: UserLocationTracking.positionNorthUp,
        animationDuration: const Duration(milliseconds: 500),
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 0)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      verifyNever(() => controller.moveCamera(any()));
      flies.last.complete(CameraAnimationResult.completed);
      await tester.pumpAndSettle();
    });

    testWidgets('the camera catches up with a glide that ended in a fly', (
      tester,
    ) async {
      final fly = Completer<CameraAnimationResult>();
      when(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      ).thenAnswer((_) => fly.future);
      await pump(
        tester,
        tracking: UserLocationTracking.position,
        animationDuration: const Duration(milliseconds: 200),
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 0, lat: 0)),
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 0)),
      );
      // The whole glide runs while the camera flies to the first location.
      await tester.pumpAndSettle();
      verifyNever(() => controller.moveCamera(any()));
      fly.complete(CameraAnimationResult.completed);
      await tester.pump();
      verify(
        () => controller.moveCamera(
          const CameraUpdate.position(center: Geographic(lon: 1, lat: 0)),
        ),
      ).called(1);
    });

    testWidgets('glides to a new location, the camera in step', (tester) async {
      const duration = Duration(milliseconds: 400);
      await pump(
        tester,
        tracking: UserLocationTracking.positionAndHeading,
        animationDuration: duration,
      );
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 0, lat: 0), heading: 350),
      );
      // The first location flies there.
      verify(
        () => controller.animateCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 0, lat: 0),
            bearing: 350,
          ),
          animation: any(named: 'animation'),
        ),
      ).called(1);
      await tester.pump();

      await add(
        tester,
        const UserLocation(position: Geographic(lon: 4, lat: 2), heading: 10),
      );
      // The first frame starts the glide.
      await tester.pump();
      await tester.pump(duration ~/ 2);
      final halfway =
          verify(() => controller.moveCamera(captureAny())).captured.last
              as CameraUpdatePosition;
      expect(halfway.center!.lon, closeTo(2, 1e-9));
      expect(halfway.center!.lat, closeTo(1, 1e-9));
      // The shorter way round north.
      expect(halfway.bearing, closeTo(0, 1e-9));

      await tester.pumpAndSettle();
      final end =
          verify(() => controller.moveCamera(captureAny())).captured.last
              as CameraUpdatePosition;
      expect(end.center, const Geographic(lon: 4, lat: 2));
      expect(end.bearing, 10);
      verifyNever(
        () => controller.animateCamera(
          const CameraUpdate.position(
            center: Geographic(lon: 4, lat: 2),
            bearing: 10,
          ),
          animation: any(named: 'animation'),
        ),
      );
    });

    MapChild mapChild(WidgetTester tester) => tester.widget(
      find.descendant(
        of: find.byType(UserLocationLayer),
        matching: find.byType(MapChild),
      ),
    );

    testWidgets('a gesture stops the tracking, a camera call does not', (
      tester,
    ) async {
      await pump(tester, tracking: UserLocationTracking.position);
      final onCameraMoveStart = mapChild(tester).onCameraMoveStart!;
      onCameraMoveStart(
        const MapEventCameraMoveStart(reason: CameraChangeReason.programmatic),
      );
      expect(trackingChanges, isEmpty);
      onCameraMoveStart(
        const MapEventCameraMoveStart(reason: CameraChangeReason.gesture),
      );
      expect(trackingChanges, [UserLocationTracking.none]);
      clearInteractions(controller);
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2)),
      );
      verifyNever(
        () =>
            controller.animateCamera(any(), animation: any(named: 'animation')),
      );
    });

    testWidgets('hands the map child the layers of the location', (
      tester,
    ) async {
      await pump(tester);
      expect(mapChild(tester).layers, isEmpty);
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2), accuracy: 10),
      );
      final layers = mapChild(tester).layers;
      // The accuracy circle, the shadow and the dot.
      expect(layers, hasLength(3));
      // A rebuild keeps the layers while the location stays.
      await tester.pump();
      expect(mapChild(tester).layers, same(layers));

      await pump(tester, style: const UserLocationStyle(showAccuracy: false));
      expect(mapChild(tester).layers, hasLength(2));
    });

    testWidgets('keeps the layers when the parent passes a new onClick', (
      tester,
    ) async {
      final clicks = <UserLocation>[];
      const location = UserLocation(position: Geographic(lon: 1, lat: 2));
      // A closure, as apps write it inline, is a new callback per build.
      // ignore: unnecessary_lambdas
      await pump(tester, onClick: (location) => clicks.add(location));
      await add(tester, location);
      final layers = mapChild(tester).layers;
      // ignore: unnecessary_lambdas
      await pump(tester, onClick: (location) => clicks.add(location));
      expect(mapChild(tester).layers, same(layers));

      layers.last.onClick!(
        LayerFeatureEvent(
          index: 0,
          feature: const Feature(geometry: Point(Geographic(lon: 1, lat: 2))),
          geometry: const Point(Geographic(lon: 1, lat: 2)),
          point: const Geographic(lon: 1, lat: 2),
          screenPoint: Offset.zero,
        ),
      );
      expect(clicks, [location]);

      await pump(tester);
      expect(mapChild(tester).layers.last.onClick, isNull);
    });

    testWidgets('places the layers at the anchor', (tester) async {
      await pump(tester, anchor: const LayerAnchor.below('labels'));
      await add(
        tester,
        const UserLocation(position: Geographic(lon: 1, lat: 2), accuracy: 10),
      );
      expect(
        mapChild(tester).layers.map((layer) => layer.anchor),
        everyElement(const LayerAnchor.below('labels')),
      );
    });

    testWidgets('lets pointers through to the map', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        App(
          camera: _camera,
          controller: controller,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const SizedBox.expand(),
            ),
            UserLocationLayer(locations: locations.stream),
          ],
        ),
      );
      await tester.tapAt(const Offset(400, 300));
      expect(taps, 1);
    });
  });
}
