import 'dart:developer';
import 'dart:isolate' as isolate;

import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

/// Counts the instances of a class that are alive after a garbage
/// collection, through the VM service of this app.
class LiveInstances {
  LiveInstances._(this._service, this._isolateId);

  /// Connects to the VM service, or returns null if it is off, as in release
  /// builds.
  static Future<LiveInstances?> connect() async {
    final uri = (await Service.getInfo()).serverWebSocketUri;
    final isolateId = Service.getIsolateId(isolate.Isolate.current);
    if (uri == null || isolateId == null) return null;
    return LiveInstances._(
      await vmServiceConnectUri(uri.toString()),
      isolateId,
    );
  }

  final VmService _service;
  final String _isolateId;

  /// The instances of the class [name] after a garbage collection.
  Future<int> count(String name) async {
    final profile = await _service.getAllocationProfile(_isolateId, gc: true);
    var count = 0;
    for (final stats in profile.members!) {
      if (stats.classRef?.name == name) count += stats.instancesCurrent ?? 0;
    }
    return count;
  }

  /// The retaining paths of the live instances of the class [name], for a
  /// failure message.
  Future<String> retainingPaths(String name) async {
    final profile = await _service.getAllocationProfile(_isolateId, gc: true);
    final classRef = profile.members!
        .firstWhere((stats) => stats.classRef?.name == name)
        .classRef!;
    final instances = await _service.getInstances(_isolateId, classRef.id!, 5);
    final paths = <String>[];
    for (final instance in instances.instances ?? <ObjRef>[]) {
      final path = await _service.getRetainingPath(
        _isolateId,
        instance.id!,
        30,
      );
      paths.add(
        [
          for (final element in path.elements ?? <RetainingObject>[])
            _describe(element),
        ].join(' <- '),
      );
    }
    return paths.join('\n\n');
  }

  /// Disconnects from the VM service.
  Future<void> dispose() => _service.dispose();
}

/// The class and the field, list index or map key of [element].
String _describe(RetainingObject element) {
  final value = element.value;
  final name = value is InstanceRef ? value.classRef?.name : value.runtimeType;
  final field = element.parentField;
  final index = element.parentListIndex;
  return [
    '$name',
    if (field != null) '.$field',
    if (index != null) '[$index]',
    if (element.parentMapKey != null) '{key}',
  ].join();
}
