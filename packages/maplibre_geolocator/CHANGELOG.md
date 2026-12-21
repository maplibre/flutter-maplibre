## 0.2.0

- Works with `maplibre` 0.5.0.
- A resting device shows no heading, where it pointed north
  ([#603](https://github.com/maplibre/flutter-maplibre/issues/603)).

## 0.1.0

- `geolocatorUserLocations` and `Position.toUserLocation` turn `geolocator`
  positions into the `UserLocation`s of a `UserLocationLayer` of `maplibre`
  0.4.0.
- `geolocatorUserLocations` starts with the current position, so a device
  that does not move shows its location on Windows, where geolocator reports
  only changed positions.
