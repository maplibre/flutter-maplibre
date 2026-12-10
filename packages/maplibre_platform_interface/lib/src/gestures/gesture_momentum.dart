/// How one part of a fling slows down: its speed, from at least `minSpeed`
/// and at most `maxSpeed`, halves every [frictionHalfLife] until it drops to
/// `stopSpeed`, over at most `maxDistance`. The map's gesture recognizer glides
/// with these, see `gestures.md`.
typedef GestureMomentum = ({
  double minSpeed,
  double maxSpeed,
  double stopSpeed,
  double maxDistance,
});

/// How long the speed of every part of a fling takes to halve.
const frictionHalfLife = Duration(milliseconds: 140);

/// The glide of the pan, in logical pixels per second.
const GestureMomentum panMomentum = (
  minSpeed: 200,
  maxSpeed: 10000,
  stopSpeed: 10,
  maxDistance: double.infinity,
);

/// The glide of the zoom, in zoom levels per second.
const GestureMomentum zoomMomentum = (
  minSpeed: 0,
  maxSpeed: double.infinity,
  stopSpeed: 0.01,
  maxDistance: 2.5,
);

/// The glide of the bearing, in degrees per second.
const GestureMomentum bearingMomentum = (
  minSpeed: 60,
  maxSpeed: double.infinity,
  stopSpeed: 1,
  maxDistance: double.infinity,
);

/// The glide of the pitch, in degrees per second.
const GestureMomentum pitchMomentum = (
  minSpeed: 5,
  maxSpeed: double.infinity,
  stopSpeed: 1,
  maxDistance: double.infinity,
);

/// A bearing that a gesture leaves this close to north, in degrees, snaps to
/// it once its glide ends.
const northSnapDegrees = 7.0;

/// How long the bearing takes to snap to north.
const northSnapDuration = Duration(milliseconds: 300);

/// How long a discrete step, such as a scroll wheel notch, eases, in
/// milliseconds.
const stepEaseDuration = 200.0;

/// The most zoom levels a step ease moves in one frame.
const maxStepZoom = 1.0;
