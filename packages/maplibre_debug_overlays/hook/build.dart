import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_rust/native_toolchain_rust.dart';

/// Builds the plugin library from the crate in `rust/` with the Rust
/// toolchain of `rust/rust-toolchain.toml`, if rustup is installed.
///
/// Without rustup, or if the build fails, the app is built without the
/// library and `DebugOverlaysPlugin.isAvailable` is false, so that an app
/// never fails to build because of this package.
void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) return;
    // Build again when the crate changes. Installing rustup later needs a
    // `flutter clean` to take effect.
    output.dependencies.addAll([
      input.packageRoot.resolve('rust/Cargo.toml'),
      input.packageRoot.resolve('rust/Cargo.lock'),
      input.packageRoot.resolve('rust/rust-toolchain.toml'),
      input.packageRoot.resolve('rust/src/lib.rs'),
    ]);
    if (!await _hasRustup()) {
      stderr.writeln(
        'maplibre_debug_overlays: rustup is not installed, so the app is '
        'built without the debug overlays plugin. Install it from '
        'https://rustup.rs to build the plugin.',
      );
      return;
    }
    try {
      await const RustBuilder(assetName: 'src/plugin_entry.dart')
          .run(input: input, output: output);
    } on Object catch (error) {
      stderr.writeln(
        'maplibre_debug_overlays: building the plugin failed, so the app is '
        'built without it: $error',
      );
    }
  });
}

Future<bool> _hasRustup() async {
  try {
    final result = await Process.run('rustup', ['--version']);
    return result.exitCode == 0;
  } on ProcessException {
    return false;
  }
}
