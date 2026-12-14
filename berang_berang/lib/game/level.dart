import 'dart:math';

enum Kind { drop, coin, twig, rock, log, whirl, boost, ramp, gap }

class Item {
  Item(this.z, this.x, this.kind, {this.air = false, this.len = 0});
  final double z; // jarak dari awal lintasan (meter)
  final double x; // -1 kiri .. 1 kanan
  final Kind kind;
  final bool air; // hanya bisa diambil saat melayang
  final double len; // panjang jurang
  bool gone = false;

  /// Posisi samping saat ini; batang kayu bergeser kiri-kanan.
  double xAt(double time) =>
      kind == Kind.log ? 0.66 * sin(time * 1.7 + z) : x;
}

const mapNames = [
  'Hutan',
  'Gua Kristal',
  'Kota Senja',
  'Gunung Salju',
  'Laut Badai'
];
const int kLevels = 20;
const double kGapLen = 20;

class Level {
  const Level(this.index);
  final int index; // 0..19
  int get map => index ~/ 4;
  int get stage => index % 4;
  double get hard => index / (kLevels - 1);
  double get length => 900.0 + stage * 140 + map * 90;
  int get rivals => 1 + (index >= 4 ? 1 : 0) + (index >= 12 ? 1 : 0);
  int get gaps => 1 + map ~/ 2 + (stage >= 2 ? 1 : 0);
  String get name => '${mapNames[map]} ${stage + 1}';
}

const _lanes = [-0.65, 0.0, 0.65];

List<Item> buildLevel(Level lv, Random r) {
  final list = <Item>[];
  final gapAt = [
    for (var i = 1; i <= lv.gaps; i++) lv.length * i / (lv.gaps + 1)
  ];
  // Jurang: panah kuning, tanjakan, lalu lubang.
  for (final g in gapAt) {
    final lane = _lanes[r.nextInt(3)];
    list
      ..add(Item(g - 18, lane, Kind.boost))
      ..add(Item(g, 0, Kind.ramp))
      ..add(Item(g + 4, 0, Kind.gap, len: kGapLen));
    for (var i = 0; i < 4; i++) {
      list.add(Item(g + 14 + i * 8, lane * 0.5, Kind.drop, air: true));
    }
  }

  var z = 45.0;
  while (z < lv.length - 80) {
    final near = gapAt.where((g) => z > g - 60 && z < g + 85);
    if (near.isNotEmpty) {
      z = near.first + 85;
      continue;
    }
    final lane = _lanes[r.nextInt(3)];
    final other = _lanes[(_lanes.indexOf(lane) + 1 + r.nextInt(2)) % 3];
    final step = 27.0 - 9 * lv.hard;
    final roll = r.nextInt(100);
    final roomForRamp = z < lv.length - 190 &&
        !gapAt.any((g) => g > z && g - z < 170);
    if (roll < 17) {
      for (var i = 0; i < 4; i++) {
        list.add(Item(z + i * 4, lane, Kind.drop));
      }
      z += step;
    } else if (roll < 36 + lv.map * 4) {
      list
        ..add(Item(z, lane, Kind.rock))
        ..add(Item(z, other, Kind.drop));
      z += step;
    } else if (roll < 48 + lv.map * 4) {
      list.add(Item(z, lane, Kind.twig));
      z += step;
    } else if (roll < 57 + lv.map * 4) {
      for (var i = 0; i < 5; i++) {
        list.add(Item(z + i * 4, lane, Kind.coin));
      }
      z += step + 4;
    } else if (roll < 66 + lv.map * 4 && lv.map >= 1) {
      list.add(Item(z, 0, Kind.log));
      z += step;
    } else if (roll < 74 + lv.map * 4 && lv.map >= 2) {
      list.add(Item(z, lane, Kind.whirl));
      z += step + 4;
    } else if (roll < 88 && roomForRamp) {
      // Tanjakan pilihan di satu jalur, dengan hadiah di udara.
      list
        ..add(Item(z, lane, Kind.boost))
        ..add(Item(z + 16, lane, Kind.ramp));
      for (var i = 0; i < 4; i++) {
        list.add(Item(z + 24 + i * 7, lane, Kind.coin, air: true));
      }
      // Level tinggi: ada batu di dekat tempat mendarat.
      if (lv.hard > 0.55 && r.nextBool()) {
        list.add(Item(z + 84, lane, Kind.rock));
      }
      z += 108;
    } else {
      list.add(Item(z, lane, Kind.boost));
      z += step;
    }
  }
  list.sort((a, b) => a.z.compareTo(b.z));
  return list;
}
