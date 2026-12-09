/// The flood's rule, with no device and no engine: the water before the
/// start, while it climbs and at the top; drowning after a second and a half
/// under and not after one; and the order of a round's results.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:flood/flood.dart';

void main() {
  const rule = FloodRule(base: 0.2, top: 39.2, risePerSecond: 0.35, delay: 5.0);
  const dt = 1.0 / 60.0;

  group('the water', () {
    test('stands at the base until the delay is over', () {
      expect(rule.levelAt(-3.0), 0.2);
      expect(rule.levelAt(0.0), 0.2);
      expect(rule.levelAt(5.0), 0.2);
    });

    test('climbs at its rate once it starts', () {
      expect(rule.levelAt(15.0), closeTo(0.2 + 3.5, 1e-9));
      expect(rule.levelAt(25.0) - rule.levelAt(15.0), closeTo(3.5, 1e-9));
    });

    test('and stops at the top mark', () {
      expect(rule.levelAt(1000.0), 39.2);
      expect(rule.isFullAt(1000.0), isTrue);
      expect(rule.isFullAt(60.0), isFalse);
    });

    test('says when it reaches a height: when a fire there goes out', () {
      expect(rule.levelAt(rule.reaches(8.4)), closeTo(8.4, 1e-9));
    });
  });

  group('drowning', () {
    test('a second under and up again is not the end', () {
      final watch = FloodWatch();
      for (var i = 0; i < 60; i++) {
        expect(watch.watch(feet: 0, head: 1.8, water: 2.0, dt: dt), isFalse);
      }
      watch.watch(feet: 1.0, head: 2.8, water: 2.0, dt: dt);
      expect(watch.under, 0.0);
      expect(watch.drowned, isFalse);
    });

    test('a second and a half under is', () {
      final watch = FloodWatch();
      var steps = 0;
      while (!watch.watch(feet: 0, head: 1.8, water: 2.0, dt: dt)) {
        steps++;
        expect(steps, lessThan(200), reason: 'it never drowned');
      }
      expect(steps * dt, closeTo(1.5, 2 * dt));
      expect(watch.drowned, isTrue);
      expect(
        watch.watch(feet: 0, head: 1.8, water: 2.0, dt: dt),
        isFalse,
        reason: 'once',
      );
    });

    test('the height counted is the highest the feet got', () {
      final watch = FloodWatch()
        ..watch(feet: 12.0, head: 13.8, water: 0.0, dt: dt)
        ..watch(feet: 3.0, head: 4.8, water: 0.0, dt: dt);
      expect(watch.highest, 12.0);
    });
  });

  test('finishers first and fastest first, then the rest by height', () {
    final results = <FloodResult>[
      const FloodResult(name: 'a', height: 10.0),
      const FloodResult(name: 'b', height: 39.0, seconds: 80.0),
      const FloodResult(name: 'c', height: 20.0),
      const FloodResult(name: 'd', height: 39.0, seconds: 70.0),
    ]..sort(FloodResult.compare);
    expect(results.map((FloodResult it) => it.name), <String>['d', 'b', 'c', 'a']);
  });
}
