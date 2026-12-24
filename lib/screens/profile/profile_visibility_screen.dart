import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/goal_service.dart';
import '../../services/quest_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';

/// "What friends can see" (design screen 40).
///
/// Only the two switches that actually change what other people receive are
/// here: the tasks/quests section on the public profile, and whether the
/// account shows up in search. Per-item eye toggles control which goals and
/// quests are published - hidden ids stay on the phone and are simply left
/// out of the profile sync. Notes and focus hours are not published today,
/// so they get no switch.
class ProfileVisibilityScreen extends StatelessWidget {
  const ProfileVisibilityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final goals = context.watch<GoalService>().goals;
    final quests = context.watch<QuestService>().quests;

    final items = <(String, String, String)>[
      for (final g in goals) (g.id, g.title, g.emoji),
      for (final q in quests) (q.id, q.title, q.emoji),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('What friends can see'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x148A6F4E), blurRadius: 12, offset: Offset(0, 4)),
                ],
              ),
              child: Column(
                children: [
                  _ToggleRow(
                    title: 'Tasks section',
                    subtitle: 'Show my goals and quests on my profile',
                    value: settings.shareQuests,
                    onChanged: (v) => settings.setShareQuests(v),
                  ),
                  const Divider(height: 1, indent: AppSpacing.md, endIndent: AppSpacing.md),
                  _ToggleRow(
                    title: 'Findable in search',
                    subtitle: 'Let people find me by username',
                    value: settings.discoverable,
                    onChanged: (v) => settings.setDiscoverable(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('PER ITEM',
                style: AppTextStyles.caption
                    .copyWith(letterSpacing: 1.8, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text('Nothing to share yet.', style: AppTextStyles.bodyMuted),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x148A6F4E), blurRadius: 12, offset: Offset(0, 4)),
                  ],
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      _ItemRow(
                        id: items[i].$1,
                        title: items[i].$2,
                        emoji: items[i].$3,
                        hidden: settings.isHiddenOnProfile(items[i].$1),
                        enabled: settings.shareQuests,
                        onToggle: (hidden) =>
                            settings.setProfileHidden(items[i].$1, hidden),
                      ),
                      if (i != items.length - 1)
                        const Divider(
                            height: 1, indent: AppSpacing.md, endIndent: AppSpacing.md),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_outline, size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Hidden items stay on your phone only.',
                        style: AppTextStyles.body.copyWith(
                            fontSize: 13.5, color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 10, 10, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.title.copyWith(fontSize: 16)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTextStyles.bodyMuted.copyWith(fontSize: 13)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.success,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: AppColors.surfaceBorder,
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final String id;
  final String title;
  final String emoji;
  final bool hidden;
  final bool enabled;
  final ValueChanged<bool> onToggle;
  const _ItemRow({
    required this.id,
    required this.title,
    required this.emoji,
    required this.hidden,
    required this.enabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? () => onToggle(!hidden) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: 14),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 17)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  style: AppTextStyles.body.copyWith(fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
            Icon(
              hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              size: 20,
              color: enabled
                  ? (hidden ? AppColors.textMuted : AppColors.textSecondary)
                  : AppColors.surfaceBorder,
            ),
          ],
        ),
      ),
    );
  }
}
