import 'dart:developer';
import 'dart:isolate' as isolate;

import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

/// Runs full garbage collections until [cycles] of them completed, by
/// allocating memory until the VM's [reachabilityBarrier] advanced, as
/// `leak_tracker` does. Weak references to unreachable objects are cleared
/// after it.
Future<void> forceGarbageCollection({int cycles = 2}) async {
  final barrier = reachabilityBarrier;
  final storage = <List<DateTime>>[];
  while (reachabilityBarrier < barrier + cycles) {
    await Future<void>.delayed(Duration.zero);
    storage.add(List.generate(30000, (_) => DateTime.now()));
    if (storage.length > 100) storage.removeAt(0);
  }
}

/// The retaining paths of the live instances of the class [name], for a
/// failure message, through the VM service of this app. Where it can't be
/// reached, such as on a device whose VM service the tool's DDS took over,
/// or in release builds, it tells why instead.
Future<String> describeRetainingPaths(String name) async {
  final uri = (await Service.getInfo()).serverWebSocketUri;
  final isolateId = Service.getIsolateId(isolate.Isolate.current);
  if (uri == null || isolateId == null) return '(no VM service)';
  final VmService service;
  try {
    service = await vmServiceConnectUri(uri.toString());
  } on Object catch (error) {
    return '(the VM service is unreachable: $error)';
  }
  try {
    final profile = await service.getAllocationProfile(isolateId, gc: true);
    final classRef = [
      for (final stats in profile.members ?? <ClassHeapStats>[])
        if (stats.classRef?.name == name) stats.classRef!,
    ].firstOrNull;
    if (classRef == null) return '(collected meanwhile)';
    final instances = await service.getInstances(isolateId, classRef.id!, 5);
    final paths = <String>[];
    for (final instance in instances.instances ?? <ObjRef>[]) {
      final path = await service.getRetainingPath(isolateId, instance.id!, 30);
      paths.add(
        [
          for (final element in path.elements ?? <RetainingObject>[])
            _describe(element),
        ].join(' <- '),
      );
    }
    return paths.isEmpty ? '(collected meanwhile)' : paths.join('\n\n');
  } finally {
    await service.dispose();
  }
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
