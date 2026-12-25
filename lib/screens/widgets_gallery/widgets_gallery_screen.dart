import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/goal_service.dart';
import '../../services/quest_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_clock.dart';
import '../../widgets/duo_widget_preview.dart';

/// Widget gallery (design 44). Explains the two widget sizes and lets the
/// user preview the four streak states. Every number on this page comes from
/// the real data: the streak, the next quest, the name in the greeting and the
/// last five days of ticks. Only the *state* is a preview, and the page says so.
class WidgetsGalleryScreen extends StatefulWidget {
  const WidgetsGalleryScreen({super.key});

  @override
  State<WidgetsGalleryScreen> createState() => _WidgetsGalleryScreenState();
}

class _WidgetsGalleryScreenState extends State<WidgetsGalleryScreen> {
  DuoUrgency? _preview;

  static const _states = <({String label, DuoUrgency urgency})>[
    (label: 'Ready', urgency: DuoUrgency.ready),
    (label: 'At risk', urgency: DuoUrgency.late),
    (label: 'Done', urgency: DuoUrgency.done),
    (label: 'Repair', urgency: DuoUrgency.lastCall),
  ];

  @override
  Widget build(BuildContext context) {
    final goalService = context.watch<GoalService>();
    final questService = context.watch<QuestService>();
    final settings = context.watch<SettingsService>();

    final goals = goalService.goals;
    final goal = goals.isEmpty ? null : goals.first;
    final streak = goal?.streak ?? 0;
    final done = goal?.isCompletedToday ?? false;
    final now = AppClock.now();
    final realUrgency = duoUrgencyFor(done, now.hour);
    final urgency = _preview ?? realUrgency;

    final days = [
      for (var i = 4; i >= 0; i--)
        DateTime(now.year, now.month, now.day - i)
    ];
    final last5 = [
      for (final d in days)
        goal?.notes.any((n) =>
                n.date.year == d.year &&
                n.date.month == d.month &&
                n.date.day == d.day) ??
            false
    ];

    final nextQuest = questService.activeQuestsToday.isEmpty
        ? null
        : questService.activeQuestsToday.first;
    final name = settings.fullName.isNotEmpty &&
            settings.fullName != 'Daily Tracker'
        ? settings.fullName
        : settings.userName;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(leading: const BackButton(), title: const Text('Widgets')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
          children: [
            Text('Two sizes, four\nstreak states',
                style: AppTextStyles.display.copyWith(fontSize: 30)),
            const SizedBox(height: 6),
            Text('Tick a goal without opening the app.',
                style: AppTextStyles.bodyMuted),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.surfaceBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _preview == null
                              ? 'Small · your current state'
                              : 'Small · previewing ${_labelFor(urgency)}',
                          style: AppTextStyles.caption.copyWith(
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Text('2 × 1',
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.textMuted)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _SmallWidgetMock(
                    urgency: urgency,
                    streak: streak,
                    nextLabel: nextQuest == null
                        ? (goal == null ? 'No goals yet' : goal.title)
                        : nextQuest.title,
                    nextTime: nextQuest?.startTime,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.surfaceBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _preview == null
                        ? 'Medium · your current state'
                        : 'Medium · previewing ${_labelFor(urgency)}',
                    style: AppTextStyles.caption.copyWith(
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: DuoWidgetPreview(
                      urgency: urgency,
                      style: settings.widgetStyle,
                      bgPath: settings.widgetBgPath,
                      name: name,
                      title: goal == null
                          ? 'Your streak'
                          : '${goal.emoji} ${goal.title}',
                      streak: streak,
                      last5: last5,
                      today: now,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in _states)
                  _StateChip(
                    label: s.label,
                    selected: urgency == s.urgency,
                    isReal: s.urgency == realUrgency,
                    onTap: () => setState(() => _preview = s.urgency),
                  ),
              ],
            ),
            if (_preview != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'This is a preview of the ${_labelFor(urgency)} look. '
                      'Your widget shows ${_labelFor(realUrgency)} right now.',
                      style: AppTextStyles.caption,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _preview = null),
                    child: const Text('Back to mine'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.surfaceBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'The streak widget redraws every time the app changes something, with a 30-minute safety net. A tap on a goal ticks it without opening the app.',
                      style: AppTextStyles.caption,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _labelFor(DuoUrgency u) => switch (u) {
        DuoUrgency.done => 'done',
        DuoUrgency.ready => 'ready',
        DuoUrgency.forgot => 'forgot',
        DuoUrgency.late => 'at risk',
        DuoUrgency.lastCall => 'repair',
      };
}

class _StateChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isReal;
  final VoidCallback onTap;

  const _StateChip({
    required this.label,
    required this.selected,
    required this.isReal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.purpleMid : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? AppColors.purpleMid : AppColors.surfaceBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            if (isReal) ...[
              const SizedBox(width: 6),
              Icon(Icons.circle,
                  size: 6,
                  color: selected ? Colors.white : AppColors.success),
            ],
          ],
        ),
      ),
    );
  }
}

/// The 2 × 1 widget as the user sees it on the home screen.
class _SmallWidgetMock extends StatelessWidget {
  final DuoUrgency urgency;
  final int streak;
  final String nextLabel;
  final String? nextTime;

  const _SmallWidgetMock({
    required this.urgency,
    required this.streak,
    required this.nextLabel,
    this.nextTime,
  });

  Gradient get _gradient => switch (urgency) {
        DuoUrgency.done => const LinearGradient(
            colors: [Color(0xFF9BC89B), Color(0xFF6FAE6F)]),
        DuoUrgency.ready => AppColors.flameGradient,
        DuoUrgency.forgot => AppColors.flameGradient,
        DuoUrgency.late => AppColors.flameGradient,
        DuoUrgency.lastCall => const LinearGradient(
            colors: [Color(0xFFE5484D), Color(0xFF8E1B3A)]),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        gradient: _gradient,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_fire_department,
              color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$streak day${streak == 1 ? '' : 's'}',
                  style: AppTextStyles.title.copyWith(
                      color: Colors.white, fontSize: 16),
                ),
                Text(
                  nextTime == null
                      ? 'Next: $nextLabel'
                      : 'Next: $nextLabel · $nextTime',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
