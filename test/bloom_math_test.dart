import 'package:flutter_bloom_strip/flutter_bloom_strip.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('bloomRandom', () {
    test('stays in [0, 1) and repeats for the same input', () {
      for (var i = -50; i < 200; i++) {
        for (var salt = 1; salt <= 4; salt++) {
          final value = bloomRandom(i, salt);
          expect(value, inInclusiveRange(0, 1));
          expect(value, lessThan(1));
          expect(bloomRandom(i, salt), value);
        }
      }
    });

    test('differs between photos', () {
      final values = {for (var i = 0; i < 20; i++) bloomRandom(i, 1)};
      expect(values.length, greaterThan(15));
    });
  });

  group('positiveMod', () {
    test('wraps negative indexes', () {
      expect(positiveMod(-1, 5), 4);
      expect(positiveMod(-5, 5), 0);
      expect(positiveMod(7, 5), 2);
      expect(positiveMod(0, 5), 0);
    });
  });

  group('bloomTarget', () {
    BloomTarget target(double distance, {bool isFocus = false}) => bloomTarget(
      index: 3,
      count: 10,
      distance: distance,
      isFocus: isFocus,
      radius: 190,
      peak: 10,
      reachY: 60,
    );

    test(
      'the focus photo is the largest, stays on the strip and is on top',
      () {
        final focus = target(0, isFocus: true);
        expect(focus.scale, 10);
        expect(focus.dx, 0);
        expect(focus.dy, 0);
        expect(focus.layer, 1000);
      },
    );

    test('spreadFactor scales how far the neighbours move', () {
      BloomTarget at(double factor) => bloomTarget(
        index: 3,
        count: 10,
        distance: 60,
        isFocus: false,
        radius: 190,
        peak: 10,
        reachY: 60,
        spreadFactor: factor,
      );
      final full = at(1);
      final half = at(0.5);
      final none = at(0);
      expect(half.dx, closeTo(full.dx * 0.5, 1e-9));
      expect(half.dy, closeTo(full.dy * 0.5, 1e-9));
      expect(none.dx, 0);
      expect(none.dy, 0);
      expect(none.scale, full.scale);
    });

    test('a photo outside the reach does not bloom', () {
      final far = target(190);
      expect(far.scale, 1);
      expect(far.dx.abs(), lessThan(1e-9));
      expect(far.dy.abs(), lessThan(1e-9));
    });

    test('a neighbour is smaller than the focus photo and below it', () {
      final near = target(28);
      expect(near.scale, lessThan(10));
      expect(near.scale, greaterThan(1));
      expect(near.layer, lessThan(1000));
    });

    test('neighbours move away from the focus on their own side', () {
      final left = target(-60);
      final right = target(60);
      expect(left.dx, lessThan(right.dx));
    });

    test('the same photo always blooms the same way', () {
      final a = target(40);
      final b = target(40);
      expect(a.dx, b.dx);
      expect(a.dy, b.dy);
      expect(a.scale, b.scale);
    });
  });
}
