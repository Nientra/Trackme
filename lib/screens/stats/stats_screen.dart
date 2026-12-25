import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/goal.dart';
import '../../services/goal_service.dart';
import '../../services/progression_service.dart';
import '../../services/quest_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../theme/widget_themes.dart';
import '../../utils/app_clock.dart';
import '../../utils/date_utils_x.dart';
import '../../widgets/weekly_bar_chart.dart';
import '../quests/history_screen.dart';

/// Stats overview (design 28): four counters, the last seven days of quests
/// cleared, then a completion-rate list over the last 30 days. Every number
/// is computed from the goals box, the quests box and the progression box.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalService>().goals;
    final quests = context.watch<QuestService>().quests;
    final progression = context.watch<ProgressionService>();
    final now = AppClock.now();
    final week = DateUtilsX.weekDates(now);

    // Quests cleared per day for the current week.
    final clearedPerDay = List<int>.filled(7, 0);
    for (final quest in quests) {
      for (final day in quest.completionHistory) {
        for (var i = 0; i < 7; i++) {
          if (DateUtilsX.isSameDay(day, week[i])) {
            clearedPerDay[i]++;
            break;
          }
        }
      }
    }

    // Quests cleared in the last 30 days, and how many distinct days had one.
    final monthAgo = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 29));
    var clearedLast30 = 0;
    final activeDays = <String>{};
    for (final quest in quests) {
      for (final day in quest.completionHistory) {
        if (day.isBefore(monthAgo)) continue;
        clearedLast30++;
        activeDays.add('${day.year}-${day.month}-${day.day}');
      }
    }

    final bestStreak = [
      ...goals.map((g) => g.longestStreak),
      ...quests.map((q) => q.longestStreak),
    ].fold<int>(0, (a, b) => a > b ? a : b);

    final focusMinutes =
        quests.fold<int>(0, (sum, q) => sum + q.focusMinutes);
    final focusHours = focusMinutes / 60;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Stats'),
        actions: [
          IconButton(
            tooltip: 'Quest history',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HistoryScreen())),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
          children: [
            Row(
              children: [
                Expanded(
                  child: _CountChip(
                    label: 'LEVEL',
                    value: '${progression.level}',
                    sub: '${progression.totalXp} XP',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CountChip(
                    label: 'DONE',
                    value: '$clearedLast30',
                    sub: activeDays.length == 1
                        ? '1 DAY'
                        : '${activeDays.length} DAYS',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CountChip(
                    label: 'BEST',
                    value: '$bestStreak',
                    sub: 'STREAK',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CountChip(
                    label: 'FOCUS',
                    value: focusMinutes == 0
                        ? '0'
                        : (focusHours >= 1
                            ? focusHours.toStringAsFixed(1)
                            : '$focusMinutes'),
                    sub: focusHours >= 1 ? 'HOURS' : 'MINUTES',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x1A8A6F4E),
                      blurRadius: 14,
                      offset: Offset(0, 5)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text('LAST 7 DAYS',
                          style: AppTextStyles.caption
                              .copyWith(letterSpacing: 1.8)),
                      const Spacer(),
                      Text('QUESTS CLEARED',
                          style: AppTextStyles.caption
                              .copyWith(letterSpacing: 1.8)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  WeeklyBarChart(
                    values: [for (final c in clearedPerDay) c.toDouble()],
                    barColor: AppColors.flameOrange,
                  ),
                  if (clearedPerDay.every((c) => c == 0))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        'No quests cleared this week yet.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.caption,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('COMPLETION RATE · 30 DAYS',
                style: AppTextStyles.caption.copyWith(letterSpacing: 1.8)),
            const SizedBox(height: AppSpacing.sm),
            if (goals.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Center(
                  child: Text('No goals yet', style: AppTextStyles.bodyMuted),
                ),
              )
            else
              ...goals.map((goal) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _GoalRateRow(
                      goal: goal,
                      completions: goal.notes
                          .where((n) => !n.date.isBefore(monthAgo))
                          .length,
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  const _CountChip(
      {required this.label, required this.value, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: const [
          BoxShadow(
              color: Color(0x148A6F4E), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppTextStyles.caption.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(value,
              style: AppTextStyles.display.copyWith(fontSize: 22, height: 1.0)),
          const SizedBox(height: 2),
          Text(sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption
                  .copyWith(fontSize: 10, letterSpacing: 0)),
        ],
      ),
    );
  }
}

class _GoalRateRow extends StatelessWidget {
  final Goal goal;
  final int completions;
  const _GoalRateRow({required this.goal, required this.completions});

  @override
  Widget build(BuildContext context) {
    final theme = WidgetThemes.byId(goal.themeId);
    final pct = ((completions / 30) * 100).round().clamp(0, 100);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: const [
          BoxShadow(
              color: Color(0x148A6F4E), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.light.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Text(goal.emoji, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(goal.title,
                          style: AppTextStyles.title.copyWith(fontSize: 16),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    Text('$pct%',
                        style: AppTextStyles.title.copyWith(
                            fontSize: 15, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: (completions / 30).clamp(0.0, 1.0),
                    minHeight: 9,
                    backgroundColor: AppColors.surfaceLight,
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.success),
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
