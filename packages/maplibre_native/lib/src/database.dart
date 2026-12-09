import 'dart:io';

import 'package:maplibre_native/src/android/android_plugin.dart';
import 'package:maplibre_native/src/logging.dart';
import 'package:maplibre_native/src/network.dart';
import 'package:maplibre_native_ffi/maplibre_native_ffi.dart';
import 'package:maplibre_platform_interface/maplibre_platform_interface.dart'
    show MapLibreNetwork;
import 'package:path_provider/path_provider.dart';

Future<String>? _databasePath;

/// The database that every map caches its resources in, and that the offline
/// manager keeps its regions in: `maplibre_native.db` in the app's support
/// directory.
Future<String> databasePath() async {
  final path = _databasePath ??= _createDatabasePath();
  try {
    return await path;
  } on Object {
    _databasePath = null;
    rethrow;
  }
}

Future<String> _createDatabasePath() async {
  final directory = await getApplicationSupportDirectory();
  await directory.create(recursive: true);
  return '${directory.path}${Platform.pathSeparator}maplibre_native.db';
}

/// Creates a runtime on the shared database. Runtimes on one database share
/// its resource cache and offline regions.
///
/// The runtime requests its resources with the settings of
/// [MapLibreNetwork], also after they change, and its log reaches
/// `MapLibreLog.onMessage`.
Future<RuntimeHandle> createRuntime() async {
  final path = await databasePath();
  // Android needs the C library initialized before its first use.
  if (Platform.isAndroid) AndroidPlugin.initialize();
  _applyNetworkStatus();
  if (!_listensToStatus) {
    MapLibreNetwork.changes.addListener(_applyNetworkStatus);
    _listensToStatus = true;
  }
  listenToLog();
  final runtime = RuntimeHandle.create(
    options: RuntimeOptions(cachePath: path),
  );
  try {
    await useNetworkSettings(runtime);
  } on Object {
    await runtime.release();
    rethrow;
  }
  return runtime;
}

var _listensToStatus = false;

/// The network status of the C library as this isolate last saw or set it,
/// or null before the isolate first used the library.
bool? _offline;

/// Sets [MapLibreNetwork.offline] as the network status of the C library,
/// which applies to every runtime of the process.
///
/// The status outlives the isolate: another engine, or this one before a hot
/// restart, may have set it. So the first call reads it, and if the process
/// is offline, sets [MapLibreNetwork.offline] to match. Later calls set only
/// changes.
void _applyNetworkStatus() {
  if (_offline == null) {
    final offline = getNetworkStatus() == NetworkStatus.offline;
    _offline = offline;
    if (offline && !MapLibreNetwork.offline) {
      // The first call comes before the listener, so this sets nothing.
      MapLibreNetwork.offline = true;
      return;
    }
  }
  final offline = MapLibreNetwork.offline;
  if (offline == _offline) return;
  setNetworkStatus(offline ? NetworkStatus.offline : NetworkStatus.online);
  _offline = offline;
}
