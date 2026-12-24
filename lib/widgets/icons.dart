import 'package:flutter/widgets.dart';
import 'package:path_parsing/path_parsing.dart';

import '../theme.dart';

/// Line icons from the design, on a 24 by 24 grid.
const iconPaths = <String, String>{
  'back': 'M15 5l-7 7 7 7',
  'x': 'M6 6l12 12M18 6L6 18',
  'home': 'M4 11l8-7 8 7v9h-5.500v-6h-5v6H4z',
  'se': 'M4.5 11a6.5 6.5 0 1 0 13 0a6.5 6.5 0 1 0 -13 0zM16 16l4.500 4.500',
  'heart': 'M12 20S4 15.200 4 9.300A4.300 4.300 0 0 1 12 7a4.300 4.300 0 0 1 8 2.300C20 15.200 12 20 12 20z',
  'cart': 'M3 4h2.500l2.200 11h10.100l2.200-8H6.300M7.8 19.3a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0zM15.3 19.3a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0z',
  'me': 'M8.2 8a3.8 3.8 0 1 0 7.6 0a3.8 3.8 0 1 0 -7.6 0zM4.500 20c.8-3.900 3.800-6 7.500-6s6.700 2.100 7.500 6',
  'cat': 'M4 20V9.500a3.500 3.500 0 0 1 7 0V20zM13 20V9.500a3.500 3.500 0 0 1 7 0V20z',
  'bell': 'M6 10a6 6 0 0 1 12 0c0 5 2 6.500 2 6.500H4S6 15 6 10zM10 19.800a2.200 2.200 0 0 0 4 0',
  'filt': 'M4 7h9M17 7h3M4 17h3M11 17h9M13 7a2 2 0 1 0 4 0a2 2 0 1 0 -4 0zM7 17a2 2 0 1 0 4 0a2 2 0 1 0 -4 0z',
  'sort': 'M8 5v14M8 19l-3-3M8 19l3-3M16 19V5M16 5l-3 3M16 5l3 3',
  'clock': 'M4 12a8 8 0 1 0 16 0a8 8 0 1 0 -16 0zM12 7.500V12l3 2',
  'share': 'M12 15V4M12 4L8 8M12 4l4 4M6 12v7h12v-7',
  'zoom': 'M9 4H4v5M15 4h5v5M9 20H4v-5M15 20h5v-5',
  'truck': 'M3 6h11v10H3zM14 10h4l3 3v3h-7zM5.2 17.5a1.8 1.8 0 1 0 3.6 0a1.8 1.8 0 1 0 -3.6 0zM15.2 17.5a1.8 1.8 0 1 0 3.6 0a1.8 1.8 0 1 0 -3.6 0z',
  'bag': 'M5 8h14l1 12H4zM9 8V7a3 3 0 0 1 6 0v1',
  'ret': 'M4 9h11a5 5 0 0 1 0 10H8M4 9l4-4M4 9l4 4',
  'msg': 'M4 5h16v11H10l-4 4v-4H4z',
  'chk': 'M5 12.500l4.500 4.500L19 7',
  'pin': 'M12 21s7-6.200 7-11.500A7 7 0 0 0 5 9.500C5 14.800 12 21 12 21zM9.5 9.5a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0 -5 0z',
  'right': 'M9 5l7 7-7 7',
  'wifi': 'M3 9a13 13 0 0 1 18 0M6.500 12.500a8 8 0 0 1 11 0M10 16a3 3 0 0 1 4 0M4 4l16 16',
  'shop': 'M5 20V10a7 7 0 0 1 14 0v10zM9.500 20v-6h5v6',
  'minus': 'M6 12h12',
  'plus': 'M6 12h12M12 6v12',
  'bank': 'M4 9.500L12 5l8 4.500zM6 12v5M10 12v5M14 12v5M18 12v5M4 19.500h16',
  'cash': 'M3 7h18v10H3zM9.5 12a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0 -5 0zM6 10v4M18 10v4',
  'cardi': 'M3 6.500h18v11H3zM3 10.500h18M6.500 14.500h4',
  'call': 'M6 4h3l1.500 4.500L8.300 10a11 11 0 0 0 5.700 5.700l1.500-2.200L20 15v3a2 2 0 0 1-2 2A14 14 0 0 1 4 6a2 2 0 0 1 2-2z',
  'out': 'M14 5h5v14h-5M4 12h10M10.500 8.500L14 12l-3.500 3.500',
  'shield': 'M12 3l7.500 3v5.500c0 4.600-3 8-7.500 9.500-4.500-1.500-7.500-4.900-7.500-9.500V6zM8.800 12l2.400 2.400 4.200-4.400',
  'send': 'M4 12l16-7-6 15-3-6zM11 14l9-9',
  'cam': 'M4 8h3.500L9 5.500h6L16.500 8H20v11H4zM8.7 13a3.3 3.3 0 1 0 6.6 0a3.3 3.3 0 1 0 -6.6 0z',
  'more': 'M12 5.500v.01M12 12v.01M12 18.500v.01',
  'gear': 'M9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0zM12 3.500v2.500M12 18v2.500M3.500 12H6M18 12h2.500M6 6l1.800 1.800M16.200 16.200L18 18M18 6l-1.800 1.800M7.800 16.200L6 18',
  'tag': 'M12 4H5v7l9 9 7-7zM7.3 8a1.2 1.2 0 1 0 2.4 0a1.2 1.2 0 1 0 -2.4 0z',
  'mute': 'M6 10a6 6 0 0 1 9.500-4.800M18 10c0 5 2 6.500 2 6.500H8M10 19.800a2.200 2.200 0 0 0 4 0M4 4l16 16',
  'lap': 'M5.500 5.500h13V15h-13zM3 18.500h18',
  'lock': 'M6 11h12v9H6zM8.500 11V8a3.500 3.500 0 0 1 7 0v3',
  'phone': 'M8 3.500h8v17H8zM11 17.800h2',
  'bin': 'M5 7h14M9.500 7V4.500h5V7M7 7l1 13h8l1-13M10.500 11v5.500M13.500 11v5.500',
  'doc': 'M6.500 3.500H14l3.500 3.500v13.500h-11zM9.500 11h5M9.500 14.500h5',
  'ask': 'M3.5 12a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0 -17 0zM9.700 9.700a2.300 2.300 0 1 1 3.200 2.100c-.6.300-.9.700-.9 1.500M12 16v.01',
  'pen': 'M5 19l1-4L16 5l3 3L9 18z',
  'data': 'M7 19V5M7 5L4 8M7 5l3 3M17 5v14M17 19l-3-3M17 19l3-3',
  'food': 'M3.500 12h17a8.500 8.500 0 0 1-17 0zM9 20.500h6M9 8.800c-1.100-1.300 1.100-2.200 0-3.800M14 8.800c-1.100-1.300 1.100-2.200 0-3.800',
  'door': 'M5 20.500V11a7 7 0 0 1 14 0v9.500zM5 20.500h14M15 14v1.500',
  'bike': 'M2.800 16.500a3.200 3.200 0 1 0 6.400 0a3.200 3.200 0 1 0 -6.400 0zM14.800 16.500a3.200 3.200 0 1 0 6.400 0a3.200 3.200 0 1 0 -6.400 0zM6 16.500l3.500-6.500h5.500l3 6.500M9.500 10l3 6.500H6M8 7.500h3M13 6.500h2.500l1 3.500',
  'work': 'M4 8h16v11H4zM9 8V5.500h6V8M4 13h16',
};

