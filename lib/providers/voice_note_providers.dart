import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/config/env_config.dart';
import '../services/speech_to_text/fish_audio_speech_to_text_service.dart';
import '../services/speech_to_text/speech_to_text_service.dart';
import '../services/speech_to_text/unavailable_speech_to_text_service.dart';
import 'recording_providers.dart'
    show audioRecordingServiceProvider, fileStorageServiceProvider;

/// Selects the transcription backend. Only meaningful in cloud mode —
/// see [UnavailableSpeechToTextService].
final speechToTextServiceProvider = Provider<SpeechToTextService>((ref) {
  if (EnvConfig.useCloudTts) {
    return FishAudioSpeechToTextService();
  }
  return UnavailableSpeechToTextService();
});

enum VoiceNoteStatus {
  idle,
  permissionDenied,
  recording,
  recorded,
  transcribing,
  transcribed,
  error,
}

class VoiceNoteState {
  const VoiceNoteState({
    this.status = VoiceNoteStatus.idle,
    this.filePath,
    this.elapsed = Duration.zero,
    this.transcript,
    this.errorMessage,
  });

  final VoiceNoteStatus status;
  final String? filePath;
  final Duration elapsed;
  final String? transcript;
  final String? errorMessage;

  VoiceNoteState copyWith({
    VoiceNoteStatus? status,
    String? filePath,
    Duration? elapsed,
    String? transcript,
    String? errorMessage,
  }) {
    return VoiceNoteState(
      status: status ?? this.status,
      filePath: filePath ?? this.filePath,
      elapsed: elapsed ?? this.elapsed,
      transcript: transcript ?? this.transcript,
      errorMessage: errorMessage,
    );
  }
}

/// Drives "record a voice note → transcribe it" on the Generate screen.
/// Deliberately doesn't touch the samples/profiles tables — this audio is
/// scratch input for a transcript, not a voice profile reference sample,
/// so it lives (and dies) entirely in the OS temp directory.
class VoiceNoteController extends Notifier<VoiceNoteState> {
  Timer? _ticker;

  @override
  VoiceNoteState build() {
    ref.onDispose(() => _ticker?.cancel());
    return const VoiceNoteState();
  }

  Future<void> startRecording() async {
    final recorder = ref.read(audioRecordingServiceProvider);

    var granted = await recorder.hasPermission();
    if (!granted) {
      final permissionStatus = await Permission.microphone.request();
      granted = permissionStatus.isGranted;
    }
    if (!granted) {
      state = state.copyWith(status: VoiceNoteStatus.permissionDenied);
      return;
    }

    try {
      final storage = ref.read(fileStorageServiceProvider);
      final tempPath = await storage.temporaryRecordingPath();
      await recorder.start(tempPath);

      state = VoiceNoteState(
        status: VoiceNoteStatus.recording,
        filePath: tempPath,
      );

      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        state = state.copyWith(
          elapsed: state.elapsed + const Duration(seconds: 1),
        );
      });
    } catch (e) {
      state = VoiceNoteState(
        status: VoiceNoteStatus.error,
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
        state = const VoiceNoteState(
          status: VoiceNoteStatus.error,
          errorMessage: 'Recording stopped but produced no file.',
        );
        return;
      }
      state = state.copyWith(status: VoiceNoteStatus.recorded, filePath: path);
    } catch (e) {
      state = VoiceNoteState(
        status: VoiceNoteStatus.error,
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
    state = const VoiceNoteState();
  }

  /// Transcribes the recorded take. On success, the raw audio is deleted
  /// immediately afterwards — once we have the transcript, the recording
  /// itself has served its purpose, so there's no reason to leave a scratch
  /// copy of someone's voice note sitting in the temp directory.
  Future<void> transcribe() async {
    final path = state.filePath;
    if (path == null || state.status != VoiceNoteStatus.recorded) return;

    state = state.copyWith(status: VoiceNoteStatus.transcribing);
    try {
      final transcript =
          await ref.read(speechToTextServiceProvider).transcribe(
                audioFilePath: path,
              );
      await ref.read(fileStorageServiceProvider).deleteFile(path);
      state = VoiceNoteState(
        status: VoiceNoteStatus.transcribed,
        transcript: transcript,
      );
    } catch (e) {
      state = state.copyWith(
        status: VoiceNoteStatus.error,
        errorMessage: 'Could not transcribe: $e',
      );
    }
  }

  void reset() => state = const VoiceNoteState();
}

final voiceNoteControllerProvider =
    NotifierProvider<VoiceNoteController, VoiceNoteState>(
  VoiceNoteController.new,
);
