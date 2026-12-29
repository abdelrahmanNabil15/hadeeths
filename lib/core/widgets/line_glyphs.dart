import 'dart:ui';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart' show IconData;

/// One drawing on a 24-unit grid, as SVG path text: [line] is drawn with a 1.8 pen, [fill] is
/// filled, [cut] is taken out of the fill, and each accent is a small diamond (x, y, half width).
class LineGlyph {
  const LineGlyph({
    this.line,
    this.fill,
    this.cut,
    this.cutSolid = false,
    this.accents = const [],
  });

  final String? line;
  final String? fill;
  final String? cut;

  /// The inside of [cut] is taken out too, not only its line.
  final bool cutSolid;
  final List<(double, double, double)> accents;
}

final _paths = <String, Path>{};

/// The path for SVG path data (M L H V C S Q A Z, absolute and relative), parsed once.
Path svgPath(String data) => _paths[data] ??= _parse(data);

final _token = RegExp(r'[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)');

Path _parse(String data) {
  final tokens = [for (final m in _token.allMatches(data)) m[0]!];
  final path = Path();
  var i = 0;
  var command = '';
  var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
  var bendX = 0.0, bendY = 0.0;
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (RegExp('[a-zA-Z]').hasMatch(tokens[i])) command = tokens[i++];
    final relative = command == command.toLowerCase();
    // Every point is made absolute, from where the command starts.
    final fromX = relative ? x : 0.0, fromY = relative ? y : 0.0;
    double nextX() => fromX + next();
    double nextY() => fromY + next();
    switch (command.toUpperCase()) {
      case 'M':
        path.moveTo(x = startX = nextX(), y = startY = nextY());
        // More pairs after a move are lines.
        command = relative ? 'l' : 'L';
      case 'L':
        path.lineTo(x = nextX(), y = nextY());
      case 'H':
        path.lineTo(x = nextX(), y);
      case 'V':
        path.lineTo(x, y = nextY());
      case 'C' || 'S':
        // After another curve, S leaves in the direction that one arrived.
        final x1 = command.toUpperCase() == 'S' ? 2 * x - bendX : nextX();
        final y1 = command.toUpperCase() == 'S' ? 2 * y - bendY : nextY();
        bendX = nextX();
        bendY = nextY();
        path.cubicTo(x1, y1, bendX, bendY, x = nextX(), y = nextY());
      case 'Q':
        path.quadraticBezierTo(nextX(), nextY(), x = nextX(), y = nextY());
      case 'A':
        final radius = Radius.elliptical(next(), next());
        final rotation = next();
        final large = next() != 0;
        final clockwise = next() != 0;
        path.arcToPoint(
          Offset(x = nextX(), y = nextY()),
          radius: radius,
          rotation: rotation,
          largeArc: large,
          clockwise: clockwise,
        );
      case 'Z':
        path.close();
        x = startX;
        y = startY;
      default:
        throw FormatException('Unknown path command', data);
    }
  }
  return path;
}

