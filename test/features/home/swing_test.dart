import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/home/domain/swing.dart';

void main() {
  test('a push swings it to both sides, then it comes to rest', () {
    final swing = Swing(period: 2)..push(0.6);
    var left = 0.0, right = 0.0, seconds = 0.0;
    while (!swing.still && seconds < 30) {
      swing.step(1 / 60);
      seconds += 1 / 60;
      if (swing.angle < left) left = swing.angle;
      if (swing.angle > right) right = swing.angle;
    }
    expect(right, greaterThan(0.08));
    expect(left, lessThan(-0.03));
    expect(seconds, lessThan(8));
    swing.step(1 / 60);
    expect(swing.angle, 0);
  });

  test('the frame rate does not change the motion', () {
    final slow = Swing(period: 2)..push(1);
    final fast = Swing(period: 2)..push(1);
    for (var i = 0; i < 30; i++) {
      slow.step(1 / 30);
    }
    for (var i = 0; i < 120; i++) {
      fast.step(1 / 120);
    }
    expect(slow.angle, closeTo(fast.angle, 1e-9));
  });

  test('however hard it is thrown, it does not go over the top', () {
    final swing = Swing(period: 2)..push(100);
    for (var i = 0; i < 200; i++) {
      swing.step(1 / 60);
      expect(swing.angle.abs(), lessThanOrEqualTo(0.62));
    }
    swing.hold(9);
    expect(swing.angle, 0.62);
  });

  test('a lamp waits its turn, then comes on', () {
    final lamp = Lamp()..turn(on: true, after: 0.5);
    lamp.step(0.4);
    expect(lamp.level, 0);
    for (var i = 0; i < 60; i++) {
      lamp.step(1 / 60);
    }
    expect(lamp.level, 1);
    expect(lamp.still, isTrue);
    lamp
      ..turn(on: false, after: 9)
      ..finish();
    expect(lamp.level, 0);
  });
}
