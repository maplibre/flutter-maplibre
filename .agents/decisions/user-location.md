# User location

- **User location is a `MapChild`, `UserLocationLayer`, fed by a
  `Stream<UserLocation>`; there is no `PermissionManager`.** Tracking runs in
  Dart over `animateCamera`, and its `MapChild.onCameraMoveStart` stops it
  when a gesture moves the map. `trackingAlignment` becomes the camera `focus`
  of each follow: mln-rs draws the center at the focus even on a pitched,
  turned map, tilts around it and keeps it at the same fraction of the visible
  area when the map resizes, which a center offset in Dart would not. The
  focus stays when tracking stops: restoring it then would move the view under
  the user's gesture. The focus from before the first alignment comes back
  once the alignment is null again, so null means the app's focus. Permissions
  are left to `geolocator` or `permission_handler`; `maplibre_geolocator`
  adapts `geolocator` positions.
- **`maplibre_geolocator` drops a heading of 0 at speed 0.** `geolocator`
  reports a missing heading (the course, which a device at rest has none
  of) as 0 on Windows, Linux, web and Android, so a resting device would
  point the cone north. A real course of exactly 0 comes with a speed, and
  iOS reports a missing one as negative.
- **The user location is drawn with style layers, styled by a
  `UserLocationStyle` (user decision on #689: one `style` object in the
  Flutter convention, no choice of renderer).** Style layers draw in the
  map's own frame, where a widget can be a frame off; the accuracy
  circle (`circle-pitch-alignment/scale: map`) and the heading
  (`icon-pitch-alignment: map`) also lie flat on a tilted map. The Android
  SDK's default `LocationComponent` renderer uses a GeoJSON source and style
  layers too. The layers are `MapChild.layers`, so they stay on every style;
  each is a private type of its own, so that the generated ids match them
  again on every fix, and the `MapChild` gets the same instances while nothing
  changed. The layer doesn't depend on `CameraPosition.of`, so it doesn't
  rebuild while the camera moves. Each fix writes the one-feature sources
  once, and the frames of a glide (see below) write them again.
  The accuracy radius is an exponential zoom interpolation of meters
  over 512 px tiles at the fix's latitude. The heading cone is a PNG drawn
  once per color at pixel ratio 3 and scaled by `radius / 8`.
- **Compass headings come in a second stream, `headings` of
  `UserHeading`, not in `UserLocation` (#765).** A compass reports many
  times a second and independently of the fixes, as maplibre-compose's
  `HeadingProvider`; `UserLocation.heading` stays the course.
  `UserHeadingSource.automatic` takes the course while it is known (a
  moving device) and the compass otherwise, because `UserLocation` has no
  course accuracy to compare. `maplibre_geolocator` adds no compass:
  `geolocator` has none, and the compass packages on pub.dev are
  unmaintained, so the docs show the adapter instead.
- **The puck glides in Dart (#765), and the tracking camera moves with it
  in each frame with `moveCamera`.** Two `AnimationController`s
  interpolate from what is shown to the newest target: one the position
  (the short way across the antimeridian) and accuracy, one the heading
  (the short way round), so that 10 Hz compass readings smooth out without
  holding back the position. A reading restarts only the part that
  changed; an unchanged one, or a compass that `headingSource` doesn't
  use, runs no frames. Without a glide, a new position flies the camera
  and a new heading only turns it with `moveCamera`. Only the latest fly
  clears the flag that holds the frame moves back, since a cancelled one
  completes while the next still runs. Moving the camera in the same
  frame keeps the dot at the focus, where an `animateCamera` per fix would
  run its own curve and let the dot drift. The first follow and an
  alignment change still fly (`trackingDuration`, with `trackingZoom`), and
  the frame moves wait for that fly. The mln-rs `location-puck` plugin
  (transitions, sector, perspective compensation) is not used: it is a Rust
  engine plugin without published binaries and not on web.
- **Tracking modes stay one `UserLocationTracking` enum with
  `positionNorthUp` added, rather than separate position and bearing
  settings like compose's `BearingUpdate`.** The location button cycles
  one value, and keeping the bearing as it is is `position`.
- **The heading cone is as wide as twice the compass accuracy, in 10°
  steps from 20° to 180°**, so few images are drawn; the image cache is
  keyed by color and width. The dot uses `circle-pitch-scale: viewport`,
  so it keeps its size on a tilted map, and gets a blurred circle below it
  as its shadow.
