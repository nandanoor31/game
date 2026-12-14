import 'package:flutter/material.dart';

import '../game/progress.dart';
import '../game/sound.dart';
import '../game/world.dart';
import 'game_screen.dart';
import 'painter.dart';
import 'update_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
  }

  void _shop() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, redraw) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text('Toko  •  ${Progress.coins} koin',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            for (final it in shopItems)
              ListTile(
                title: Text(it.name),
                subtitle: Text(it.info),
                trailing: Progress.owns(it.id)
                    ? const Text('Sudah dipakai')
                    : FilledButton(
                        onPressed: Progress.coins < it.price
                            ? null
                            : () {
                                Progress.buy(it);
                                Sound.play('coin');
                                redraw(() {});
                                setState(() {});
                              },
                        child: Text('${it.price}'),
                      ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _level(int i) {
    final open = Progress.unlocked(i);
    final stars = Progress.stars(i);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Material(
          color: open ? Colors.white : const Color(0x55FFFFFF),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: open ? () => _open(GameScreen(level: i)) : null,
            child: SizedBox(
              height: 66,
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    open
                        ? Text('${i + 1}',
                            style: const TextStyle(
                                color: kInkDark,
                                fontSize: 22,
                                fontWeight: FontWeight.w900))
                        : const Icon(Icons.lock, color: kInkDark),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var s = 0; s < 3; s++)
                            Icon(Icons.star_rounded,
                                size: 16,
                                color: s < stars
                                    ? const Color(0xFFFFB300)
                                    : const Color(0x44607080)),
                        ]),
                  ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tool(IconData icon, String label, VoidCallback onTap) =>
      TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(foregroundColor: Colors.white),
        icon: Icon(icon),
        label: Text(label),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1597CC),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('BERANG MELUNCUR',
              textAlign: TextAlign.center, style: kBigText),
          const SizedBox(height: 6),
          Wrap(alignment: WrapAlignment.center, children: [
            _tool(Icons.store, 'Toko (${Progress.coins})', _shop),
            _tool(
                Progress.sound ? Icons.volume_up : Icons.volume_off,
                Progress.sound ? 'Suara' : 'Senyap', () async {
              await Progress.setSound(!Progress.sound);
              if (mounted) setState(() {});
            }),
            _tool(Icons.system_update, 'Pembaruan',
                () => _open(const UpdateScreen())),
          ]),
          for (var m = 0; m < mapNames.length; m++)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [zones[m].sky1, zones[m].wall]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 6, bottom: 4),
                      child: Text(mapNames[m],
                          style: kBigText.copyWith(fontSize: 18)),
                    ),
                    Row(children: [
                      for (var s = 0; s < 4; s++) _level(m * 4 + s),
                    ]),
                  ]),
            ),
        ]),
      ),
    );
  }
}
