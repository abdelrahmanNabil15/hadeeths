import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/quran/presentation/widgets/mushaf_sheet.dart';

void main() {
  test('alone on a tall phone the sheet fills the room, at the same size', () {
    const room = Size(360, 780);
    const sheet = MushafSheet(framed: true, room: room);
    final scale = room.width / sheet.width;
    expect(sheet.height(0) * scale, lessThan(room.height - 100));
    expect(sheet.height(1) * scale, moreOrLessEquals(room.height));
    expect(sheet.fullScale, moreOrLessEquals(scale));
    // Taller with every step of the movement.
    var last = 0.0;
    for (var step = 0; step <= 10; step++) {
      final now = sheet.height(step / 10);
      expect(now, greaterThan(last));
      last = now;
    }
  });

  test('the number and the circle share a row that holds them', () {
    for (final room in const [Size(296, 520), Size(360, 780), Size(616, 960)]) {
      for (final framed in [true, false]) {
        final sheet = MushafSheet(framed: framed, room: room);
        expect(
          sheet.numberRow(1) * sheet.fullScale,
          greaterThanOrEqualTo(MushafSheet.button - 0.01),
        );
        // Whole in the room, the circle within the sheet.
        expect(
          sheet.height(1) * sheet.fullScale,
          lessThanOrEqualTo(room.height + 0.01),
        );
        expect(
          sheet.width * sheet.fullScale,
          lessThanOrEqualTo(room.width + 0.01),
        );
        expect(sheet.buttonInset.dx, greaterThan(0));
      }
    }
  });
}
