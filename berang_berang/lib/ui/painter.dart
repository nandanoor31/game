import 'dart:math';

import 'package:flutter/material.dart';

import '../game/world.dart';

class Zone {
  const Zone(this.sky1, this.sky2, this.ground, this.wall, this.rim,
      this.water1, this.water2);
  final Color sky1, sky2, ground, wall, rim, water1, water2;
}

const zones = [
  // hutan
  Zone(Color(0xFF4FB8F0), Color(0xFFCDEFFF), Color(0xFF5DBB63),
      Color(0xFFFFA63D), Color(0xFFFFD27A), Color(0xFF38C7E8), Color(0xFF2FB6DC)),
  // gua kristal
  Zone(Color(0xFF1B1446), Color(0xFF5A3D9A), Color(0xFF2C2160),
      Color(0xFF8B5CF6), Color(0xFFC4A7FF), Color(0xFF3AA9E0), Color(0xFF3296CC)),
  // kota senja
  Zone(Color(0xFFFF8A65), Color(0xFFFFE0A8), Color(0xFF6E7F99),
      Color(0xFFEF4E6B), Color(0xFFFF9BAC), Color(0xFF40C4D8), Color(0xFF35AFC4)),
  // gunung salju
  Zone(Color(0xFF7FB2E5), Color(0xFFEAF6FF), Color(0xFFF2F8FF),
      Color(0xFF5AA9D6), Color(0xFFFFFFFF), Color(0xFF9BE0F5), Color(0xFF8AD3EC)),
  // laut badai
  Zone(Color(0xFF1E2A38), Color(0xFF5B6B7C), Color(0xFF17506B),
      Color(0xFFE0B03A), Color(0xFFFFE08A), Color(0xFF2B8C9E), Color(0xFF247B8C)),
];

double _curve(double z) => 2.2 * sin(z / 55) + 1.2 * sin(z / 23 + 1);
double _slope(double z) =>
    2.2 / 55 * cos(z / 55) + 1.2 / 23 * cos(z / 23 + 1);

const double _cam = 7; // jarak kamera di belakang berang-berang
const double _far = 120;
const _rivalFur = [Color(0xFF7C8798), Color(0xFFD9822B), Color(0xFF4B4B5C)];

/// Hiasan yang dibeli di toko.
class Look {
  const Look({this.ring = false, this.hat = false});
  final bool ring, hat;
}

class GamePainter extends CustomPainter {
  GamePainter(this.w, this.t,
      {required Listenable repaint, this.look = const Look()})
      : super(repaint: repaint);
  final World w;
  final double Function() t;
  final Look look;

  late Size _s;
  double get _u => _s.width / 400;
  double get _horizon => _s.height * 0.30;
  double get _baseY => _s.height * 0.74;
  double get _half => _s.width * 0.40;
  Zone get _zone => zones[w.level.map];

  double _scale(double rel) => _cam / (rel + _cam);

  /// Titik layar untuk posisi (samping, jarak di depan, tinggi).
  Offset _p(double x, double rel, [double lift = 0]) {
    final s = _scale(rel);
    final bend =
        (_curve(w.z + rel) - _curve(w.z) - _slope(w.z) * rel) * _half * s;
    return Offset(
      _s.width / 2 + bend + (x - w.x * 0.55) * _half * s,
      _horizon + (_baseY - _horizon) * s - lift * _u * s,
    );
  }

  Paint _fill(Color c) => Paint()..color = c;

