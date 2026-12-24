import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/quest.dart';
import '../../services/quest_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_utils_x.dart';

/// Quest history (design screen 33): the last two weeks, newest first, with
/// each day's quests marked cleared (+XP) or missed.
///
/// Everything here comes from data the app already keeps: each quest's
/// [Quest.completionHistory] (dates only) and its repeat days
/// ([Quest.targetDays]). The app does not record the clock time of a
/// completion, so entries show the quest and its XP, not a timestamp.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, this.days = 14});

  final int days;

  @override
  Widget build(BuildContext context) {
    final quests = context.watch<QuestService>().quests;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    final groups = <DateTime, List<_HistoryEntry>>{};
    for (var i = 0; i < days; i++) {
      final day = todayDate.subtract(Duration(days: i));
      final entries = <_HistoryEntry>[];
      for (final quest in quests) {
        final cleared =
            quest.completionHistory.any((d) => DateUtilsX.isSameDay(d, day));
        if (cleared) {
          entries.add(_HistoryEntry(quest: quest, cleared: true));
          continue;
        }
        if (_scheduledOn(quest, day)) {
          entries.add(_HistoryEntry(quest: quest, cleared: false));
        }
      }
      if (entries.isNotEmpty) groups[day] = entries;
    }

    final orderedDays = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('History'),
      ),
      body: SafeArea(
        child: orderedDays.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Text(
                    'Nothing logged yet. Clear a quest and it shows up here.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMuted,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
                children: [
                  for (final day in orderedDays) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, top: 6),
                      child: Text(_dayLabel(day, todayDate),
                          style: AppTextStyles.caption.copyWith(
                              letterSpacing: 1.8, fontWeight: FontWeight.w800)),
                    ),
                    Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x148A6F4E),
                              blurRadius: 12,
                              offset: Offset(0, 4)),
                        ],
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < groups[day]!.length; i++) ...[
                            _HistoryRow(entry: groups[day]![i]),
                            if (i != groups[day]!.length - 1)
                              const Divider(
                                  height: 1, indent: AppSpacing.md, endIndent: AppSpacing.md),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  /// A quest counts as scheduled on [day] when the weekday is one of its
  /// repeat days (or it repeats daily) and it already existed that day.
  static bool _scheduledOn(Quest quest, DateTime day) {
    final created = quest.createdAt;
    if (DateTime(created.year, created.month, created.day).isAfter(day)) {
      return false;
    }
    final targetDays = quest.targetDays;
    if (targetDays == null || targetDays.isEmpty) return true;
    return targetDays.contains(day.weekday);
  }

  static String _dayLabel(DateTime day, DateTime today) {
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'TODAY';
    if (diff == 1) return 'YESTERDAY';
    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];
    return '${day.day} ${months[day.month - 1]}';
  }
}

class _HistoryEntry {
  final Quest quest;
  final bool cleared;
  const _HistoryEntry({required this.quest, required this.cleared});
}

class _HistoryRow extends StatelessWidget {
  final _HistoryEntry entry;
  const _HistoryRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final quest = entry.quest;
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(quest.title,
                    style: AppTextStyles.title.copyWith(fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(quest.type, style: AppTextStyles.caption),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            entry.cleared ? '+${quest.xp} XP' : 'missed',
            style: AppTextStyles.title.copyWith(
              fontSize: 15,
              color: entry.cleared ? AppColors.success : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}
