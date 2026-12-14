import 'dart:math';

import 'level.dart';

export 'level.dart';

/// Aturan permainan, tanpa urusan gambar.
enum Phase { aim, ride, finish, done, over }

enum Ev {
  drop,
  coin,
  pop,
  hit,
  smash,
  boost,
  jump,
  land,
  tumble,
  fall,
  flip,
  splash,
  over
}

const double kFlipTime = 0.55;
const double kBreak = 0.35; // gelembung minimal untuk menerobos

class Rival {
  Rival(this.x, this.speed, this.wave);
  final double x, speed, wave;
  double z = 0;
}

class World {
  World(this.level, {this.magnet = false, this.maxLives = 3})
      : items = buildLevel(level, Random(level.index * 97 + 11)),
        lives = maxLives,
        rivals = [
          for (var k = 0; k < level.rivals; k++)
            Rival(const [-0.7, 0.7, 0.0][k],
                30.0 + 11 * level.hard + k * 1.8, k * 2.1)
        ];

  final Level level;
  final bool magnet;
  final int maxLives;
  final List<Item> items;
  final List<Rival> rivals;

  Phase phase = Phase.aim;
  int lives;
  double pull = 0, z = 0, x = 0, targetX = 0, speed = 0, bubble = 0;
  double time = 0, rideTime = 0, flipTime = -1;
  double air = 0, airDur = 0, airPeak = 0; // lompatan tanjakan
  double finishTime = 0, finishDur = 0;
  double hurt = 0, safe = 0;
  int drops = 0, coins = 0, smashed = 0, flips = 0, rank = 0;

  double get length => level.length;
  double get progress => (z / length).clamp(0.0, 1.0);
  bool get flipping => flipTime >= 0;
  bool get airborne => airDur > 0;
  bool get canBreak => bubble >= kBreak;

  /// Tinggi lompatan saat ini (0 = di air).
  double get height => airborne ? sin(pi * air / airDur) * airPeak : 0;

  int get totalDrops =>
      items.where((i) => i.kind == Kind.drop && !i.air).length;
  int get position => 1 + rivals.where((r) => r.z > z).length;

  /// Lepas ketapel. Tarikan terlalu kecil diabaikan.
  bool launch() {
    if (phase != Phase.aim || pull < 0.15) {
      pull = 0;
      return false;
    }
    speed = 18 + 22 * pull;
    phase = Phase.ride;
    return true;
  }

  void steer(double delta) {
    targetX = (targetX + delta).clamp(-1.0, 1.0);
  }

  /// Salto saat melayang (lompatan tanjakan atau terjun akhir).
  bool flip() {
    if (flipping) return false;
    if (phase == Phase.ride && airborne) {
      // Boleh mulai agak terlambat, tetapi berisiko terguling.
      if (airDur - air < kFlipTime * 0.6) return false;
    } else if (phase == Phase.finish) {
      if (finishDur - finishTime < kFlipTime) return false;
    } else {
      return false;
    }
    flipTime = 0;
    return true;
  }

  List<Ev> step(double dt) {
    final ev = <Ev>[];
    time += dt;
    if (hurt > 0) hurt = max(0, hurt - dt);
    if (safe > 0) safe = max(0, safe - dt);
    if (phase == Phase.ride || phase == Phase.finish) {
      for (final r in rivals) {
        r.z += (r.speed + 2.5 * sin(time * 0.8 + r.wave)) * dt;
      }
    }
    if (flipping) {
      flipTime += dt;
      if (flipTime >= kFlipTime) {
        flipTime = -1;
        flips++;
        ev.add(Ev.flip);
      }
    }
    if (phase == Phase.ride) {
      _ride(dt, ev);
    } else if (phase == Phase.finish) {
      finishTime += dt;
      if (finishTime >= finishDur) {
        phase = Phase.done;
        flipTime = -1;
        ev.add(Ev.splash);
      }
    }
    return ev;
  }

