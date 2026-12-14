import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/progress.dart';
import 'game/sound.dart';
import 'ui/menu_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Progress.init();
  await Sound.init();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const BerangApp());
}

class BerangApp extends StatelessWidget {
  const BerangApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Berang Meluncur',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          useMaterial3: true,
          colorScheme:
              ColorScheme.fromSeed(seedColor: const Color(0xFF1FA8E0))),
      home: const MenuScreen(),
    );
  }
}