  void _quad(Canvas c, Offset a, Offset b, Offset d, Offset e, Color color) {
    c.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(d.dx, d.dy)
          ..lineTo(e.dx, e.dy)
          ..close(),
        _fill(color));
  }

  @override
  void paint(Canvas canvas, Size size) {
    _s = size;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (w.phase == Phase.finish || w.phase == Phase.done) {
      _sea(canvas);
    } else {
      _sky(canvas, _zone);
      _track(canvas);
      _items(canvas);
      _rivalsDraw(canvas);
      if (w.phase == Phase.aim) {
        _sling(canvas);
      } else {
        _player(canvas);
        if (w.speed > 42) _speedLines(canvas);
      }
      if (w.level.map == 3) _snow(canvas);
      if (w.level.map == 4) _rain(canvas);
    }
    canvas.restore();
  }

  void _player(Canvas c) {
    final ground = _p(w.x, 0);
    final high = w.height;
    if (!w.airborne) {
      _spray(c);
    } else {
      c.drawOval(
          Rect.fromCenter(
              center: ground,
              width: (90 - high * 14) * _u,
              height: (22 - high * 3) * _u),
          _fill(const Color(0x55002244)));
    }
    drawOtter(c, ground - Offset(0, high * 62 * _u), _u * (1 + high * 0.05),
        w.bubble,
        tilt: (w.targetX - w.x) * 0.5,
        angle: w.flipping ? w.flipTime / kFlipTime * 2 * pi : 0,
        blink: w.hurt > 0 && (w.hurt * 14).floor().isEven,
        shadow: !w.airborne,
        ring: look.ring,
        hat: look.hat);
  }

  void _rivalsDraw(Canvas c) {
    for (var k = 0; k < w.rivals.length; k++) {
      final r = w.rivals[k];
      final rel = w.phase == Phase.aim ? 3.0 + k * 2 : r.z - w.z;
      if (rel < -2.5 || rel > _far * 0.7) continue;
      final x = w.phase == Phase.aim
          ? (k.isEven ? -0.75 : 0.75)
          : r.x + 0.15 * sin(t() + k);
      drawOtter(c, _p(x, rel), _u * _scale(rel), 0, fur: _rivalFur[k % 3]);
    }
  }

  void _sky(Canvas c, Zone zone) {
    final r = Offset.zero & _s;
    c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [zone.sky1, zone.sky2])
              .createShader(r));
    c.drawRect(Rect.fromLTRB(0, _horizon, _s.width, _s.height),
        _fill(zone.ground));
  }

  Item? _gapAt(double z) {
    for (final it in w.items) {
      if (it.kind == Kind.gap && z >= it.z && z <= it.z + it.len) return it;
    }
    return null;
  }

  void _track(Canvas c) {
    const seg = 3.0;
    final zone = _zone;
    final first = ((w.z - 6) / seg).floor();
    final last = ((w.z + _far) / seg).floor();
    for (var i = last; i >= first; i--) {
      final z0 = i * seg, z1 = z0 + seg;
      if (z0 > w.length) continue;
      final a = max(z0 - w.z, -_cam * 0.55);
      final b = z1 - w.z;
      if (b <= a) continue;
      final odd = i.isOdd;
      if (i % 4 == 0 && z0 > w.z - 3) {
        _scenery(c, z0 - w.z, i, -1);
        _scenery(c, z0 - w.z, i + 1, 1);
      }
      if (_gapAt(z0 + seg / 2) != null) {
        // jurang: lubang gelap bertepi merah putih
        _quad(c, _p(-1.5, a), _p(1.5, a), _p(1.5, b), _p(-1.5, b),
            const Color(0xFF14101F));
        if (_gapAt(z0 - seg / 2) == null) {
          for (var n = 0; n < 8; n++) {
            final l = -1.12 + n * 0.28;
            _quad(c, _p(l, a, 10), _p(l + 0.28, a, 10), _p(l + 0.28, a),
                _p(l, a), n.isEven ? const Color(0xFFE5484D) : Colors.white);
          }
        }
        continue;
      }
      // dasar perosotan
      _quad(c, _p(-1.12, a), _p(1.12, a), _p(1.12, b), _p(-1.12, b),
          odd ? zone.water1 : zone.water2);
      // dinding kiri dan kanan
      for (final side in const [-1.0, 1.0]) {
        final wall = Color.lerp(zone.wall, Colors.black, odd ? 0.08 : 0)!;
        _quad(c, _p(side * 1.12, a), _p(side * 1.45, a, 62),
            _p(side * 1.45, b, 62), _p(side * 1.12, b), wall);
        _quad(c, _p(side * 1.45, a, 62), _p(side * 1.6, a, 62),
            _p(side * 1.6, b, 62), _p(side * 1.45, b, 62), zone.rim);
      }
      // garis riak
      if (i % 3 == 0) {
        for (final lx in const [-0.34, 0.34]) {
          _quad(c, _p(lx - 0.012, a), _p(lx + 0.012, a), _p(lx + 0.012, b),
              _p(lx - 0.012, b), const Color(0x55FFFFFF));
        }
      }
    }
    if (w.length - w.z < _far) _finish(c, w.length - w.z);
  }

  void _scenery(Canvas c, double rel, int i, double side) {
    final x = side * (2.2 + (i * 37 % 10) / 8);
    final base = _p(x, rel);
    final k = _scale(rel) * _u;
    Rect box(double dx, double dy, double wid, double hei) =>
        Rect.fromLTWH(base.dx + dx * k, base.dy + dy * k, wid * k, hei * k);
    void tri(double half, double bottom, double height, Color col) {
      c.drawPath(
          Path()
            ..moveTo(base.dx - half * k, base.dy - bottom * k)
            ..lineTo(base.dx + half * k, base.dy - bottom * k)
            ..lineTo(base.dx, base.dy - (bottom + height) * k)
            ..close(),
          _fill(col));
    }

    switch (w.level.map) {
      case 0 || 3:
        final snowy = w.level.map == 3;
        c.drawRect(box(-9, -90, 18, 90), _fill(const Color(0xFF8A5A36)));
        for (var n = 0; n < 3; n++) {
          tri(70.0 - n * 16, 70.0 + n * 45, 85,
              n.isEven ? const Color(0xFF2E8B57) : const Color(0xFF37A166));
          if (snowy) tri(30.0 - n * 6, 120.0 + n * 45, 36, Colors.white);
        }
      case 1:
        final h = 130.0 + i * 23 % 90;
        c.drawPath(
            Path()
              ..moveTo(base.dx - 30 * k, base.dy)
              ..lineTo(base.dx - 18 * k, base.dy - h * 0.75 * k)
              ..lineTo(base.dx, base.dy - h * k)
              ..lineTo(base.dx + 22 * k, base.dy - h * 0.7 * k)
              ..lineTo(base.dx + 30 * k, base.dy)
              ..close(),
            _fill(i % 3 == 0
                ? const Color(0xDD67E8F9)
                : const Color(0xDDE879F9)));
      case 2:
        final h = 200.0 + i * 53 % 160;
        c.drawRect(box(-45, -h, 90, h), _fill(const Color(0xFF4A5A78)));
        for (var row = 0; row < 4; row++) {
          for (var col = 0; col < 3; col++) {
            c.drawRect(box(-33.0 + col * 25, -h + 18 + row * 38, 14, 18),
                _fill(const Color(0xFFFFE08A)));
          }
        }
      default:
        // karang dan mercusuar
        if (i % 5 == 0) {
          c.drawRect(box(-18, -220, 36, 220), _fill(Colors.white));
          c.drawRect(box(-18, -160, 36, 40), _fill(const Color(0xFFE5484D)));
          c.drawCircle(Offset(base.dx, base.dy - 235 * k), 20 * k,
              _fill(const Color(0xFFFFF3B0)));
        } else {
          tri(60, 0, 90, const Color(0xFF36424F));
          tri(36, 0, 130, const Color(0xFF465564));
        }
    }
  }

  void _finish(Canvas c, double rel) {
    if (rel < -2) return;
    final k = _scale(rel) * _u;
    final l = _p(-1.3, rel), r = _p(1.3, rel);
    for (final o in [l, r]) {
      c.drawRect(Rect.fromLTWH(o.dx - 7 * k, o.dy - 220 * k, 14 * k, 220 * k),
          _fill(Colors.white));
    }
    final cell = (r.dx - l.dx) / 10;
    for (var i = 0; i < 10; i++) {
      for (var j = 0; j < 2; j++) {
        c.drawRect(
            Rect.fromLTWH(l.dx + i * cell, l.dy - 220 * k + j * cell, cell + 0.5,
                cell + 0.5),
            _fill((i + j).isEven ? Colors.black : Colors.white));
      }
    }
  }

  void _items(Canvas c) {
    for (final it in w.items.reversed) {
      final rel = it.z - w.z;
      if (it.gone || rel > _far * 0.8 || rel < -2) continue;
      if (it.kind == Kind.gap) continue;
      final ix = it.xAt(w.time);
      final o = _p(ix, rel, it.air ? 120 : 0);
      final k = _scale(rel) * _u;
      switch (it.kind) {
        case Kind.drop:
          final y = o.dy - (26 + 5 * sin(t() * 5 + it.z)) * k;
          c.drawPath(
              Path()
                ..moveTo(o.dx, y - 30 * k)
                ..quadraticBezierTo(o.dx + 26 * k, y + 4 * k, o.dx, y + 18 * k)
                ..quadraticBezierTo(
                    o.dx - 26 * k, y + 4 * k, o.dx, y - 30 * k),
              _fill(const Color(0xFFF2FDFF)));
          c.drawCircle(
              Offset(o.dx, y), 11 * k, _fill(const Color(0xFF2E8BFF)));
        case Kind.coin:
          final y = o.dy - 30 * k;
          final wide = (cos(t() * 4 + it.z).abs() * 0.7 + 0.3) * 36 * k;
          c.drawOval(
              Rect.fromCenter(
                  center: Offset(o.dx, y), width: wide, height: 36 * k),
              _fill(const Color(0xFFFFC107)));
          c.drawOval(
              Rect.fromCenter(
                  center: Offset(o.dx, y),
                  width: wide * 0.55,
                  height: 20 * k),
              _fill(const Color(0xFFFFE47A)));
        case Kind.rock:
          c.drawPath(
              Path()
                ..moveTo(o.dx - 42 * k, o.dy)
                ..lineTo(o.dx - 30 * k, o.dy - 40 * k)
                ..lineTo(o.dx - 4 * k, o.dy - 56 * k)
                ..lineTo(o.dx + 30 * k, o.dy - 38 * k)
                ..lineTo(o.dx + 44 * k, o.dy)
                ..close(),
              _fill(const Color(0xFF596275)));
          c.drawCircle(Offset(o.dx - 8 * k, o.dy - 36 * k), 9 * k,
              _fill(const Color(0xFF8490A8)));
        case Kind.log:
          final body = Rect.fromCenter(
              center: Offset(o.dx, o.dy - 22 * k),
              width: 130 * k,
              height: 40 * k);
          c.drawRRect(
              RRect.fromRectAndRadius(body, Radius.circular(20 * k)),
              _fill(const Color(0xFF8A5A36)));
          c.drawOval(
              Rect.fromCenter(
                  center: Offset(body.right - 14 * k, body.center.dy),
                  width: 26 * k,
                  height: 36 * k),
              _fill(const Color(0xFFE2B77E)));
          c.drawCircle(Offset(body.right - 14 * k, body.center.dy), 7 * k,
              _fill(const Color(0xFF8A5A36)));
        case Kind.twig:
          final line = Paint()
            ..color = const Color(0xFF7A4A24)
            ..strokeWidth = 13 * k
            ..strokeCap = StrokeCap.round;
          c.drawLine(Offset(o.dx - 52 * k, o.dy - 8 * k),
              Offset(o.dx + 52 * k, o.dy - 24 * k), line);
          c.drawLine(Offset(o.dx - 8 * k, o.dy - 15 * k),
              Offset(o.dx + 8 * k, o.dy - 46 * k), line);
          c.drawCircle(Offset(o.dx + 14 * k, o.dy - 50 * k), 13 * k,
              _fill(const Color(0xFF62C462)));
        case Kind.whirl:
          for (var n = 0; n < 4; n++) {
            final wid = (110 - n * 24) * k;
            c.drawArc(
                Rect.fromCenter(center: o, width: wid, height: wid * 0.4),
                t() * 5 + n * 1.7,
                4.4,
                false,
                Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 7 * k
                  ..color = n.isEven ? Colors.white : const Color(0xFF12507A));
          }
        case Kind.boost:
          for (var n = 0; n < 3; n++) {
            final a = rel + n * 1.3;
            _quad(c, _p(ix - 0.26, a), _p(ix, a + 1.4), _p(ix + 0.26, a),
                _p(ix, a + 0.6), const Color(0xFFFFE23D));
          }
        case Kind.ramp:
          _ramp(c, rel);
          break;
        case Kind.gap:
          break;
      }
    }
  }

  void _ramp(Canvas c, double rel) {
    // Tanjakan jurang selebar lintasan, yang lain satu jalur.
    final it = w.items.firstWhere(
        (i) => i.kind == Kind.ramp && (i.z - w.z - rel).abs() < 0.01);
    final wide = _gapAt(it.z + 5) != null;
    final x = wide ? 0.0 : it.x;
    final half = wide ? 1.1 : 0.32;
    final a = max(rel - 1.5, -_cam * 0.5), b = rel + 2.5;
    _quad(c, _p(x - half, a), _p(x + half, a), _p(x + half, b, 46),
        _p(x - half, b, 46), const Color(0xFFFFCB2B));
    for (var n = 1; n <= 3; n++) {
      final q = n / 4;
      final z = a + (b - a) * q;
      _quad(
          c,
          _p(x - half * 0.8, z, 46 * q),
          _p(x, z + 0.7, 46 * q + 8),
          _p(x + half * 0.8, z, 46 * q),
          _p(x, z + 0.3, 46 * q + 3),
          const Color(0xFF9A5B00));
    }
  }

  void _spray(Canvas c) {
    final o = _p(w.x, 0);
    for (var i = 0; i < 26; i++) {
      final life = (t() * 2.2 + i * 0.137) % 1.0;
      final side = i.isEven ? -1 : 1;
      final dx = side * (26 + life * 55 + i % 5 * 4) * _u;
      final dy = (8 + life * 70 - sin(life * pi) * 34) * _u;
      c.drawCircle(
          o + Offset(dx, dy),
          (7 - life * 5) * _u,
          _fill(Colors.white.withValues(alpha: (1 - life) * 0.85)));
    }
  }

  void _speedLines(Canvas c) {
    final p = Paint()
      ..color = const Color(0x77FFFFFF)
      ..strokeWidth = 3 * _u;
    final mid = Offset(_s.width / 2, _horizon);
    for (var i = 0; i < 14; i++) {
      final ang = i * 2 * pi / 14 + 0.2;
      final life = (t() * 1.8 + i * 0.31) % 1.0;
      final dir = Offset(cos(ang), sin(ang));
      c.drawLine(mid + dir * (180 + life * 260) * _u,
          mid + dir * (240 + life * 300) * _u, p);
    }
  }

  void _snow(Canvas c) {
    for (var i = 0; i < 60; i++) {
      final y = (i * 91.0 + t() * (60 + i % 5 * 20)) % _s.height;
      final x = (i * 137.0 + 20 * sin(t() + i)) % _s.width;
      c.drawCircle(
          Offset(x, y), (1.5 + i % 3) * _u, _fill(const Color(0xCCFFFFFF)));
    }
  }

  void _rain(Canvas c) {
    final p = Paint()
      ..color = const Color(0x77CFE8FF)
      ..strokeWidth = 1.5 * _u;
    for (var i = 0; i < 70; i++) {
      final y = (i * 83.0 + t() * 700) % _s.height;
      final x = (i * 149.0 - t() * 120) % _s.width;
      c.drawLine(Offset(x, y), Offset(x - 5 * _u, y + 24 * _u), p);
    }
    if (t() % 6 < 0.12) {
      c.drawRect(Offset.zero & _s, _fill(const Color(0x55FFFFFF)));
    }
  }

  void _sling(Canvas c) {
    final o = _p(0, 0);
    final pos = o + Offset(0, w.pull * 90 * _u);
    final l = o + Offset(-120 * _u, -40 * _u);
    final r = o + Offset(120 * _u, -40 * _u);
    final rope = Paint()
      ..color = const Color(0xFFD9A760)
      ..strokeWidth = 8 * _u
      ..strokeCap = StrokeCap.round;
    for (final post in [l, r]) {
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(post.dx - 9 * _u, post.dy - 14 * _u, 18 * _u, 80 * _u),
              Radius.circular(7 * _u)),
          _fill(const Color(0xFF8A5A36)));
    }
    drawOtter(c, pos, _u, 0, ring: look.ring, hat: look.hat);
    c.drawLine(l, pos + Offset(0, -20 * _u), rope);
    c.drawLine(r, pos + Offset(0, -20 * _u), rope);
  }

  /// Bagian akhir: melayang dari ujung perosotan lalu nyemplung ke laut.
  void _sea(Canvas c) {
    final done = w.phase == Phase.done;
    final q = done ? 1.0 : (w.finishTime / w.finishDur).clamp(0.0, 1.0);
    _sky(
        c,
        const Zone(
            Color(0xFF2E9BE8),
            Color(0xFFFFE7B8),
            Color(0xFF1479B8),
            Colors.white,
            Colors.white,
            Colors.white,
            Colors.white));
    c.drawCircle(Offset(_s.width * 0.76, _horizon - 70 * _u), 38 * _u,
        _fill(const Color(0xFFFFF3B0)));
    // ombak bergerak mendekat
    for (var i = 0; i < 14; i++) {
      final life = (i / 14 + t() * 0.25) % 1.0;
      final y = _horizon + life * life * (_s.height - _horizon);
      for (var j = 0; j < 4; j++) {
        final x = ((i * 97 + j * 131) % 400) * _u;
        c.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, (14 + 60 * life) * _u, (2 + 5 * life) * _u),
                const Radius.circular(9)),
            _fill(const Color(0x77FFFFFF)));
      }
    }
    final high = sin(q * pi);
    final y = _s.height * (0.58 + 0.20 * q) - high * _s.height * 0.30;
    final o = Offset(_s.width / 2 + w.x * 40 * _u * (1 - q), y);
    c.drawOval(
        Rect.fromCenter(
            center: Offset(o.dx, _s.height * 0.80),
            width: (110 - 50 * high) * _u,
            height: (26 - 12 * high) * _u),
        _fill(const Color(0x44003355)));
    final angle = w.flipping ? w.flipTime / kFlipTime * 2 * pi : 0.0;
    drawOtter(c, o, _u * 1.15, w.bubble,
        angle: angle, shadow: false, ring: look.ring, hat: look.hat);
    if (done) {
      for (var i = 0; i < 24; i++) {
        final ang = pi + i * pi / 23;
        final d = (60 + i % 4 * 22) * _u;
        c.drawCircle(o + Offset(cos(ang) * d * 1.3, sin(ang) * d),
            (6 + i % 3 * 3) * _u, _fill(const Color(0xDDFFFFFF)));
      }
    }
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}

