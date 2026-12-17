import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Soundtrack {
  final SharedPreferences prefs;
  final bool enabled;
  Soundtrack(this.prefs, this.enabled);
  AudioPlayer? background;
  final pool = <AudioPlayer>[];
  int index = 0;
  bool playing = false;
  bool get music => prefs.getBool('music') ?? true;
  bool get effects => prefs.getBool('effects') ?? true;

  Future<void> sync() async {
    if (!enabled || playing == music) return;
    playing = music;
    try {
      final player = background ??= AudioPlayer();
      if (!music) {
        await player.pause();
        return;
      }
      if (player.state == PlayerState.paused) {
        await player.resume();
        return;
      }
      await player.setReleaseMode(ReleaseMode.loop);
      if (music) await player.play(AssetSource('audio/orbit.mp3'), volume: .32);
    } catch (e) {
      playing = false;
      debugPrint('Música indisponível: $e');
    }
  }

  Future<void> cue(String clip) async {
    if (!enabled) return;
    sync();
    if (!effects) return;
    try {
      if (pool.length < 4) pool.add(AudioPlayer());
      final player = pool[index++ % pool.length];
      await player.play(AssetSource('audio/$clip.mp3'), volume: .62);
    } catch (e) {
      debugPrint('Efeito indisponível: $e');
    }
  }

  void dispose() {
    background?.dispose();
    for (final p in pool) {
      p.dispose();
    }
  }
}
