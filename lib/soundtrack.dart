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
  static const tracks = ['Orbit', 'Pulse', 'Nebula'];
  int get track => prefs.getInt('track') ?? 0;
  bool get music => prefs.getBool('music') ?? true;
  bool get effects => prefs.getBool('effects') ?? true;
  int? champion;
  String? current;
  Future<void> pending = Future.value();
  bool disposed = false;

  void sync() {
    if (!enabled) return;
    pending = pending.then((_) async {
      if (disposed) return;
      final clip = !music
          ? null
          : champion == null
              ? tracks[track].toLowerCase()
              : 'victory$champion';
      if (clip == current) return;
      final player = background ??= AudioPlayer();
      await player.stop();
      current = null;
      if (clip == null || disposed) return;
      final loop = champion == null;
      await player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      if (disposed) return;
      await player.play(AssetSource('audio/$clip.mp3'),
          volume: loop ? 0.32 : 0.56);
      current = clip;
    }).catchError((Object e) {
      debugPrint('Música indisponível: $e');
    });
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
    disposed = true;
    pending.whenComplete(() => background?.dispose());
    for (final p in pool) {
      p.dispose();
    }
  }
}
