import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/config/env_config.dart';
import '../../../core/utils/date_format.dart';
import '../../../data/models/voice_profile_model.dart';
import '../../../providers/recording_providers.dart';
import '../../../providers/voice_profile_providers.dart';
import '../../../services/audio_playback_service.dart';
import '../../widgets/pulsing_mic_button.dart';
import '../../widgets/sound_wave_bars.dart';

/// Record or upload a voice sample. Recording flows: idle → recording →
/// recorded (preview) → saved. Saving a sample immediately prompts for a
/// name and creates a voice profile from it (Step 5).
class VoiceRecordingScreen extends ConsumerStatefulWidget {
  const VoiceRecordingScreen({required this.userId, super.key});

  final String userId;

  @override
  ConsumerState<VoiceRecordingScreen> createState() =>
      _VoiceRecordingScreenState();
}

class _VoiceRecordingScreenState extends ConsumerState<VoiceRecordingScreen> {
  final _playback = AudioPlaybackService();
  bool _isCreatingProfile = false;

  @override
  void dispose() {
    _playback.dispose();
    super.dispose();
  }

  /// Returns `(name, transcript)`, or null if cancelled. `transcript` is
  /// only collected (and only shown in the dialog) in cloud mode — Fish
  /// Audio uses an exact transcript of the sample to sharpen pronunciation
  /// in the resulting clone, but it's optional and safe to leave blank.
  Future<(String, String?)?> _promptForProfileName() async {
    final nameController = TextEditingController(text: 'My voice');
    final transcriptController = TextEditingController();
    final useCloud = EnvConfig.useCloudTts;
    return showDialog<(String, String?)>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.graphic_eq_rounded),
        title: const Text('Name this voice profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Profile name'),
            ),
            if (useCloud) ...[
              const SizedBox(height: 16),
              TextField(
                controller: transcriptController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'What did you say? (optional)',
                  helperText:
                      'Exact words from the recording — sharpens the '
                      'cloned voice\'s pronunciation. Safe to leave blank.',
                  helperMaxLines: 3,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop((
              nameController.text,
              transcriptController.text,
            )),
            child: const Text('Create profile'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSave() async {
    final recordingController = ref.read(recordingControllerProvider.notifier);
    final sample = await recordingController.saveSample(widget.userId);
    if (!mounted) return;

    if (sample == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the recording.')),
      );
      return;
    }

    final result = await _promptForProfileName();
    if (!mounted) return;
    final name = result?.$1;
    final transcript = result?.$2;
    if (name == null || name.trim().isEmpty) {
      // Sample is already saved even if the user backs out of naming a
      // profile — they can create one from it later (data layer already
      // supports multiple profiles per sample).
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Voice sample saved (no profile created).')),
      );
      return;
    }

    // Cloud cloning makes a network call here, so this can take a few
    // seconds — show that instead of leaving the screen looking frozen.
    setState(() => _isCreatingProfile = true);
    final profile = await ref.read(voiceProfileActionsProvider).createFromSample(
          userId: widget.userId,
          voiceSampleId: sample.id,
          sampleFilePath: sample.filePath,
          name: name.trim(),
          transcript: transcript,
        );
    if (!mounted) return;
    setState(() => _isCreatingProfile = false);

    if (profile.status == VoiceProfileStatus.failed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sample saved, but creating the cloud voice clone for '
            '"${name.trim()}" failed. Check your VOICE_CLONE_API_KEY and '
            'network, then try recording again.',
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Voice profile "${name.trim()}" created.')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final recordingState = ref.watch(recordingControllerProvider);
    final controller = ref.read(recordingControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Record voice')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _isCreatingProfile
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      EnvConfig.useCloudTts
                          ? 'Uploading and cloning your voice…'
                          : 'Creating voice profile…',
                      textAlign: TextAlign.center,
                    ),
                  ],
                )
              : switch (recordingState.phase) {
            RecordingPhase.permissionDenied => _PermissionDenied(
                onOpenSettings: openAppSettings,
              ),
            RecordingPhase.idle => _IdleView(
                onRecord: controller.startRecording,
              ),
            RecordingPhase.recording => _RecordingView(
                elapsed: friendlyDuration(recordingState.elapsed),
                onStop: controller.stopRecording,
              ),
            RecordingPhase.recorded => _RecordedView(
                elapsed: friendlyDuration(recordingState.elapsed),
                filePath: recordingState.filePath,
                playback: _playback,
                onDiscard: controller.discard,
                onSave: _handleSave,
              ),
            RecordingPhase.saving => const CircularProgressIndicator(),
            RecordingPhase.error => _ErrorView(
                message: recordingState.errorMessage ?? 'Something went wrong.',
                onRetry: controller.reset,
              ),
          },
        ),
      ),
    );
  }
}

class _PermissionDenied extends StatelessWidget {
  const _PermissionDenied({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.mic_off_rounded, size: 40, color: scheme.onErrorContainer),
        ),
        const SizedBox(height: 20),
        const Text(
          'Microphone access is needed to record a voice sample.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: onOpenSettings,
          child: const Text('Open settings'),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.error_outline_rounded,
          size: 48,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(height: 16),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        FilledButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    );
  }
}

class _IdleView extends StatelessWidget {
  const _IdleView({required this.onRecord});

  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hint = EnvConfig.useCloudTts
        ? 'For a better clone, aim for 30-60+ seconds of clear speech in a '
            'quiet room — avoid background noise and keep a steady volume.'
        : '10-30 seconds is plenty for the on-device demo voice.';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PulsingMicButton(isRecording: false, onTap: onRecord),
        const SizedBox(height: 28),
        Text(
          'Tap to record',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Container(
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            hint,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _RecordingView extends StatelessWidget {
  const _RecordingView({required this.elapsed, required this.onStop});

  final String elapsed;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PulsingMicButton(isRecording: true, onTap: onStop),
        const SizedBox(height: 28),
        Text(
          elapsed,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Recording… tap to stop',
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _RecordedView extends StatefulWidget {
  const _RecordedView({
    required this.elapsed,
    required this.filePath,
    required this.playback,
    required this.onDiscard,
    required this.onSave,
  });

  final String elapsed;
  final String? filePath;
  final AudioPlaybackService playback;
  final VoidCallback onDiscard;
  final VoidCallback onSave;

  @override
  State<_RecordedView> createState() => _RecordedViewState();
}

class _RecordedViewState extends State<_RecordedView> {
  bool _isPlaying = false;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  @override
  void initState() {
    super.initState();
    _playerStateSubscription = widget.playback.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed && mounted) {
        setState(() => _isPlaying = false);
      }
    });
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    final path = widget.filePath;
    if (path == null) return;
    if (_isPlaying) {
      await widget.playback.pause();
      setState(() => _isPlaying = false);
      return;
    }
    setState(() => _isPlaying = true);
    try {
      await widget.playback.playFile(path);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPlaying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not play preview: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, color: scheme.primary, size: 40),
            const SizedBox(height: 12),
            Text('Recorded ${widget.elapsed}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 20),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.filledTonal(
                  iconSize: 32,
                  onPressed: _togglePlay,
                  icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                ),
                const SizedBox(width: 12),
                SoundWaveBars(isActive: _isPlaying, color: scheme.primary),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton(
                  onPressed: widget.onDiscard,
                  child: const Text('Discard'),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: widget.onSave,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Save sample'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
