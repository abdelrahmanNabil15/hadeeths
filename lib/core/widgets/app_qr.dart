import 'package:flutter/material.dart';

/// The code printed on shared cards. It opens one short page that sends an iPhone to the App Store
/// and an Android phone to Google Play (`hosting/index.html`); cards already shared keep it for
/// good, so the address must stay alive.
abstract final class AppQr {
  static const address = 'https://sakina-9468f.web.app';

  /// [address] in capitals, which a QR code holds in fewer, larger squares (addresses do not mind
  /// the case); error correction M.
  static const modules = [
    '#######..##.#.#...#######',
    '#.....#.#...#.#.#.#.....#',
    '#.###.#.##...#..#.#.###.#',
    '#.###.#.#.##..###.#.###.#',
    '#.###.#..#...#.#..#.###.#',
    '#.....#..###.##...#.....#',
    '#######.#.#.#.#.#.#######',
    '........##.#.##.#........',
    '#.....#.##.#..#####..###.',
    '.#.##...#..#..#.#######..',
    '.##.####.........##....##',
    '##.#.#.######....#...#...',
    '..##.##.#..#.#####..####.',
    '###.##..#.#.##.#######...',
    '#....##...#..##.##..###..',
    '#..#...#.#..####.#..#.###',
    '##..####.##.#.#.#####.#.#',
    '........#.......#...####.',
    '#######...#.###.#.#.#.###',
    '#.....#..#.#..###...###..',
    '#.###.#..###....#####..#.',
    '#.###.#...#.##....##.##.#',
    '#.###.#...#..###..##.#..#',
    '#.....#.....##..#...###..',
    '#######.##.###.#....#..##',
  ];

  /// Draws the code on a light plate [side] wide with [corner] as its top left.
  static void paint(Canvas canvas, Offset corner, double side) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        corner & Size.square(side),
        Radius.circular(side * 0.09),
      ),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    // Four modules of quiet all round, as readers expect.
    final cell = side / (modules.length + 8);
    final path = Path();
    for (final (y, row) in modules.indexed) {
      for (var x = 0; x < row.length; x++) {
        if (row[x] != '#') continue;
        // A hair wider, so no light shows between neighbours.
        path.addRect(
          Rect.fromLTWH(
            corner.dx + (x + 4) * cell,
            corner.dy + (y + 4) * cell,
            cell * 1.02,
            cell * 1.02,
          ),
        );
      }
    }
    canvas.drawPath(path, Paint()..color = const Color(0xFF10211B));
  }
}
