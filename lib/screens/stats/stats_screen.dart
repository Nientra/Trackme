import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/goal.dart';
import '../../services/goal_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../theme/widget_themes.dart';
import '../../utils/date_utils_x.dart';
import '../../widgets/weekly_bar_chart.dart';
import '../quests/history_screen.dart';

/// Weekly stats, drawn to the warm design set (screens 27-29): a row of
/// compact counters, the last-seven-days bars, then a completion-rate list.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalService>().goals;
    final week = DateUtilsX.weekDates(DateTime.now());

    final dailyMinutes = List<double>.filled(7, 0);
    var totalMinutes = 0;
    var totalCompletions = 0;
    final perGoalCompletions = <String, int>{}; // keyed by goal.id

    for (final goal in goals) {
      var completionsThisWeek = 0;
      for (final note in goal.notes) {
        for (var i = 0; i < 7; i++) {
          if (DateUtilsX.isSameDay(note.date, week[i])) {
            dailyMinutes[i] += goal.dailyMinutes;
            totalMinutes += goal.dailyMinutes;
            totalCompletions++;
            completionsThisWeek++;
            break; // a note can only match one day of the week
          }
        }
      }
      perGoalCompletions[goal.id] = completionsThisWeek;
    }

    final hours = totalMinutes / 60;
    final activeDays = dailyMinutes.where((m) => m > 0).length;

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
                      label: 'DONE', value: '$totalCompletions', sub: 'this week'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CountChip(
                      label: 'FOCUS',
                      value: hours >= 1 ? hours.toStringAsFixed(1) : '$totalMinutes',
                      sub: hours >= 1 ? 'hours' : 'minutes'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CountChip(
                      label: 'DAYS', value: '$activeDays', sub: 'active'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CountChip(
                      label: 'GOALS', value: '${goals.length}', sub: 'tracked'),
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
                      color: Color(0x1A8A6F4E), blurRadius: 14, offset: Offset(0, 5)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text('LAST 7 DAYS',
                          style: AppTextStyles.caption.copyWith(letterSpacing: 1.8)),
                      const Spacer(),
                      Text('MINUTES',
                          style: AppTextStyles.caption.copyWith(letterSpacing: 1.8)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  WeeklyBarChart(values: dailyMinutes),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            Text('COMPLETION RATE · 7 DAYS',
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
                      completions: perGoalCompletions[goal.id] ?? 0,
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
  const _CountChip({required this.label, required this.value, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: const [
          BoxShadow(color: Color(0x148A6F4E), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppTextStyles.caption.copyWith(
                  fontSize: 9.5, letterSpacing: 1.1, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(value,
              style: AppTextStyles.display.copyWith(fontSize: 22, height: 1.0)),
          const SizedBox(height: 2),
          Text(sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontSize: 10, letterSpacing: 0)),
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
    final pct = ((completions / 7) * 100).round();
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: const [
          BoxShadow(color: Color(0x148A6F4E), blurRadius: 12, offset: Offset(0, 4)),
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
                    value: (completions / 7).clamp(0.0, 1.0),
                    minHeight: 9,
                    backgroundColor: AppColors.surfaceLight,
                    valueColor: const AlwaysStoppedAnimation(AppColors.success),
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
