import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../data/models/voice_profile_model.dart';
import '../../../providers/user_providers.dart';
import '../../../providers/voice_profile_providers.dart';
import '../../widgets/gradient_avatar.dart';
import '../../widgets/status_chip.dart';

/// Hub screen for a single local user: shows their info and links out to
/// Record / Generate / History.
class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({required this.userId, super.key});

  final String userId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Delete user?'),
        content: const Text(
          'This removes the user and all of their voice samples, '
          'profiles, and generated audio.',
        ),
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

    if (confirmed == true) {
      await ref.read(usersControllerProvider.notifier).deleteUser(userId);
      if (context.mounted) context.go(RoutePaths.userList);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userByIdProvider(userId));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('Error: $error')),
        data: (user) {
          if (user == null) {
            return const Center(child: Text('User not found.'));
          }
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 220,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    tooltip: 'Delete user',
                    onPressed: () => _confirmDelete(context, ref),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: AppTheme.heroGradient(scheme)
                            .map((c) => c.withValues(alpha: 0.16))
                            .toList(),
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GradientAvatar(name: user.name, radius: 36),
                            const SizedBox(height: 12),
                            Text(
                              user.name,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Created ${friendlyDate(user.createdAt)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                sliver: SliverList.list(
                  children: [
                    _NavCard(
                      icon: Icons.mic_rounded,
                      title: 'Record a voice sample',
                      subtitle: 'Create or add to a voice profile',
                      onTap: () =>
                          context.push(RoutePaths.recordPath(userId)),
                    ),
                    _NavCard(
                      icon: Icons.record_voice_over_rounded,
                      title: 'Generate speech',
                      subtitle: 'Type text and speak it in your voice',
                      onTap: () =>
                          context.push(RoutePaths.generatePath(userId)),
                    ),
                    _NavCard(
                      icon: Icons.history_rounded,
                      title: 'History',
                      subtitle: 'Play or delete generated audio',
                      onTap: () =>
                          context.push(RoutePaths.historyPath(userId)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Voice profiles',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    _VoiceProfilesList(userId: userId),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _VoiceProfilesList extends ConsumerWidget {
  const _VoiceProfilesList({required this.userId});

  final String userId;

  Future<void> _confirmDeleteProfile(
    BuildContext context,
    WidgetRef ref,
    VoiceProfileModel profile,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete "${profile.name}"?'),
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
    if (confirmed == true) {
      await ref.read(voiceProfileActionsProvider).deleteProfile(
            userId: userId,
            profileId: profile.id,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(voiceProfilesForUserProvider(userId));
    final scheme = Theme.of(context).colorScheme;

    return profilesAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Text('Could not load profiles: $error'),
      data: (profiles) {
        if (profiles.isEmpty) {
          return Card(
            color: scheme.surfaceContainerLow,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No voice profiles yet — record a sample to create one.',
              ),
            ),
          );
        }
        return Column(
          children: profiles.map((profile) {
            return Card(
              child: ListTile(
                leading: const GradientAvatar(
                  name: '',
                  radius: 20,
                  icon: Icons.graphic_eq_rounded,
                ),
                title: Text(
                  profile.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ProviderChip(provider: profile.provider),
                      VoiceProfileStatusChip(status: profile.status),
                    ],
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () =>
                      _confirmDeleteProfile(context, ref, profile),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _NavCard extends StatelessWidget {
  const _NavCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: scheme.onPrimaryContainer),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