const _chevronRightRounded = LineGlyph(
  line: 'M9 5.5Q11.4 9.7 15.5 12 11.4 14.3 9 18.5',
);
const _chevronLeftRounded = LineGlyph(
  line: 'M15 5.5Q12.6 9.7 8.5 12 12.6 14.3 15 18.5',
);
const _arrowBack = LineGlyph(
  line: 'M20 12h-9M10.5 5.5Q8.1 9.7 4 12 8.1 14.3 10.5 18.5',
  accents: [(19.4, 12.0, 1.9)],
);
const _expandLessRounded = LineGlyph(
  line: 'M5.5 15Q9.7 12.6 12 8.5 14.3 12.6 18.5 15',
);
const _close = LineGlyph(
  line: 'M6 6l3.8 3.8M18 6l-3.8 3.8M6 18l3.8-3.8M18 18l-3.8-3.8',
  accents: [(12.0, 12.0, 1.9)],
);
const _search = LineGlyph(
  line: 'M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.3 15.3L20 20',
  accents: [(10.5, 10.5, 1.9)],
);
const _searchOff = LineGlyph(
  line:
      'M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.3 15.3L20 20M8.3 8.3l4.4 4.4'
      'M12.7 8.3l-4.4 4.4',
);
const _share = LineGlyph(
  line:
      'M12 14.5V4M7.3 8.5Q10.4 6.9 12 4 13.6 6.9 16.7 8.5'
      'M5 13v5a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-5',
  accents: [(12.0, 16.2, 1.6)],
);
const _editOutlined = LineGlyph(
  line:
      'M5 19l1-4.5L15.5 5a2.1 2.1 0 0 1 3 0l.5.5a2.1 2.1 0 0 1 0 3L9.5 18zM13.5 7l3.5 3.5',
  accents: [(17.5, 18.5, 1.7)],
);
const _bookmarkBorder = LineGlyph(
  line: 'M6.5 20V9c0-2.8 2.8-3.5 5.5-5.5 2.7 2 5.5 2.7 5.5 5.5v11L12 16.2z',
  accents: [(12.0, 10.3, 1.9)],
);
const _bookmark = LineGlyph(
  fill: 'M6.5 20V9c0-2.8 2.8-3.5 5.5-5.5 2.7 2 5.5 2.7 5.5 5.5v11L12 16.2z',
  accents: [(12.0, 10.3, 2.2)],
);
const _bookmarkAdd = LineGlyph(
  line:
      'M6.5 20V9c0-2.8 2.8-3.5 5.5-5.5 2.7 2 5.5 2.7 5.5 5.5v11L12 16.2zM12 7.7v5'
      'M9.5 10.2h5',
);
const _bookmarkRemove = LineGlyph(
  line:
      'M6.5 20V9c0-2.8 2.8-3.5 5.5-5.5 2.7 2 5.5 2.7 5.5 5.5v11L12 16.2zM9.5 10.2h5',
);
const _tune = LineGlyph(
  line: 'M4 7.5h8.3M17.7 7.5H20M4 16.5h2.3M11.7 16.5H20',
  accents: [(15.0, 7.5, 2.3), (9.0, 16.5, 2.3)],
);
const _placeOutlined = LineGlyph(
  line:
      'M12 21c-4-4.2-6.5-7-6.5-10.5C5.5 6.8 9 5.3 12 3c3 2.3 6.5 3.8 6.5 7.5C18.5 14 16 16.8 12 21z',
  accents: [(12.0, 10.7, 2.1)],
);
const _myLocation = LineGlyph(
  line:
      'M12 5.5a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3',
  accents: [(12.0, 12.0, 2.1)],
);
const _locationCity = LineGlyph(
  line:
      'M4 20V11l4-3 4 3v9M12 20V6.5c1.3-1.6 2.7-2.3 4-3.7 1.3 1.4 2.7 2.1 4 3.7V20'
      'M2.5 20h19M8 14v1.5',
  accents: [(16.0, 11.5, 1.7)],
);
const _menuBookOutlined = LineGlyph(
  line:
      'M12 7.5C9.5 5.5 6 5 3 5.5v12.5c3-.5 6.5 0 9 2 2.5-2 6-2.5 9-2V5.5c-3-.5-6.5 0-9 2z'
      'M12 7.5V20',
  accents: [(7.5, 11.8, 1.5), (16.5, 11.8, 1.5)],
);
const _translate = LineGlyph(
  line:
      'M12.5 20.5l3.8-10 3.8 10M13.9 17.2h4.8'
      'M10.8 5C8.5 3.5 6 4.6 6.2 6.4 6.4 7.9 8.3 8.2 10.3 7.6 6.5 8.4 4 10.2 4 12.6c0 2.8 3.2 3.6 6.3 2.5',
  accents: [(17.0, 5.5, 1.6)],
);
const _checkRounded = LineGlyph(
  line: 'M5 12.5Q8.3 14.2 9.8 17.5 13 10.5 19 6.5',
);
const _checkCircle = LineGlyph(
  fill: 'M12 2.8a9.2 9.2 0 1 0 0 18.4 9.2 9.2 0 0 0 0-18.4z',
  cut: 'M7.5 12.3Q9.7 13.5 10.7 15.8 13 11 16.8 8.6',
);
const _checkCircleOutline = LineGlyph(
  line:
      'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17z'
      'M8 12.3Q10 13.4 10.9 15.4 13 11.3 16.3 9.2',
);
const _radioButtonUnchecked = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17z',
);
const _radioButtonChecked = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17z',
  accents: [(12.0, 12.0, 3.3)],
);
const _errorOutline = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17zM12 7.3v5.7',
  accents: [(12.0, 16.2, 1.3)],
);
const _infoOutline = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17zM12 11.3v5.2',
  accents: [(12.0, 7.9, 1.3)],
);
const _warningAmberOutlined = LineGlyph(
  line: 'M12 4c3 5.5 6 10 9 15.5H3C6 14 9 9.5 12 4zM12 10v4',
  accents: [(12.0, 16.8, 1.1)],
);
const _refresh = LineGlyph(
  line: 'M19.5 12a7.5 7.5 0 1 1-2.3-5.4M17.7 2.8v4h-4',
  accents: [(12.0, 12.0, 1.8)],
);
const _undoRounded = LineGlyph(
  line: 'M8.5 5Q7.3 8 4.5 9.5 7.3 11 8.5 14M5 9.5h9a5 5 0 0 1 0 10H9',
);
const _repeatRounded = LineGlyph(
  line:
      'M4 11V9.5A3.5 3.5 0 0 1 7.5 6H19.5M16.5 3Q17.5 5 20 6 17.5 7 16.5 9'
      'M20 13v1.5a3.5 3.5 0 0 1-3.5 3.5H4.5M7.5 15Q6.5 17 4 18 6.5 19 7.5 21',
  accents: [(12.0, 12.0, 1.5)],
);
const _wbSunnyRounded = LineGlyph(
  line:
      'M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM12 2.5v2.3M12 19.2v2.3M2.5 12h2.3M19.2 12h2.3'
      'M5.3 5.3L6.9 6.9M17.1 17.1l1.6 1.6M5.3 18.7L6.9 17.1M17.1 6.9l1.6-1.6',
  accents: [(12.0, 12.0, 1.6)],
);
const _wbTwilightRounded = LineGlyph(
  line:
      'M3 18h18M7 18a5 5 0 0 1 10 0M12 6.5v3M4.8 10.3l1.9 1.9M19.2 10.3l-1.9 1.9M8 21.2h8',
  accents: [(12.0, 15.8, 1.2)],
);
const _nightlightRound = LineGlyph(
  line: 'M19.5 14.5A8.2 8.2 0 1 1 10 4.3a6.6 6.6 0 0 0 9.5 10.2z',
  accents: [(16.8, 6.8, 2.0)],
);
const _brightness6Rounded = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17z',
  fill: 'M12 3.5a8.5 8.5 0 0 1 0 17z',
  accents: [(8.0, 12.0, 1.6)],
);
const _scheduleRounded = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17zM12 7.2V12l3.2 2',
);
const _alarm = LineGlyph(
  line:
      'M12 5a7.5 7.5 0 1 0 0 15 7.5 7.5 0 0 0 0-15zM12 8.8v4l2.6 1.7M3.5 6.3l2.8-2.5'
      'M20.5 6.3l-2.8-2.5',
);
const _timerOutlined = LineGlyph(
  line:
      'M12 6a7.5 7.5 0 1 0 0 15 7.5 7.5 0 0 0 0-15zM9.5 2.8h5M12 2.8V6M12 13.5l2.8-3',
);
const _history = LineGlyph(
  line: 'M4.7 13.5a7.5 7.5 0 1 0 1.8-6.7M6.3 2.8v4h4M12 8v4.3l2.8 1.7',
);
const _notificationsNoneRounded = LineGlyph(
  line:
      'M12 4.2c4 0 6 2.8 6 6.3v3.5c0 1.5 1 2.3 2 3.5H4c1-1.2 2-2 2-3.5v-3.5C6 7 8 4.2 12 4.2z'
      'M12 4.2V2.8M10 20.3a2.2 2.2 0 0 0 4 0',
  accents: [(12.0, 12.0, 1.8)],
);
const _notificationsActiveOutlined = LineGlyph(
  line:
      'M12 4.2c4 0 6 2.8 6 6.3v3.5c0 1.5 1 2.3 2 3.5H4c1-1.2 2-2 2-3.5v-3.5C6 7 8 4.2 12 4.2z'
      'M12 4.2V2.8M10 20.3a2.2 2.2 0 0 0 4 0M2.8 8.5c.2-2 1-3.6 2.2-5'
      'M21.2 8.5c-.2-2-1-3.6-2.2-5',
  accents: [(12.0, 12.0, 1.8)],
);
const _notificationsOffOutlined = LineGlyph(
  line:
      'M12 4.2c4 0 6 2.8 6 6.3v3.5c0 1.5 1 2.3 2 3.5H4c1-1.2 2-2 2-3.5v-3.5C6 7 8 4.2 12 4.2z'
      'M12 4.2V2.8M10 20.3a2.2 2.2 0 0 0 4 0M4 4l16 16',
);
const _mosqueOutlined = LineGlyph(
  line:
      'M4 20.5v-6.5h16v6.5zM5.5 14C4.5 9.5 9 8 12 4.5 15 8 19.5 9.5 18.5 14M12 4.5V2.5'
      'M10 20.5v-2c0-1.2 1-1.7 2-2.5 1 .8 2 1.3 2 2.5v2',
  accents: [(12.0, 10.6, 1.5)],
);
const _headphones = LineGlyph(
  line:
      'M4.5 15v-3a7.5 7.5 0 0 1 15 0v3'
      'M4.5 14h2A1.5 1.5 0 0 1 8 15.5v3A1.5 1.5 0 0 1 6.5 20a2 2 0 0 1-2-2z'
      'M19.5 14h-2a1.5 1.5 0 0 0-1.5 1.5v3a1.5 1.5 0 0 0 1.5 1.5 2 2 0 0 0 2-2z',
);
const _deleteOutline = LineGlyph(
  line:
      'M4.5 7.5h15M9 7.5C9 5.3 10.5 5 12 3.8c1.5 1.2 3 1.5 3 3.7'
      'M6.5 7.5l.8 11a1.8 1.8 0 0 0 1.8 1.7h5.8a1.8 1.8 0 0 0 1.8-1.7l.8-11',
  accents: [(12.0, 13.8, 1.9)],
);
const _deleteForeverOutlined = LineGlyph(
  line:
      'M4.5 7.5h15M9 7.5C9 5.3 10.5 5 12 3.8c1.5 1.2 3 1.5 3 3.7'
      'M6.5 7.5l.8 11a1.8 1.8 0 0 0 1.8 1.7h5.8a1.8 1.8 0 0 0 1.8-1.7l.8-11M10.3 12l3.4 3.8'
      'M13.7 12l-3.4 3.8',
);
const _wifiOff = LineGlyph(
  line:
      'M3 9.5a13 13 0 0 1 4.3-2.7M21 9.5A13 13 0 0 0 11.2 5.7M6 13a8.5 8.5 0 0 1 4.2-2.3'
      'M18 13a8.5 8.5 0 0 0-2.2-1.5M9 16.3a4.3 4.3 0 0 1 6 0M4 4l16 16',
  accents: [(12.0, 19.6, 1.4)],
);
const _storageOutlined = LineGlyph(
  line:
      'M12 3.5c4 0 7 1.2 7 2.8s-3 2.8-7 2.8-7-1.2-7-2.8 3-2.8 7-2.8z'
      'M5 6.3v11.4c0 1.6 3 2.8 7 2.8s7-1.2 7-2.8V6.3M5 12c0 1.6 3 2.8 7 2.8s7-1.2 7-2.8',
);
const _starOutlineRounded = LineGlyph(
  line: 'M12 3.5l2.6 5.5 6 .8-4.4 4.2 1.1 6L12 17l-5.3 3 1.1-6L3.4 9.8l6-.8z',
  accents: [(12.0, 12.5, 1.7)],
);
const _graphicEq = LineGlyph(
  line: 'M5 10v4M8.5 7v10M12 4v16M15.5 7v10M19 10v4',
);
const _exploreOutlined = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17z',
  fill: 'M16 8l-2.5 5.5L8 16l2.5-5.5z',
);
const _exploreOffOutlined = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17zM5 5l14 14',
  fill: 'M16 8l-2.5 5.5L8 16l2.5-5.5z',
);
const _volumeDown = LineGlyph(
  line: 'M4 9.5v5h3.5l5 4v-13l-5 4zM16 9.5a3.6 3.6 0 0 1 0 5',
);
const _volumeUp = LineGlyph(
  line:
      'M4 9.5v5h3.5l5 4v-13l-5 4zM16 9.5a3.6 3.6 0 0 1 0 5M18.3 7a7 7 0 0 1 0 10',
);
const _viewAgendaOutlined = LineGlyph(
  line: 'M5 4.5h14v6H5zM5 13.5h14v6H5z',
  accents: [(12.0, 7.5, 1.2), (12.0, 16.5, 1.2)],
);
const _vibration = LineGlyph(
  line:
      'M8.5 4h7a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1h-7a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM3.8 8.5v7'
      'M20.2 8.5v7',
  accents: [(12.0, 12.0, 1.8)],
);
const _turnRight = LineGlyph(
  line:
      'M6 20v-7a3.5 3.5 0 0 1 3.5-3.5H19M14.5 4.5Q16 7.8 20 9.5 16 11.2 14.5 14.5',
);
const _turnLeft = LineGlyph(
  line: 'M18 20v-7a3.5 3.5 0 0 0-3.5-3.5H5M9.5 4.5Q8 7.8 4 9.5 8 11.2 9.5 14.5',
);
const _title = LineGlyph(line: 'M5 7.5V5h14v2.5M12 5v14M9.5 19h5');
const _formatSize = LineGlyph(
  line:
      'M3.5 7.5V5h11v2.5M9 5v14M7 19h4M14.5 13v-1.7H21V13M17.7 11.3V19M16.3 19h2.9',
);
const _textIncrease = LineGlyph(
  line: 'M3 19L8 6l5 13M4.8 14.5h6.4M18 8.5v6M15 11.5h6',
);
const _textDecrease = LineGlyph(line: 'M3 19L8 6l5 13M4.8 14.5h6.4M15 11.5h6');
const _downloadRounded = LineGlyph(
  line: 'M12 3.5v11M7.3 10.5Q10.4 12.1 12 15 13.6 12.1 16.7 10.5M5 19.5h14',
);
const _stopCircleOutlined = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17z',
  fill: 'M9 9h6v6H9z',
);
const _playCircleOutline = LineGlyph(
  line: 'M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17z',
  fill: 'M10 8c2.8.8 4.6 2 6.2 4-1.6 2-3.4 3.2-6.2 4z',
);
const _playCircleFilled = LineGlyph(
  fill: 'M12 2.8a9.2 9.2 0 1 0 0 18.4 9.2 9.2 0 0 0 0-18.4z',
  cut: 'M10 8c2.8.8 4.6 2 6.2 4-1.6 2-3.4 3.2-6.2 4z',
  cutSolid: true,
);
const _pauseCircleFilled = LineGlyph(
  fill: 'M12 2.8a9.2 9.2 0 1 0 0 18.4 9.2 9.2 0 0 0 0-18.4z',
  cut: 'M10 8.7v6.6M14 8.7v6.6',
);
const _playArrowRounded = LineGlyph(
  line: 'M7.5 5c5 1.2 8.5 3.5 11.5 7-3 3.5-6.5 5.8-11.5 7z',
  accents: [(11.3, 12.0, 1.9)],
);
const _skipNext = LineGlyph(
  line: 'M6 5.5c4.5 1.2 7.5 3.3 10 6.5-2.5 3.2-5.5 5.3-10 6.5zM19 5.5v13',
);
const _skipPrevious = LineGlyph(
  line: 'M18 5.5c-4.5 1.2-7.5 3.3-10 6.5 2.5 3.2 5.5 5.3 10 6.5zM5 5.5v13',
);
const _addRounded = LineGlyph(line: 'M5.5 12h13M12 5.5v13');
const _removeRounded = LineGlyph(line: 'M5.5 12h13');
const _numbers = LineGlyph(
  line: 'M9.5 4L7.5 20M16.5 4l-2 16M4.5 9h16M3.5 15h16',
);
const _notes = LineGlyph(
  line: 'M5 6.5h14M5 12h14M5 17.5h8',
  accents: [(17.5, 17.5, 1.5)],
);
const _musicNoteOutlined = LineGlyph(
  line:
      'M9 17.5V5.5c3.5.3 6.5-.2 9-1.5v11.5M6.5 15a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z'
      'M15.5 13a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z',
);
const _moreVertRounded = LineGlyph(
  fill:
      'M12 2.8l2 2.5-2 2.5-2-2.5zM12 9.5l2 2.5-2 2.5-2-2.5zM12 16.2l2 2.5-2 2.5-2-2.5z',
);
const _lockOutlineRounded = LineGlyph(
  line: 'M6 10.5h12v9H6zM8 10.5V8.5C8 5.5 10 4.8 12 3c2 1.8 4 2.5 4 5.5v2',
  accents: [(12.0, 15.0, 1.6)],
);
const _imageOutlined = LineGlyph(
  line:
      'M5 4.5h14a1 1 0 0 1 1 1v13a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-13a1 1 0 0 1 1-1z'
      'M4 16l4.5-4.5 4 4 2.5-2.5 5 5',
  accents: [(15.5, 8.5, 1.5)],
);
const _homeOutlined = LineGlyph(
  line:
      'M3.5 11Q8.5 8.5 12 3.5 15.5 8.5 20.5 11M5.5 10.5v9.5h13v-9.5'
      'M9.8 20v-3c0-1.5 1.1-2 2.2-3 1.1 1 2.2 1.5 2.2 3V20',
  accents: [(12.0, 9.8, 1.3)],
);
const _gridViewOutlined = LineGlyph(
  line:
      'M4.5 4.5h5.8v5.8H4.5zM13.7 4.5h5.8v5.8h-5.8zM4.5 13.7h5.8v5.8H4.5z'
      'M13.7 13.7h5.8v5.8h-5.8z',
);
const _folderOffOutlined = LineGlyph(
  line: 'M3.5 6v12.5h17V8.5h-9L9.5 6zM9.7 11.5l4.6 4.5M14.3 11.5L9.7 16',
);
const _flagOutlined = LineGlyph(
  line: 'M6 21V4c4-1.5 8 1.5 12 0v9c-4 1.5-8-1.5-12 0',
  accents: [(12.0, 8.7, 1.7)],
);
const _filterVintageOutlined = LineGlyph(
  line:
      'M12 9.8C9.8 7.8 10 5 12 3c2 2 2.2 4.8 0 6.8z'
      'M12 14.2c2.2 2 2 4.8 0 6.8-2-2-2.2-4.8 0-6.8z'
      'M9.8 12C7.8 14.2 5 14 3 12c2-2 4.8-2.2 6.8 0z'
      'M14.2 12c2-2.2 4.8-2 6.8 0-2 2-4.8 2.2-6.8 0z',
);
const _favoriteOutlineRounded = LineGlyph(
  line:
      'M12 20C7 16 3.5 13 3.5 9A4.3 4.3 0 0 1 12 7.5 4.3 4.3 0 0 1 20.5 9c0 4-3.5 7-8.5 11z',
  accents: [(12.0, 12.6, 1.8)],
);
const _compareArrows = LineGlyph(
  line:
      'M20 8H8M10.5 4.5Q9.3 6.9 6 8 9.3 9.1 10.5 11.5M4 16h12'
      'M13.5 12.5Q14.7 14.9 18 16 14.7 17.1 13.5 19.5',
);
const _campaignOutlined = LineGlyph(
  line:
      'M4 10v4h3l9 4.5v-13L7 10zM8.5 14.7l1.2 4.8h2.6l-.9-3.4M19 9.5a3.8 3.8 0 0 1 0 5',
);
const _borderOuter = LineGlyph(
  line: 'M4 4h16v16H4zM7.5 7.5h9v9h-9z',
  accents: [(12.0, 12.0, 1.8)],
);
const _autoAwesomeRounded = LineGlyph(
  line: 'M11 5Q12.5 11 18 12.5 12.5 14 11 20 9.5 14 4 12.5 9.5 11 11 5z',
  accents: [(18.5, 5.5, 1.9)],
);