const _starPath =
    'M12 2.800l2.800 5.900 6.400.8-4.700 4.400 1.200 6.400L12 17.200l-5.700 3.100 1.200-6.400L2.800 9.500l6.400-.8z';
const _badgePath =
    'M12 1.500l2.700 2.200 3.500-.3.900 3.400 3 1.800-1.300 3.400 1.300 3.400-3 1.800-.9 3.400-3.500-.3L12 22.500l-2.700-2.200-3.500.3-.9-3.400-3-1.800L3.200 12 1.900 8.600l3-1.800.9-3.400 3.500.3z';

final _cache = <String, Path>{};

/// Turns SVG path data into a [Path]. Results are kept, so painting stays cheap.
Path svgPath(String data) => _cache.putIfAbsent(data, () {
  final p = _Proxy();
  writeSvgPathDataToPath(data, p);
  return p.path;
});

class _Proxy extends PathProxy {
  final path = Path();
  @override
  void close() => path.close();
  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) =>
      path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

/// A line icon. Decorative: the control around it carries the label.
class Ic extends StatelessWidget {
  const Ic(this.name, {super.key, this.size = 24, this.color, this.fill = false, this.width = 1.8});
  final String name;
  final double size, width;
  final Color? color;
  final bool fill;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _IconPainter(iconPaths[name]!, color ?? C.ink, width, fill),
  );
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.data, this.color, this.width, this.fill);
  final String data;
  final Color color;
  final double width;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final path = svgPath(data);
    if (fill) canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_IconPainter o) =>
      o.data != data || o.color != color || o.width != width || o.fill != fill;
}

/// One star, filled from the left by [amount] (0 to 1).
class StarIcon extends StatelessWidget {
  const StarIcon({super.key, this.size = 15, this.amount = 1});
  final double size, amount;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _StarPainter(amount));
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.amount);
  final double amount;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final path = svgPath(_starPath);
    if (amount < 1) canvas.drawPath(path, Paint()..color = const Color(0xFF514C62));
    if (amount <= 0) return;
    if (amount < 1) canvas.clipRect(Rect.fromLTWH(0, 0, 24 * amount, 24));
    canvas.drawPath(path, Paint()..color = C.star);
  }

  @override
  bool shouldRepaint(_StarPainter o) => o.amount != amount;
}

/// The violet tick shown beside shops that were checked.
class Verified extends StatelessWidget {
  const Verified({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Verified shop',
    child: CustomPaint(size: Size.square(size), painter: const _BadgePainter()),
  );
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(svgPath(_badgePath), Paint()..color = C.violet);
    canvas.drawPath(
      svgPath('M8 12.200l2.800 2.800L16 9.600'),
      Paint()
        ..color = C.on
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BadgePainter o) => false;
}