/// Berang-berang dilihat dari belakang, menggendong gelembung air.
void drawOtter(Canvas c, Offset o, double u, double bubble,
    {double tilt = 0,
    double angle = 0,
    bool blink = false,
    bool shadow = true,
    bool ring = false,
    bool hat = false,
    Color fur = const Color(0xFF9A6238)}) {
  final dark = Color.lerp(fur, Colors.black, 0.3)!;
  const belly = Color(0xFFE9C79C);
  Paint f(Color col) => Paint()..color = col;
  Rect oval(double x, double y, double w, double h) =>
      Rect.fromCenter(center: Offset(x * u, y * u), width: w * u, height: h * u);

  c.save();
  c.translate(o.dx, o.dy - 34 * u);
  c.rotate(angle + tilt);
  final body = blink ? Colors.white : fur;
  // bayangan air
  if (shadow) c.drawOval(oval(0, 40, 100, 24), f(const Color(0x33003355)));
  // kaki
  c.drawOval(oval(-28, 28, 26, 18), f(dark));
  c.drawOval(oval(28, 28, 26, 18), f(dark));
  // badan dan kepala
  c.drawOval(oval(0, 2, 70, 74), f(body));
  c.drawCircle(Offset(-24 * u, -58 * u), 10 * u, f(dark));
  c.drawCircle(Offset(24 * u, -58 * u), 10 * u, f(dark));
  c.drawCircle(Offset(-24 * u, -58 * u), 5 * u, f(belly));
  c.drawCircle(Offset(24 * u, -58 * u), 5 * u, f(belly));
  c.drawOval(oval(0, -40, 60, 50), f(body));
  // pipi
  c.drawOval(oval(-27, -32, 14, 16), f(belly));
  c.drawOval(oval(27, -32, 14, 16), f(belly));
  // lengan memeluk gelembung
  c.drawOval(oval(-36, -2, 20, 38), f(dark));
  c.drawOval(oval(36, -2, 20, 38), f(dark));
  // ekor
  c.drawPath(
      Path()
        ..moveTo(-15 * u, 26 * u)
        ..quadraticBezierTo(-10 * u, 66 * u, 0, 74 * u)
        ..quadraticBezierTo(10 * u, 66 * u, 15 * u, 26 * u)
        ..close(),
      f(dark));
  if (ring) {
    for (var i = 0; i < 8; i++) {
      c.drawArc(
          oval(0, 18, 92, 42),
          i * pi / 4,
          pi / 4,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 12 * u
            ..color = i.isEven ? const Color(0xFFE5484D) : Colors.white);
    }
  }
  if (bubble > 0) {
    final r = (14 + 28 * bubble) * u;
    c.drawCircle(Offset.zero, r, f(const Color(0x6640E6FF)));
    // Lingkaran emas = sudah bisa menerobos ranting.
    c.drawCircle(
        Offset.zero,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (bubble >= kBreak ? 5 : 3) * u
          ..color = bubble >= kBreak
              ? const Color(0xFFFFD43B)
              : const Color(0xEEFFFFFF));
    c.drawOval(
        Rect.fromCenter(
            center: Offset(-r * 0.4, -r * 0.42),
            width: r * 0.5,
            height: r * 0.3),
        f(const Color(0xDDFFFFFF)));
  }
  if (hat) {
    c.drawOval(oval(0, -62, 66, 18), f(const Color(0xFFD9A441)));
    c.drawOval(oval(0, -70, 36, 26), f(const Color(0xFFF2C866)));
    c.drawRect(oval(0, -64, 35, 6), f(const Color(0xFFE5484D)));
  }
  c.restore();
}
