import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/env_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/voice_profile_model.dart';
import '../../../providers/tts_providers.dart';
import '../../../providers/voice_profile_providers.dart';
import '../../../services/audio_playback_service.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/gradient_avatar.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/voice_note_recorder.dart';

enum _InputMode { type, voiceNote }

/// Enter text and generate speech using a selected voice profile.
class TextInputScreen extends ConsumerStatefulWidget {
  const TextInputScreen({required this.userId, super.key});

  final String userId;

  @override
  ConsumerState<TextInputScreen> createState() => _TextInputScreenState();
}

class _TextInputScreenState extends ConsumerState<TextInputScreen> {
  final _textController = TextEditingController();
  final _playback = AudioPlaybackService();
  String? _selectedProfileId;
  _InputMode _inputMode = _InputMode.type;

  @override
  void initState() {
    super.initState();
    _textController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _textController.dispose();
    _playback.dispose();
    super.dispose();
  }

  Future<void> _handleGenerate(VoiceProfileModel profile) async {
    if (_textController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter some text first.')),
      );
      return;
    }

    final controller = ref.read(textToSpeechControllerProvider.notifier);
    final audio = await controller.generate(
      userId: widget.userId,
      voiceProfile: profile,
      text: _textController.text,
    );
    if (!mounted) return;

    if (audio == null) {
      final error = ref.read(textToSpeechControllerProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Could not generate speech.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Generated! Playing it back now.'),
        action: SnackBarAction(
          label: 'View history',
          onPressed: () => context.push(RoutePaths.historyPath(widget.userId)),
        ),
      ),
    );
    _textController.clear();
    await _playback.playFile(audio.filePath);
  }

  @override
  Widget build(BuildContext context) {
    final profilesAsync = ref.watch(voiceProfilesForUserProvider(widget.userId));
    final generationState = ref.watch(textToSpeechControllerProvider);
    final isGenerating = generationState.phase == GenerationPhase.generating;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Generate speech')),
      body: profilesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('Error: $error')),
        data: (profiles) {
          final readyProfiles =
              profiles.where((p) => p.status != VoiceProfileStatus.failed).toList();

          if (readyProfiles.isEmpty) {
            return AppEmptyState(
              icon: Icons.graphic_eq_rounded,
              title: 'No voice profile yet',
              subtitle:
                  'You need a voice profile before you can generate speech.',
              actionLabel: 'Record a voice sample',
              onAction: () =>
                  context.push(RoutePaths.recordPath(widget.userId)),
            );
          }

          _selectedProfileId ??= readyProfiles.first.id;
          final selectedProfile = readyProfiles.firstWhere(
            (p) => p.id == _selectedProfileId,
            orElse: () => readyProfiles.first,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Voice', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: readyProfiles.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final p = readyProfiles[index];
                      final selected = p.id == selectedProfile.id;
                      return ChoiceChip(
                        selected: selected,
                        avatar: GradientAvatar(
                          name: '',
                          radius: 10,
                          icon: Icons.graphic_eq_rounded,
                        ),
                        label: Text(p.name),
                        onSelected: (_) =>
                            setState(() => _selectedProfileId = p.id),
                        selectedColor: scheme.primaryContainer,
                        showCheckmark: false,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: VoiceProfileStatusChip(status: selectedProfile.status),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Text to speak',
                        style: Theme.of(context).textTheme.titleMedium),
                    if (EnvConfig.useCloudTts)
                      SegmentedButton<_InputMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: _InputMode.type,
                            icon: Icon(Icons.keyboard_rounded, size: 18),
                            label: Text('Type'),
                          ),
                          ButtonSegment(
                            value: _InputMode.voiceNote,
                            icon: Icon(Icons.mic_rounded, size: 18),
                            label: Text('Voice note'),
                          ),
                        ],
                        selected: {_inputMode},
                        onSelectionChanged: (selection) =>
                            setState(() => _inputMode = selection.first),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_inputMode == _InputMode.voiceNote)
                  VoiceNoteRecorder(
                    onTranscribed: (transcript) {
                      setState(() {
                        _textController.text = transcript;
                        _inputMode = _InputMode.type;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Transcribed — review it below, then generate.',
                          ),
                        ),
                      );
                    },
                  )
                else
                  TextField(
                    controller: _textController,
                    maxLines: 8,
                    minLines: 5,
                    decoration: InputDecoration(
                      hintText: 'Type something for your voice to say…',
                      alignLabelWithHint: true,
                      suffixText: '${_textController.text.length}',
                      suffixStyle: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                if (_inputMode == _InputMode.type) ...[
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: isGenerating
                        ? null
                        : () => _handleGenerate(selectedProfile),
                    icon: isGenerating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.record_voice_over_rounded),
                    label: Text(isGenerating ? 'Generating…' : 'Generate speech'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
