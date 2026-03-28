import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// The default warm-sunset palette used by [generatePixelMosaic].
///
/// Change these colours to restyle every event image app-wide.
const List<Color> kSunsetPalette = [
  Color(0xFFFF3D00), // electric orange-red
  Color(0xFFFF6D00), // vivid amber
  Color(0xFFFFAB00), // blazing yellow
  Color(0xFFFFD600), // pure chrome yellow
  Color(0xFFFF1744), // neon red-pink
  Color(0xFFFF4081), // hot pink
  Color(0xFFD500F9), // vivid magenta
  Color(0xFF651FFF), // electric violet
  Color(0xFF00B0FF), // electric sky blue
  Color(0xFF00E5FF), // vivid cyan
  Color(0xFF00E676), // neon green
  Color(0xFF76FF03), // electric lime
];

/// The set of pixel-grid block sizes used when drawing the mosaic.
///
/// Smaller values produce finer grain; larger values are chunkier.
const List<int> _kBlockSizes = [8, 16, 32, 48];

/// Generates a retro pixel-art mosaic image as a PNG-encoded [Uint8List].
///
/// The image is composed of random-sized, axis-aligned rectangles drawn from
/// [palette] (or [kSunsetPalette] if omitted). The layout is fully
/// deterministic: the same [seed] always produces the same image, so callers
/// can store the seed alongside the event and regenerate identically.
///
/// [seed] — integer seed for the random number generator (e.g. a Unix
///   timestamp in milliseconds).
/// [width] — output image width in logical pixels (default 512).
/// [height] — output image height in logical pixels (default 512).
/// [palette] — optional list of [Color] values to sample from; falls back to
///   [kSunsetPalette].
///
/// Returns a [Uint8List] containing the PNG-encoded image bytes, suitable for
/// passing directly to [MatrixFile] or [MemoryImage].
///
/// Throws a [StateError] if the Flutter rendering pipeline cannot produce image
/// bytes (should not happen in normal app operation).
Future<Uint8List> generatePixelMosaic({
  required int seed,
  int width = 512,
  int height = 512,
  List<Color>? palette,
}) async {
  final colors = palette ?? kSunsetPalette;
  final rng = math.Random(seed);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  // Fill background with the most-common palette colour so no canvas shows through.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = colors[rng.nextInt(colors.length)],
  );

  // Place random rectangles until the entire canvas is densely covered.
  // We overshoot deliberately (3× the area) so there are no gaps.
  final totalArea = width * height;
  int coveredArea = 0;

  while (coveredArea < totalArea * 3) {
    final blockSize = _kBlockSizes[rng.nextInt(_kBlockSizes.length)];
    // Snap to grid so blocks align cleanly on pixel boundaries.
    final col = (rng.nextInt(width ~/ blockSize)) * blockSize;
    final row = (rng.nextInt(height ~/ blockSize)) * blockSize;

    // Randomly span 1–3 grid cells wide and tall for variety.
    final spanW = (rng.nextInt(3) + 1) * blockSize;
    final spanH = (rng.nextInt(3) + 1) * blockSize;

    final rect = Rect.fromLTWH(
      col.toDouble(),
      row.toDouble(),
      spanW.toDouble(),
      spanH.toDouble(),
    );

    // Occasionally draw a slightly lighter tinted version for depth.
    final baseColor = colors[rng.nextInt(colors.length)];
    final paint = Paint()
      ..color = rng.nextBool() ? baseColor : _tint(baseColor, rng);

    canvas.drawRect(rect, paint);
    coveredArea += spanW * spanH;
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

  if (byteData == null) {
    throw StateError('generatePixelMosaic: toByteData returned null');
  }

  return byteData.buffer.asUint8List();
}

/// Returns a slightly brightened or darkened version of [color] for variation.
Color _tint(Color color, math.Random rng) {
  // Shift lightness by ±15% without changing hue.
  final hsl = HSLColor.fromColor(color);
  final delta = (rng.nextDouble() * 0.3) - 0.15; // -0.15 … +0.15
  final newL = (hsl.lightness + delta).clamp(0.0, 1.0);
  return hsl.withLightness(newL).toColor();
}
