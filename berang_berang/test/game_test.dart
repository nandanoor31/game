import 'package:berang_meluncur/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pemain otomatis: kejar panah kuning, hindari rintangan.
void _steer(World w) {
  const lanes = [-0.65, 0.0, 0.65];
  double cost(double lane) {
    var c = (lane - w.x).abs();
    for (final i in w.items) {
      final d = i.z - w.z;
      if (i.gone || d < 0 || d > 30) continue;
      final dx = (i.xAt(w.time + d / w.speed) - lane).abs();
      if (dx > 0.4) continue;
      if (i.kind == Kind.rock || i.kind == Kind.log) c += 100 - d;
      if (i.kind == Kind.whirl || i.kind == Kind.twig) c += 20;
      if (i.kind == Kind.boost) c -= 40;
      if (i.kind == Kind.drop) c -= 1;
    }
    return c;
  }

  w.targetX = lanes.reduce((a, b) => cost(a) <= cost(b) ? a : b);
}

World _play(World w) {
  w.pull = 1;
  w.launch();
  var n = 0;
  while ((w.phase == Phase.ride || w.phase == Phase.finish) && n++ < 30000) {
    if (w.phase == Phase.ride) _steer(w);
    w.step(1 / 60);
    if (w.phase == Phase.finish) w.flip();
  }
  return w;
}

void main() {
  test('tarikan terlalu kecil tidak meluncur', () {
    final w = World(const Level(0))..pull = 0.05;
    expect(w.launch(), isFalse);
  });

  test('semua 20 level bisa ditamatkan', () {
    for (var i = 0; i < kLevels; i++) {
      final w = _play(World(Level(i)));
      // ignore: avoid_print
      print('level ${i + 1}: ${w.phase.name} nyawa ${w.lives} '
          'posisi ${w.rank} waktu ${w.rideTime.toStringAsFixed(0)}');
      expect(w.phase, Phase.done, reason: 'level ${i + 1}');
    }
  });

  test('diam saja: level sulit sering gagal', () {
    var lost = 0;
    for (var i = 8; i < kLevels; i++) {
      final w = World(Level(i))..pull = 1;
      w.launch();
      for (var n = 0; n < 30000 && w.phase == Phase.ride; n++) {
        w.step(1 / 60);
      }
      if (w.phase == Phase.over) lost++;
    }
    expect(lost, greaterThan(4));
  });

  World atGap(double speed) {
    final w = World(const Level(0))
      ..phase = Phase.ride
      ..speed = speed;
    final gap = w.items.firstWhere((i) => i.kind == Kind.gap);
    w.z = gap.z - 4.2;
    for (var n = 0; n < 200; n++) {
      w.step(1 / 60);
      if (!w.airborne) break;
    }
    return w;
  }

  test('jurang: pelan jatuh, ngebut selamat', () {
    expect(atGap(30).lives, 2);
    expect(atGap(50).lives, 3);
  });

  test('batu: gelembung besar melindungi nyawa', () {
    for (final big in [true, false]) {
      final w = World(const Level(0))
        ..phase = Phase.ride
        ..speed = 30;
      final rock = w.items.firstWhere((i) => i.kind == Kind.rock);
      w
        ..z = rock.z - 0.1
        ..x = rock.x
        ..targetX = rock.x
        ..bubble = big ? 0.8 : 0;
      w.step(1 / 60);
      expect(w.lives, big ? 3 : 2);
    }
  });
}
