import 'package:record/record.dart';

/// Thin wrapper around the `record` package. Nothing above this layer
/// touches `AudioRecorder` directly, so recording could be swapped for a
/// different package without changing the controller/UI.
class AudioRecordingService {
  final AudioRecorder _recorder = AudioRecorder();

  Future<bool> hasPermission() => _recorder.hasPermission();

  Future<void> start(String filePath) {
    // WAV, not AAC — voice-clone reference-audio uploads (e.g. Fish Audio)
    // only accept WAV/MP3/FLAC, so recording straight to WAV avoids ever
    // needing a transcoding step.
    return _recorder.start(
      const RecordConfig(encoder: AudioEncoder.wav),
      path: filePath,
    );
  }

  /// Returns the path the recording was written to (should match the path
  /// passed to [start]), or null if nothing was recording.
  Future<String?> stop() => _recorder.stop();

  Future<void> cancel() => _recorder.cancel();

  Future<bool> isRecording() => _recorder.isRecording();

  Future<void> dispose() => _recorder.dispose();
}
