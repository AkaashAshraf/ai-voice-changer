import 'package:flutter/material.dart';

import '../../data/models/voice_profile_model.dart';

/// Small colored pill showing a [VoiceProfileStatus] — ready (tertiary/
/// green-ish), processing (amber, pulses), or failed (error/red).
class VoiceProfileStatusChip extends StatelessWidget {
  const VoiceProfileStatusChip({required this.status, super.key});

  final VoiceProfileStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    late final Color color;
    late final IconData icon;
    late final String label;

    switch (status) {
      case VoiceProfileStatus.ready:
        color = const Color(0xFF2FBF71);
        icon = Icons.check_circle_rounded;
        label = 'Ready';
      case VoiceProfileStatus.processing:
        color = const Color(0xFFEA9C3C);
        icon = Icons.autorenew_rounded;
        label = 'Processing';
      case VoiceProfileStatus.failed:
        color = scheme.error;
        icon = Icons.error_rounded;
        label = 'Failed';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small neutral pill labelling which engine produced a voice profile
/// ("Fish Audio" cloud clone vs. the local on-device stand-in).
class ProviderChip extends StatelessWidget {
  const ProviderChip({required this.provider, super.key});

  final String provider;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isCloud = provider == 'fishaudio';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isCloud ? Icons.cloud_rounded : Icons.smartphone_rounded,
            size: 14,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            isCloud ? 'Fish Audio' : 'On-device',
            style: TextStyle(
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
