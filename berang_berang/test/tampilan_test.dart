// Alat bantu: menggambar layar contoh ke folder build/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:berang_meluncur/game/world.dart';
import 'package:berang_meluncur/ui/painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('gambar layar', (tester) async {
    await tester.runAsync(() async {
      World at(int level, Kind kind, double before,
          {bool jump = false, double bubble = 0.6}) {
        while (!World(Level(level)).items.any((i) => i.kind == kind)) {
          // ignore: avoid_print
          print("level $level tidak punya $kind");
          level = (level + 1) % kLevels;
        }
        final w = World(Level(level))
          ..phase = Phase.ride
          ..speed = 48
          ..bubble = bubble;
        final it = w.items.firstWhere((i) => i.kind == kind);
        w.z = it.z - before;
        for (final r in w.rivals) {
          r.z = w.z + 14 + r.x * 6;
        }
        if (jump) {
          w
            ..airDur = 1.4
            ..air = 0.6
            ..airPeak = 2.4;
        }
        return w;
      }

      final shots = <World>[
        at(2, Kind.boost, 16),
        at(2, Kind.gap, 24),
        at(4, Kind.gap, -6, jump: true),
        at(9, Kind.log, 14),
        at(14, Kind.whirl, 14),
        at(18, Kind.rock, 14, bubble: 0.2),
      ];
      const size = Size(360, 780);
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      for (var i = 0; i < shots.length; i++) {
        c.save();
        c.translate(i * (size.width + 8), 0);
        GamePainter(shots[i], () => 1.3,
                repaint: ValueNotifier(0),
                look: Look(ring: i == 3, hat: i == 4))
            .paint(c, size);
        c.restore();
      }
      final img = await rec.endRecording().toImage(2200, 780);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File('build/layar.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}
