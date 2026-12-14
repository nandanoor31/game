import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../game/progress.dart';
import '../game/sound.dart';
import '../game/world.dart';
import 'painter.dart';

const kInkDark = Color(0xFF0B3552);
const kBigText = TextStyle(
    color: Colors.white,
    fontSize: 26,
    fontWeight: FontWeight.w900,
    shadows: [Shadow(color: kInkDark, blurRadius: 8, offset: Offset(0, 2))]);

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.level});
  final int level;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late int level = widget.level;
  late World world = _newWorld();
  late final Ticker _ticker;
  final _frame = ValueNotifier(0);
  Duration _last = Duration.zero;
  double _time = 0, _drag = 0, _moved = 0, _popupAge = 9;
  String _popup = '';
  bool _record = false, _paused = false;

  World _newWorld() => World(Level(level),
      magnet: Progress.owns('magnet'),
      maxLives: Progress.owns('nyawa') ? 4 : 3);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick)..start();
    Sound.music();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    _paused = s != AppLifecycleState.resumed;
    _paused ? Sound.pauseMusic() : Sound.music();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Sound.pauseMusic();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _say(String text) {
    _popup = text;
    _popupAge = 0;
  }

  void _tick(Duration now) {
    final dt = min((now - _last).inMicroseconds / 1e6, 0.05);
    _last = now;
    if (_paused) return;
    _time += dt;
    _popupAge += dt;
    final phase = world.phase;
    final events = world.step(dt);
    for (final e in events) {
      _react(e);
    }
    _frame.value++;
    // Angka di layar cukup digambar ulang sesekali.
    if (world.phase != phase || events.isNotEmpty || _frame.value % 6 == 0) {
      setState(() {});
    }
  }

  void _react(Ev e) {
    switch (e) {
      case Ev.drop:
        Sound.play('drop');
        HapticFeedback.selectionClick();
        if (world.canBreak && world.bubble < kBreak + 0.1) {
          _say('Siap menerobos!');
        }
      case Ev.coin:
        Sound.play('coin');
      case Ev.pop:
        Sound.play('pop');
        HapticFeedback.heavyImpact();
        _say('Gelembung pecah!');
      case Ev.hit:
        Sound.play('hit');
        HapticFeedback.heavyImpact();
        _say('Aduh!');
      case Ev.smash:
        Sound.play('smash');
        HapticFeedback.mediumImpact();
        _say('Terobos! +25');
      case Ev.boost:
        Sound.play('boost');
        HapticFeedback.mediumImpact();
        _say('Ngebut!');
      case Ev.jump:
        Sound.play('jump');
        HapticFeedback.lightImpact();
      case Ev.land:
        Sound.play('land');
      case Ev.tumble:
        Sound.play('hit');
        _say('Terguling!');
      case Ev.fall:
        Sound.play('fall');
        HapticFeedback.vibrate();
        _say('Jatuh ke jurang!');
      case Ev.flip:
        HapticFeedback.mediumImpact();
        _say('Salto! +100');
      case Ev.splash:
        Sound.play('splash');
        Sound.play('win');
        HapticFeedback.heavyImpact();
        _record = Progress.finish(
            level, world.stars, world.score, world.reward);
      case Ev.over:
        HapticFeedback.vibrate();
    }
  }

  void _load(int next) {
    setState(() {
      level = next;
      world = _newWorld();
      _record = false;
      _drag = 0;
      _popupAge = 9;
    });
  }

  void _update(DragUpdateDetails d, Size s) {
    _moved += d.delta.distance;
    if (world.phase == Phase.aim) {
      _drag += d.delta.dy;
      world.pull = (_drag / (s.height * 0.18)).clamp(0.0, 1.0);
    } else if (world.phase == Phase.ride) {
      world.steer(d.delta.dx / (s.width * 0.30));
      // Usap ke atas saat melayang juga bisa salto.
      if (world.airborne && d.delta.dy < -8) world.flip();
    } else if (world.phase == Phase.finish && _moved > 24) {
      world.flip();
    }
  }

  void _end(DragEndDetails d) {
    if (world.phase == Phase.aim && world.launch()) {
      Sound.play('boost');
      HapticFeedback.mediumImpact();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Painter dibuat ulang saat level diganti supaya memakai dunia baru.
    final current = world;
    final look =
        Look(ring: Progress.owns('ban'), hat: Progress.owns('topi'));
    return Scaffold(
      body: LayoutBuilder(builder: (context, box) {
        final size = box.biggest;
        return Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => world.flip(),
              onPanStart: (_) {
                _drag = 0;
                _moved = 0;
              },
              onPanUpdate: (d) => _update(d, size),
              onPanEnd: _end,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: size,
                  painter: GamePainter(current, () => _time,
                      repaint: _frame, look: look),
                ),
              ),
            ),
          ),
          Positioned.fill(child: SafeArea(child: _hud())),
          if (world.phase == Phase.done || world.phase == Phase.over)
            _result(),
        ]);
      }),
    );
  }

  Widget _pill(List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: const Color(0xDDFFFFFF),
            borderRadius: BorderRadius.circular(30)),
        child: Row(mainAxisSize: MainAxisSize.min, children: children),
      );

  Widget _round(IconData icon, String label, VoidCallback onTap) =>
      IconButton.filled(
        tooltip: label,
        style: IconButton.styleFrom(
            backgroundColor: const Color(0xCC0B3552),
            foregroundColor: Colors.white),
        onPressed: onTap,
        icon: Icon(icon),
      );

  /// Tulisan tidak boleh menghalangi sentuhan.
  Widget _text(Alignment at, Widget child) =>
      IgnorePointer(child: Align(alignment: at, child: child));

  Widget _hud() {
    const num = TextStyle(
        color: kInkDark, fontSize: 16, fontWeight: FontWeight.w800);
    final aim = world.phase == Phase.aim;
    final riding = world.phase == Phase.ride;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Stack(children: [
        _text(
          Alignment.topLeft,
          Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _pill([
                  for (var i = 0; i < world.maxLives; i++)
                    Icon(
                        i < world.lives
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: const Color(0xFFE5484D),
                        size: 20),
                ]),
                _pill([
                  const Icon(Icons.water_drop,
                      color: Color(0xFF1FA8E0), size: 18),
                  Text(' ${world.drops}   ', style: num),
                  const Icon(Icons.monetization_on,
                      color: Color(0xFFE0A800), size: 18),
                  Text(' ${world.coins}', style: num),
                ]),
                if (riding)
                  _pill([
                    Text(
                        'Posisi ${world.position}/${world.rivals.length + 1}',
                        style: num),
                  ]),
              ]),
        ),
        Align(
          alignment: Alignment.topRight,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _round(Icons.map, 'Peta', () => Navigator.of(context).pop()),
            _round(Icons.refresh, 'Ulangi', () => _load(level)),
          ]),
        ),
        if (riding) _text(const Alignment(1, -0.1), _bar()),
        if (aim) ...[
          _text(
            const Alignment(0, -0.45),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(Level(level).name, style: kBigText),
              Text(
                  'Bintang: finis, ${(world.totalDrops / 2).ceil()} tetesan, '
                  'juara 1',
                  style: kBigText.copyWith(fontSize: 15)),
            ]),
          ),
          _text(const Alignment(0, 0.96),
              Text('Tarik ke bawah, lalu lepas',
                  style: kBigText.copyWith(fontSize: 20))),
        ],
        if (riding && level == 0 && world.z < 140)
          _text(
              const Alignment(0, 0.96),
              Text('Geser kiri-kanan. Kejar panah kuning!',
                  style: kBigText.copyWith(fontSize: 18))),
        if ((riding && world.airborne) || world.phase == Phase.finish)
          _text(const Alignment(0, -0.62),
              const Text('Ketuk untuk salto!', style: kBigText)),
        if (_popupAge < 1.1)
          _text(
              Alignment(0, -0.3 - _popupAge * 0.12),
              Text(_popup,
                  style: kBigText.copyWith(
                      fontSize: 30, color: const Color(0xFFFFE23D)))),
      ]),
    );
  }

  Widget _bar() {
    const h = 240.0;
    Widget mark(double q, Color c) => Positioned(
        bottom: q.clamp(0.0, 1.0) * (h - 12),
        left: 3,
        child: CircleAvatar(radius: 6, backgroundColor: c));
    return Container(
      width: 22,
      height: h,
      decoration: BoxDecoration(
          color: const Color(0xCCFFFFFF),
          border: Border.all(color: kInkDark, width: 2),
          borderRadius: BorderRadius.circular(12)),
      child: Stack(clipBehavior: Clip.none, children: [
        for (final r in world.rivals)
          mark(r.z / world.length, const Color(0xFF7C8798)),
        mark(world.progress, const Color(0xFF1FA8E0)),
      ]),
    );
  }

  Widget _result() {
    final won = world.phase == Phase.done;
    Widget goal(bool ok, String label) => Row(children: [
          Icon(ok ? Icons.check_circle : Icons.cancel,
              color: ok ? const Color(0xFF2E9E5B) : const Color(0xFFB7C2CC),
              size: 20),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(color: kInkDark, fontSize: 15)),
        ]);
    return Center(
      child: Container(
        width: 300,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: const Color(0xF2FFFFFF),
            borderRadius: BorderRadius.circular(26)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (won) ...[
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 3; i++)
                Icon(Icons.star_rounded,
                    size: 52,
                    color: i < world.stars
                        ? const Color(0xFFFFB300)
                        : const Color(0xFFD5DEE5)),
            ]),
            Text('${world.score}',
                style: const TextStyle(
                    color: kInkDark,
                    fontSize: 40,
                    fontWeight: FontWeight.w900)),
            if (_record)
              const Text('Rekor baru!',
                  style: TextStyle(
                      color: Color(0xFFE5484D), fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            goal(true, 'Sampai garis akhir'),
            goal(world.enoughDrops,
                'Tetesan ${world.drops}/${(world.totalDrops / 2).ceil()}'),
            goal(world.rank == 1, 'Juara 1 (posisi ${world.rank})'),
            Text('+${world.reward} koin',
                style: const TextStyle(
                    color: kInkDark, fontWeight: FontWeight.w800)),
          ] else ...[
            const Text('Nyawa habis',
                style: TextStyle(
                    color: kInkDark,
                    fontSize: 28,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text(
                'Kumpulkan tetesan supaya gelembung melindungi, dan ambil '
                'panah kuning sebelum jurang.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kInkDark)),
          ],
          const SizedBox(height: 12),
          if (won && level < kLevels - 1)
            FilledButton(
                onPressed: () => _load(level + 1),
                child: const Text('Level berikutnya')),
          FilledButton.tonal(
              onPressed: () => _load(level), child: const Text('Ulangi')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Kembali ke peta')),
        ]),
      ),
    );
  }
}
