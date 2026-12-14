import 'package:audioplayers/audioplayers.dart';

import 'progress.dart';

/// Suara permainan. Bila HP menolak memutar, permainan tetap jalan.
class Sound {
  static final _players = <String, AudioPlayer>{};
  static AudioPlayer? _music;

  static Future<void> init() async {
    try {
      // Efek suara tidak boleh menghentikan musik.
      await AudioPlayer.global.setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
              .build());
    } catch (_) {}
  }

  static Future<void> play(String name) async {
    if (!Progress.sound) return;
    try {
      final p = _players[name] ??= AudioPlayer();
      await p.stop();
      await p.play(AssetSource('sfx/$name.wav'), volume: 0.8);
    } catch (_) {}
  }

  static Future<void> music() async {
    if (!Progress.sound) return;
    try {
      if (_music != null) {
        await _music!.resume();
        return;
      }
      final p = _music = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.loop);
      await p.play(AssetSource('sfx/music.wav'), volume: 0.45);
    } catch (_) {}
  }

  static Future<void> pauseMusic() async {
    try {
      await _music?.pause();
    } catch (_) {}
  }
}
