import 'package:just_audio/just_audio.dart';

/// Thin wrapper around `just_audio`, shared by the recording preview
/// (Step 4) and the generated-audio history list (Step 7).
class AudioPlaybackService {
  final AudioPlayer _player = AudioPlayer();

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  Future<void> playFile(String path) async {
    await _player.setFilePath(path);
    await _player.play();
  }

  Future<void> pause() => _player.pause();

  Future<void> stop() => _player.stop();

  Future<void> dispose() => _player.dispose();
}
