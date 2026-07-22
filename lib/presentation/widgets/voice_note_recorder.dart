import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/utils/date_format.dart';
import '../../providers/voice_note_providers.dart';
import 'pulsing_mic_button.dart';

/// Record → transcribe UI for the Generate screen's "Voice note" mode.
/// Calls [onTranscribed] once a transcript comes back, then resets itself
/// so it's ready to record another note next time it's shown.
class VoiceNoteRecorder extends ConsumerWidget {
  const VoiceNoteRecorder({required this.onTranscribed, super.key});

  final ValueChanged<String> onTranscribed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(voiceNoteControllerProvider);
    final controller = ref.read(voiceNoteControllerProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    ref.listen<VoiceNoteState>(voiceNoteControllerProvider, (previous, next) {
      if (next.status == VoiceNoteStatus.transcribed && next.transcript != null) {
        onTranscribed(next.transcript!);
        controller.reset();
      }
    });

    return Card(
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(child: _content(context, state, controller)),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    VoiceNoteState state,
    VoiceNoteController controller,
  ) {
    final scheme = Theme.of(context).colorScheme;

    switch (state.status) {
      case VoiceNoteStatus.permissionDenied:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mic_off_rounded, color: scheme.error, size: 32),
            const SizedBox(height: 12),
            const Text(
              'Microphone access is needed to record a voice note.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: openAppSettings,
              child: const Text('Open settings'),
            ),
          ],
        );

      case VoiceNoteStatus.idle:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PulsingMicButton(
              isRecording: false,
              onTap: controller.startRecording,
            ),
            const SizedBox(height: 16),
            Text(
              'Record a voice note — it\'ll be transcribed, then spoken '
              'in the selected voice.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        );

      case VoiceNoteStatus.recording:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PulsingMicButton(
              isRecording: true,
              onTap: controller.stopRecording,
            ),
            const SizedBox(height: 12),
            Text(
              friendlyDuration(state.elapsed),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        );

      case VoiceNoteStatus.recorded:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.graphic_eq_rounded, color: scheme.primary, size: 32),
            const SizedBox(height: 8),
            Text('Recorded ${friendlyDuration(state.elapsed)}'),
            const SizedBox(height: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton(
                  onPressed: controller.discard,
                  child: const Text('Discard'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: controller.transcribe,
                  icon: const Icon(Icons.text_snippet_rounded),
                  label: const Text('Transcribe'),
                ),
              ],
            ),
          ],
        );

      case VoiceNoteStatus.transcribing:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Transcribing…'),
          ],
        );

      case VoiceNoteStatus.transcribed:
        // Transient — the ref.listen above hands this off to the parent
        // and resets state in the same frame, so nothing renders here.
        return const SizedBox.shrink();

      case VoiceNoteStatus.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, color: scheme.error, size: 32),
            const SizedBox(height: 8),
            Text(
              state.errorMessage ?? 'Something went wrong.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: controller.reset,
              child: const Text('Try again'),
            ),
          ],
        );
    }
  }
}
