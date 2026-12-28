import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Low-latency sound-effects helper backed by preloaded [AudioPlayer]s.
///
/// Uses [PlayerMode.lowLatency] (SoundPool on Android) with [ReleaseMode.stop]
/// and stops any currently playing effect before starting the next one so rapid
/// taps produce crisp, immediate feedback without dropping intermediate clicks.
class AudioHelper {
  final ap = AudioPlayer();

  static final AudioContext _audioContext = AudioContext(
    android: const AudioContextAndroid(
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  final Map<String, AudioPlayer> _players = <String, AudioPlayer>{};
  final Map<String, Future<AudioPlayer>> _preparing =
      <String, Future<AudioPlayer>>{};
  AudioPlayer? _activePlayer;
  int _playGeneration = 0;
  bool _disposed = false;

  Future<Uint8List> getBytes(String filePath) async {
    ByteData bytes = await rootBundle.load(filePath); // load sound from assets
    return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
  }

  /// Preloads short sound effects so the first tap plays with minimal latency.
  Future<void> preload(Iterable<String> assetNames) async {
    if (_disposed) return;
    await Future.wait(
      assetNames.map((name) async {
        try {
          await _getOrCreatePlayer(name);
        } catch (_) {
          // Ignore preload failures on headless or muted devices.
        }
      }),
    );
  }

  Future<AudioPlayer> _getOrCreatePlayer(String name) {
    final existing = _players[name];
    if (existing != null) {
      return Future<AudioPlayer>.value(existing);
    }
    final pending = _preparing[name];
    if (pending != null) {
      return pending;
    }

    final future = () async {
      final player = AudioPlayer();
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setAudioContext(_audioContext);
      await player.setSource(AssetSource(name));
      if (_disposed) {
        await player.dispose();
        throw StateError('AudioHelper disposed while loading $name');
      }
      _players[name] = player;
      _preparing.remove(name);
      return player;
    }();

    _preparing[name] = future;
    future.catchError((Object _) {
      _preparing.remove(name);
      return ap;
    });
    return future;
  }

  Future<void> playLocal(String name) async {
    if (_disposed) return;
    final myGen = ++_playGeneration;

    final player = await _getOrCreatePlayer(name);
    if (_disposed || myGen != _playGeneration) return;

    final previous = _activePlayer;
    if (previous != null && !identical(previous, player)) {
      await previous.stop();
      if (_disposed || myGen != _playGeneration) return;
    }

    _activePlayer = player;
    await player.stop();
    if (_disposed || myGen != _playGeneration) return;
    await player.resume();
  }

  Future<void> dispose() async {
    _disposed = true;
    final playersToDispose = <AudioPlayer>{ap, ..._players.values};
    _players.clear();
    _preparing.clear();
    _activePlayer = null;
    await Future.wait(playersToDispose.map((p) => p.dispose()));
  }
}