/// The drawing for each icon the app uses.
final lineGlyphs = <IconData, LineGlyph>{
  Icons.chevron_right_rounded: _chevronRightRounded,
  Icons.chevron_right: _chevronRightRounded,
  Icons.chevron_left_rounded: _chevronLeftRounded,
  Icons.chevron_left: _chevronLeftRounded,
  Icons.arrow_back: _arrowBack,
  Icons.expand_less_rounded: _expandLessRounded,
  Icons.close: _close,
  Icons.close_rounded: _close,
  Icons.search: _search,
  Icons.search_off: _searchOff,
  Icons.share: _share,
  Icons.share_outlined: _share,
  Icons.edit_outlined: _editOutlined,
  Icons.bookmark_border: _bookmarkBorder,
  Icons.bookmark: _bookmark,
  Icons.bookmark_add: _bookmarkAdd,
  Icons.bookmark_remove: _bookmarkRemove,
  Icons.tune: _tune,
  Icons.place_outlined: _placeOutlined,
  Icons.location_on_outlined: _placeOutlined,
  Icons.my_location: _myLocation,
  Icons.location_city: _locationCity,
  Icons.menu_book_outlined: _menuBookOutlined,
  Icons.auto_stories_outlined: _menuBookOutlined,
  Icons.auto_stories: _menuBookOutlined,
  Icons.menu_book: _menuBookOutlined,
  Icons.translate: _translate,
  Icons.translate_outlined: _translate,
  Icons.check_rounded: _checkRounded,
  Icons.check: _checkRounded,
  Icons.check_circle: _checkCircle,
  Icons.check_circle_rounded: _checkCircle,
  Icons.check_circle_outline: _checkCircleOutline,
  Icons.radio_button_unchecked: _radioButtonUnchecked,
  Icons.radio_button_checked: _radioButtonChecked,
  Icons.error_outline: _errorOutline,
  Icons.info_outline: _infoOutline,
  Icons.info_outline_rounded: _infoOutline,
  Icons.warning_amber_outlined: _warningAmberOutlined,
  Icons.refresh: _refresh,
  Icons.restart_alt_rounded: _refresh,
  Icons.undo_rounded: _undoRounded,
  Icons.repeat_rounded: _repeatRounded,
  Icons.wb_sunny_rounded: _wbSunnyRounded,
  Icons.wb_sunny_outlined: _wbSunnyRounded,
  Icons.light_mode_rounded: _wbSunnyRounded,
  Icons.light_mode_outlined: _wbSunnyRounded,
  Icons.wb_twilight_rounded: _wbTwilightRounded,
  Icons.wb_twilight: _wbTwilightRounded,
  Icons.sunny_snowing: _wbTwilightRounded,
  Icons.nightlight_round: _nightlightRound,
  Icons.nights_stay_rounded: _nightlightRound,
  Icons.nights_stay_outlined: _nightlightRound,
  Icons.nightlight_outlined: _nightlightRound,
  Icons.bedtime_rounded: _nightlightRound,
  Icons.bedtime_outlined: _nightlightRound,
  Icons.dark_mode_outlined: _nightlightRound,
  Icons.brightness_6_rounded: _brightness6Rounded,
  Icons.schedule_rounded: _scheduleRounded,
  Icons.alarm: _alarm,
  Icons.timer_outlined: _timerOutlined,
  Icons.history: _history,
  Icons.notifications_none_rounded: _notificationsNoneRounded,
  Icons.notifications_active_outlined: _notificationsActiveOutlined,
  Icons.notifications_off_outlined: _notificationsOffOutlined,
  Icons.mosque_outlined: _mosqueOutlined,
  Icons.mosque: _mosqueOutlined,
  Icons.mosque_rounded: _mosqueOutlined,
  Icons.headphones: _headphones,
  Icons.delete_outline: _deleteOutline,
  Icons.delete_forever_outlined: _deleteForeverOutlined,
  Icons.delete_sweep_outlined: _deleteForeverOutlined,
  Icons.wifi_off: _wifiOff,
  Icons.storage_outlined: _storageOutlined,
  Icons.star_outline_rounded: _starOutlineRounded,
  Icons.graphic_eq: _graphicEq,
  Icons.explore_outlined: _exploreOutlined,
  Icons.explore_off_outlined: _exploreOffOutlined,
  Icons.volume_down: _volumeDown,
  Icons.volume_up: _volumeUp,
  Icons.view_agenda_outlined: _viewAgendaOutlined,
  Icons.vibration: _vibration,
  Icons.turn_right: _turnRight,
  Icons.turn_left: _turnLeft,
  Icons.title: _title,
  Icons.text_fields: _title,
  Icons.format_size: _formatSize,
  Icons.text_increase: _textIncrease,
  Icons.text_decrease: _textDecrease,
  Icons.download_rounded: _downloadRounded,
  Icons.download_for_offline_outlined: _downloadRounded,
  Icons.system_update_rounded: _downloadRounded,
  Icons.stop_circle_outlined: _stopCircleOutlined,
  Icons.play_circle_outline: _playCircleOutline,
  Icons.play_circle_filled: _playCircleFilled,
  Icons.pause_circle_filled: _pauseCircleFilled,
  Icons.play_arrow_rounded: _playArrowRounded,
  Icons.skip_next: _skipNext,
  Icons.skip_previous: _skipPrevious,
  Icons.add_rounded: _addRounded,
  Icons.remove_rounded: _removeRounded,
  Icons.numbers: _numbers,
  Icons.notes: _notes,
  Icons.music_note_outlined: _musicNoteOutlined,
  Icons.more_vert_rounded: _moreVertRounded,
  Icons.lock_outline_rounded: _lockOutlineRounded,
  Icons.image_outlined: _imageOutlined,
  Icons.home_outlined: _homeOutlined,
  Icons.home_rounded: _homeOutlined,
  Icons.grid_view_outlined: _gridViewOutlined,
  Icons.grid_view_rounded: _gridViewOutlined,
  Icons.folder_off_outlined: _folderOffOutlined,
  Icons.flag_outlined: _flagOutlined,
  Icons.filter_vintage_outlined: _filterVintageOutlined,
  Icons.favorite_outline_rounded: _favoriteOutlineRounded,
  Icons.compare_arrows: _compareArrows,
  Icons.campaign_outlined: _campaignOutlined,
  Icons.border_outer: _borderOuter,
  Icons.auto_awesome_rounded: _autoAwesomeRounded,
  Icons.auto_awesome_outlined: _autoAwesomeRounded,
};