  void _ride(double dt, List<Ev> ev) {
    rideTime += dt;
    x += (targetX - x) * min(1.0, dt * (airborne ? 6 : 9));
    final wasAir = airborne;
    if (!airborne) {
      final cruise = 24 + 10 * bubble + 4 * level.hard;
      speed += (cruise - speed) * min(1.0, dt * 0.6);
    }
    final before = z;
    z += speed * dt;

    for (final it in items) {
      if (it.z > z) break;
      if (it.gone || it.z <= before) continue;
      final dx = (x - it.xAt(time)).abs();
      if (it.kind == Kind.drop || it.kind == Kind.coin) {
        // Magnet menarik tetesan dan koin yang dekat.
        if (it.air != wasAir) continue;
        if (dx > 0.27 + 0.12 * bubble + (magnet ? 0.45 : 0)) continue;
        it.gone = true;
        if (it.kind == Kind.drop) {
          drops++;
          bubble = min(1.0, bubble + 0.1);
          ev.add(Ev.drop);
        } else {
          coins++;
          ev.add(Ev.coin);
        }
        continue;
      }
      if (wasAir || airborne) continue;
      switch (it.kind) {
        case Kind.boost:
          if (dx <= 0.34) {
            speed = min(62.0, max(speed + 16, 50));
            ev.add(Ev.boost);
          }
        case Kind.ramp:
          // Tanjakan jurang selebar lintasan; yang lain hanya satu jalur.
          final wide = _isGapRamp(it);
          if (wide || dx <= 0.36) _jump(wide, ev);
        case Kind.gap:
          _fall(it, ev);
          return;
        case Kind.rock || Kind.log:
          if (dx > (it.kind == Kind.log ? 0.36 : 0.27) || safe > 0) break;
          it.gone = true;
          speed *= 0.45;
          hurt = 0.6;
          safe = 1.0;
          if (canBreak) {
            bubble = 0;
            ev.add(Ev.pop);
          } else {
            _loseLife(ev, Ev.hit);
          }
        case Kind.twig:
          if (dx > 0.34) break;
          it.gone = true;
          if (canBreak) {
            smashed++;
            ev.add(Ev.smash);
          } else {
            speed *= 0.6;
            hurt = 0.35;
            ev.add(Ev.hit);
          }
        case Kind.whirl:
          if (dx > 0.36) break;
          it.gone = true;
          speed *= 0.55;
          hurt = 0.3;
          targetX = x > 0 ? -0.65 : 0.65;
          ev.add(Ev.hit);
        case Kind.drop || Kind.coin:
          break;
      }
      if (phase != Phase.ride) return;
    }

    if (airborne) {
      air += dt;
      if (air >= airDur) _land(ev);
      if (phase != Phase.ride) return;
    }

    if (z >= length) {
      rank = 1 + rivals.where((r) => r.z >= length).length;
      z = length;
      airDur = 0;
      flipTime = -1;
      phase = Phase.finish;
      finishTime = 0;
      finishDur = 1.6 + speed / 24;
      ev.add(Ev.jump);
    }
  }

  bool _isGapRamp(Item ramp) =>
      items.any((i) => i.kind == Kind.gap && (i.z - ramp.z - 4).abs() < 0.1);

  void _jump(bool overGap, List<Ev> ev) {
    air = 0;
    if (overGap && speed < 42) {
      airDur = 0.35; // terlalu pelan: jatuh di jurang
      airPeak = 0.5;
    } else {
      airDur = (overGap ? 0.55 : 0.45) + speed / 55;
      airPeak = 1 + speed / 30;
    }
    ev.add(Ev.jump);
  }

  void _land(List<Ev> ev) {
    airDur = 0;
    air = 0;
    for (final it in items) {
      if (it.kind == Kind.gap && z >= it.z && z <= it.z + it.len) {
        _fall(it, ev);
        return;
      }
    }
    if (flipping) {
      flipTime = -1;
      speed *= 0.5;
      hurt = 0.5;
      ev.add(Ev.tumble);
    } else {
      ev.add(Ev.land);
    }
  }

  /// Jatuh ke jurang: nyawa berkurang, ulang dari dekat jurang.
  void _fall(Item gap, List<Ev> ev) {
    airDur = 0;
    air = 0;
    flipTime = -1;
    bubble = 0;
    speed = 28;
    z = gap.z - 56;
    safe = 1.2;
    hurt = 0.8;
    _loseLife(ev, Ev.fall);
  }

  void _loseLife(List<Ev> ev, Ev why) {
    lives--;
    ev.add(why);
    if (lives <= 0) {
      lives = 0;
      phase = Phase.over;
      ev.add(Ev.over);
    }
  }

  bool get enoughDrops => drops >= totalDrops * 0.5;
  int get stars =>
      phase != Phase.done ? 0 : 1 + (enoughDrops ? 1 : 0) + (rank == 1 ? 1 : 0);
  int get score =>
      drops * 10 + coins * 5 + smashed * 25 + flips * 100 + lives * 100;
  int get reward => coins + stars * 10;
}
