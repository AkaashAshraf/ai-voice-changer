import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/utils/date_format.dart';
import '../../../data/models/generated_audio_model.dart';
import '../../../providers/tts_providers.dart';
import '../../../services/audio_playback_service.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/sound_wave_bars.dart';

/// Lists previously generated audio for a user; play or delete each one.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({required this.userId, super.key});

  final String userId;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _playback = AudioPlaybackService();
  String? _playingId;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  // Dismissible removes its child from the tree the instant the swipe
  // animation finishes, but the underlying delete + provider refresh is
  // async — without this, the same widget/key can briefly still be in
  // the rebuilt list and Flutter throws "a dismissed Dismissible widget
  // is still part of the tree". Tracking locally lets us filter it out
  // immediately instead of waiting on the provider round-trip.
  final _removedIds = <String>{};

  @override
  void initState() {
    super.initState();
    _playerStateSubscription = _playback.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed && mounted) {
        setState(() => _playingId = null);
      }
    });
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _playback.dispose();
    super.dispose();
  }

  Future<void> _togglePlay(GeneratedAudioModel audio) async {
    if (_playingId == audio.id) {
      await _playback.pause();
      setState(() => _playingId = null);
      return;
    }
    setState(() => _playingId = audio.id);
    try {
      await _playback.playFile(audio.filePath);
    } catch (e) {
      if (!mounted) return;
      setState(() => _playingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not play this file: $e')),
      );
    }
  }

  Future<bool> _confirmDelete(GeneratedAudioModel audio) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Delete this audio?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;

    if (_playingId == audio.id) {
      await _playback.stop();
      setState(() => _playingId = null);
    }
    setState(() => _removedIds.add(audio.id));
    await ref.read(generatedAudioActionsProvider).delete(audio);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(generatedAudioForUserProvider(widget.userId));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('Error: $error')),
        data: (allItems) {
          final items =
              allItems.where((a) => !_removedIds.contains(a.id)).toList();
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.history_rounded,
              title: 'Nothing generated yet',
              subtitle: 'Go generate some speech first — it\'ll show up here.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 4),
            itemBuilder: (context, index) {
              final audio = items[index];
              final isPlaying = _playingId == audio.id;
              return Dismissible(
                key: ValueKey(audio.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => _confirmDelete(audio),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(Icons.delete_rounded, color: scheme.onErrorContainer),
                ),
                child: Card(
                  child: ListTile(
                    leading: IconButton.filledTonal(
                      icon: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      onPressed: () => _togglePlay(audio),
                    ),
                    title: Text(
                      audio.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              friendlyDateTime(audio.createdAt) +
                                  (audio.durationMs != null
                                      ? ' · ${friendlyDuration(Duration(milliseconds: audio.durationMs!))}'
                                      : ''),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isPlaying) ...[
                            const SizedBox(width: 8),
                            SoundWaveBars(color: scheme.primary, height: 14),
                          ],
                        ],
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => _confirmDelete(audio),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
