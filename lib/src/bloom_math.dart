import 'dart:math' as math;

/// A repeatable pseudo-random number in `[0, 1)` for the photo at [index].
///
/// The same [index] and [salt] always give the same number, so the bloom of a
/// photo opens the same way every time.
double bloomRandom(int index, int salt) {
  final x = math.sin(index * 127.1 + salt * 311.7) * 43758.5453;
  return x - x.floorToDouble();
}

/// `a` modulo `n` that is never negative, so negative indexes wrap around.
int positiveMod(int a, int n) => ((a % n) + n) % n;

/// Where one photo of the bloom wants to be.
class BloomTarget {
  /// Creates a target.
  const BloomTarget({
    required this.scale,
    required this.dx,
    required this.dy,
    required this.layer,
  });

  /// The resting state of a photo that is not part of the bloom.
  static const BloomTarget rest = BloomTarget(scale: 1, dx: 0, dy: 0, layer: 0);

  /// Scale of the photo, where 1 is its size on the strip.
  final double scale;

  /// Horizontal offset from its place on the strip.
  final double dx;

  /// Vertical offset from its place on the strip.
  final double dy;

  /// Paint order. A larger layer is painted above a smaller one.
  final int layer;
}

/// The target of the photo at position [index] of the endless line.
///
/// [distance] is the distance, along the line, from the focus of the bloom to
/// the photo, and [isFocus] marks the photo that is the focus. [radius] is the
/// reach of the bloom, [peak] the scale of the focus photo, [reachY] how far a
/// photo may move up or down, and [count] the number of photos of the strip.
/// [spreadFactor] scales how far the photos fly apart: 0 keeps them in place
/// and 1 is the widest spread.
BloomTarget bloomTarget({
  required int index,
  required int count,
  required double distance,
  required bool isFocus,
  required double radius,
  required double peak,
  required double reachY,
  double spreadFactor = 1,
}) {
  final i = positiveMod(index, count);
  final ry =
      (bloomRandom(i, 1) < 0.5 ? -1 : 1) * (0.35 + 0.65 * bloomRandom(i, 2));
  final rx = bloomRandom(i, 3) * 2 - 1;
  final rs = 0.55 + 0.45 * bloomRandom(i, 4);
  final u = math.min(1.0, distance.abs() / radius);
  final weight = (1 - u * u) * (1 - u * u);
  // The focus photo stays on the strip at full size; its neighbours fly out.
  final spread = isFocus
      ? 0.0
      : math.sin(math.pi * math.min(1.0, u * 1.15)) * spreadFactor;
  return BloomTarget(
    scale: 1 + (peak * (isFocus ? 1 : rs) - 1) * weight,
    dx: rx * radius * 0.35 * spread + distance.sign * radius * 0.25 * spread,
    dy: ry * reachY * spread,
    layer: isFocus ? 1000 : (weight * 100).round() + 1,
  );
}
