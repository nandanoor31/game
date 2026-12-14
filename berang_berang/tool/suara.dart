// Membuat semua suara sendiri: dart run tool/suara.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const rate = 22050;
final r = Random(3);

void save(String name, List<double> s) {
  final b = ByteData(44 + s.length * 2);
  void txt(int at, String t) {
    for (var i = 0; i < t.length; i++) {
      b.setUint8(at + i, t.codeUnitAt(i));
    }
  }

  txt(0, 'RIFF');
  b.setUint32(4, 36 + s.length * 2, Endian.little);
  txt(8, 'WAVEfmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, rate, Endian.little);
  b.setUint32(28, rate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  txt(36, 'data');
  b.setUint32(40, s.length * 2, Endian.little);
  for (var i = 0; i < s.length; i++) {
    b.setInt16(44 + i * 2, (s[i].clamp(-1, 1) * 32000).round(), Endian.little);
  }
  File('assets/sfx/$name.wav').writeAsBytesSync(b.buffer.asUint8List());
}

/// Nada yang bergeser dari f0 ke f1, meredup.
List<double> tone(double sec, double f0, double f1, double vol,
    {double decay = 3}) {
  var ph = 0.0;
  final n = (sec * rate).round();
  return List.generate(n, (i) {
    final q = i / n;
    ph += 2 * pi * (f0 + (f1 - f0) * q) / rate;
    return sin(ph) * vol * exp(-decay * q) * min(1.0, i / 90) * (1 - q);
  });
}

/// Desisan air.
List<double> noise(double sec, double vol, double soft, {double decay = 3}) {
  var last = 0.0;
  final n = (sec * rate).round();
  return List.generate(n, (i) {
    last += (r.nextDouble() * 2 - 1 - last) * soft;
    final q = i / n;
    return last * vol * exp(-decay * q) * min(1.0, i / 200) * (1 - q);
  });
}

List<double> mix(List<double> a, List<double> b) => List.generate(
    max(a.length, b.length),
    (i) => (i < a.length ? a[i] : 0) + (i < b.length ? b[i] : 0));

void main() {
  Directory('assets/sfx').createSync(recursive: true);
  save('drop', tone(0.12, 500, 1100, 0.5));
  save('coin', [...tone(0.07, 988, 988, 0.4, decay: 1), ...tone(0.18, 1319, 1319, 0.4)]);
  save('pop', mix(tone(0.2, 900, 120, 0.7), noise(0.12, 0.6, 0.7)));
  save('hit', mix(tone(0.3, 160, 60, 0.9), noise(0.15, 0.8, 0.2)));
  save('smash', mix(noise(0.25, 0.9, 0.5), tone(0.15, 300, 100, 0.5)));
  save('boost', mix(tone(0.45, 250, 900, 0.45, decay: 1), noise(0.45, 0.4, 0.3, decay: 1)));
  save('jump', tone(0.3, 300, 750, 0.55, decay: 1.5));
  save('land', noise(0.3, 0.9, 0.25));
  save('splash', mix(noise(0.9, 1.0, 0.35), tone(0.3, 220, 70, 0.4)));
  save('fall', tone(0.7, 700, 90, 0.6, decay: 1));
  save('win', [
    for (final f in [523.0, 659.0, 784.0]) ...tone(0.14, f, f, 0.5, decay: 1),
    ...tone(0.6, 1047, 1047, 0.5),
  ]);

  // Musik latar ceria 8 ketukan per baris, diulang.
  const beat = 0.22;
  const melody = [
    523, 659, 784, 659, 880, 784, 659, 0, //
    587, 698, 880, 698, 784, 698, 587, 0,
    523, 659, 784, 1047, 988, 784, 659, 0,
    698, 659, 587, 659, 523, 0, 523, 0,
  ];
  const bass = [131, 147, 131, 98];
  final music = <double>[];
  for (var i = 0; i < melody.length; i++) {
    final f = melody[i].toDouble();
    final b = bass[i ~/ 8].toDouble();
    music.addAll(mix(
        f == 0
            ? List.filled((beat * rate).round(), 0.0)
            : tone(beat, f, f, 0.22, decay: 1.5),
        tone(beat, b, b, i.isEven ? 0.3 : 0.14, decay: 2)));
  }
  save('music', music);
}
