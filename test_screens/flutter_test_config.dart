import 'dart:async';

import 'package:liquid_glass_easy/liquid_glass_easy.dart';

/// Runs before every test file here. The glass is set up as `main.dart` sets it up: lite glass
/// where the shaders cannot run (the test renderer is one of those places).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LiquidGlassEngine.liteGlassOnSkia = true;
  await testMain();
}
