import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The folder of the third-party notices of maplibre_native_ffi, written by
/// `tool/codegen/ffi_notices.dart`.
const _folder = 'packages/maplibre_native/assets/notices';

final _separator = '\n${'-' * 80}\n';

/// Adds the third-party notices of the bundled C library (mln-rs, its Rust
/// crates and the Rust standard library) to [LicenseRegistry], so that the
/// license page of an app lists them. [windows] adds the notices that only
/// the Windows library needs.
///
/// The notices load when the license page first asks for them.
void registerNotices({required bool windows}) => LicenseRegistry.addLicense(
  () => noticeEntries(rootBundle, windows: windows),
);

/// The license entries of the notice files in [bundle].
Stream<LicenseEntry> noticeEntries(
  AssetBundle bundle, {
  required bool windows,
}) async* {
  for (final file in ['NOTICES', if (windows) 'NOTICES-windows']) {
    final text = await bundle.loadString('$_folder/$file', cache: false);
    yield* Stream.fromIterable(parseNotices(text));
  }
}

/// The entries of [text] in the format of Flutter's NOTICES file: the
/// packages, one per line, a blank line and the license text, with a line of
/// 80 dashes between entries. Lines may end in `\r\n` too.
///
/// An entry without a license text is reported to [FlutterError] and listed
/// whole as a notice of maplibre_native, so that the license page still
/// shows every other entry.
@visibleForTesting
Iterable<LicenseEntry> parseNotices(String text) sync* {
  final normalized = text.replaceAll('\r\n', '\n');
  for (final entry in normalized.split(_separator)) {
    final split = entry.indexOf('\n\n');
    if (split < 0) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: FormatException('A notice has no license text.', entry),
          library: 'maplibre_native',
          context: ErrorDescription('while reading the third-party notices'),
        ),
      );
      yield LicenseEntryWithLineBreaks(const ['maplibre_native'], entry);
      continue;
    }
    yield LicenseEntryWithLineBreaks(
      entry.substring(0, split).split('\n'),
      entry.substring(split + 2),
    );
  }
}
