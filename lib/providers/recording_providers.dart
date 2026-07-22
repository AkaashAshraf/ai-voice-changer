import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/models/voice_sample_model.dart';
import '../data/repositories/voice_sample_repository.dart';
import '../services/audio_recording_service.dart';
import '../services/file_storage_service.dart';

final fileStorageServiceProvider = Provider<FileStorageService>((ref) {
  return FileStorageService();
});

/// Plain (non-autoDispose) singleton, matching the other services here.
///
/// This was originally `Provider.autoDispose`, but [RecordingController]
/// only ever reaches it via `ref.read(...)` inside async methods, never
/// `ref.watch(...)` — with no active listener, Riverpod tears the
/// provider (and the underlying platform recorder) down again almost
/// immediately after creating it, so the very next call into the
/// recorder throws "recorder has not yet been created or has already
/// been disposed". A single `AudioRecorder` living for the app's
/// lifetime and reused across recordings is the correct model here.
final audioRecordingServiceProvider = Provider<AudioRecordingService>((ref) {
  final service = AudioRecordingService();
  ref.onDispose(service.dispose);
  return service;
});

final voiceSampleRepositoryProvider = Provider<VoiceSampleRepository>((ref) {
  return VoiceSampleRepository();
});

final voiceSamplesForUserProvider =
    FutureProvider.family<List<VoiceSampleModel>, String>((ref, userId) {
  return ref.read(voiceSampleRepositoryProvider).getSamplesForUser(userId);
});

enum RecordingPhase {
  idle,
  permissionDenied,
  recording,
  recorded,
  saving,
  error,
}

class RecordingState {
  const RecordingState({
    this.phase = RecordingPhase.idle,
    this.filePath,
    this.elapsed = Duration.zero,
    this.errorMessage,
  });

  final RecordingPhase phase;
  final String? filePath;
  final Duration elapsed;
  final String? errorMessage;

  RecordingState copyWith({
    RecordingPhase? phase,
    String? filePath,
    Duration? elapsed,
    String? errorMessage,
  }) {
    return RecordingState(
      phase: phase ?? this.phase,
      filePath: filePath ?? this.filePath,
      elapsed: elapsed ?? this.elapsed,
      errorMessage: errorMessage,
    );
  }
}

/// Drives the record → preview → save flow on [VoiceRecordingScreen].
///
/// The recorded file lives in a temp path until [saveSample] is called —
/// discarding a take never touches the permanent samples directory or the
/// database.
class RecordingController extends Notifier<RecordingState> {
  Timer? _ticker;

  @override
  RecordingState build() {
    ref.onDispose(() => _ticker?.cancel());
    return const RecordingState();
  }

  Future<void> startRecording() async {
    final recorder = ref.read(audioRecordingServiceProvider);

    // `record`'s own check first; if that's not enough to get a system
    // prompt on this platform, fall back to an explicit permission_handler
    // request before giving up and pointing the user at Settings.
    var granted = await recorder.hasPermission();
    if (!granted) {
      final status = await Permission.microphone.request();
      granted = status.isGranted;
    }
    if (!granted) {
      state = state.copyWith(phase: RecordingPhase.permissionDenied);
      return;
    }

    try {
      final storage = ref.read(fileStorageServiceProvider);
      final tempPath = await storage.temporaryRecordingPath();
      await recorder.start(tempPath);

      state = RecordingState(
        phase: RecordingPhase.recording,
        filePath: tempPath,
      );

      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        state = state.copyWith(
          elapsed: state.elapsed + const Duration(seconds: 1),
        );
      });
    } catch (e) {
      state = RecordingState(
        phase: RecordingPhase.error,
        errorMessage: 'Could not start recording: $e',
      );
    }
  }

  Future<void> stopRecording() async {
    _ticker?.cancel();
    try {
      final recorder = ref.read(audioRecordingServiceProvider);
      final path = await recorder.stop();
      if (path == null) {
        state = const RecordingState(
          phase: RecordingPhase.error,
          errorMessage: 'Recording stopped but produced no file.',
        );
        return;
      }
      state = state.copyWith(phase: RecordingPhase.recorded, filePath: path);
    } catch (e) {
      state = RecordingState(
        phase: RecordingPhase.error,
        errorMessage: 'Could not stop recording: $e',
      );
    }
  }

  Future<void> discard() async {
    _ticker?.cancel();
    final path = state.filePath;
    if (path != null) {
      await ref.read(fileStorageServiceProvider).deleteFile(path);
    }
    state = const RecordingState();
  }

  /// Moves the temp recording into permanent storage and writes the
  /// `voice_samples` row. Resets to idle on success so the screen is
  /// ready to record another take.
  Future<VoiceSampleModel?> saveSample(String userId) async {
    final tempPath = state.filePath;
    if (tempPath == null || state.phase != RecordingPhase.recorded) {
      return null;
    }

    state = state.copyWith(phase: RecordingPhase.saving);

    try {
      final storage = ref.read(fileStorageServiceProvider);
      final permanentPath = await storage.newSamplePath(userId: userId);
      await storage.moveFile(tempPath, permanentPath);

      final sample =
          await ref.read(voiceSampleRepositoryProvider).createSample(
                userId: userId,
                filePath: permanentPath,
                durationMs: state.elapsed.inMilliseconds,
              );

      ref.invalidate(voiceSamplesForUserProvider(userId));
      state = const RecordingState();
      return sample;
    } catch (e) {
      state = RecordingState(
        phase: RecordingPhase.error,
        errorMessage: 'Could not save the recording: $e',
      );
      return null;
    }
  }

  /// Returns from the error phase back to idle so the user can try again.
  void reset() => state = const RecordingState();
}

final recordingControllerProvider =
    NotifierProvider<RecordingController, RecordingState>(
  RecordingController.new,
);
