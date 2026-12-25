import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../utils/app_clock.dart';
import 'hive_service.dart';

/// One finished focus session.
typedef FocusSession = ({String questId, int minutes, DateTime at});

/// History of focus sessions, so the focus screen can show real totals
/// ("min today", "min this week") and how many sessions were logged today.
/// Only finished sessions are recorded: a session is logged when it ends or
/// is stopped early, exactly like the quest's own focus total.
class FocusLogService extends ChangeNotifier {
  FocusLogService._();

  static final FocusLogService instance = FocusLogService._();

  /// Null when the box has not been opened yet (screenshot tests open their
  /// own boxes), so a missing box degrades to "no sessions" instead of a crash.
  Box? get _box {
    try {
      return HiveService.focusLogBox;
    } catch (_) {
      return null;
    }
  }

  List<FocusSession> all() {
    final out = <FocusSession>[];
    final box = _box;
    if (box == null) return out;
    for (final raw in box.values) {
      if (raw is! Map) continue;
      final at = DateTime.tryParse(raw['at'] as String? ?? '');
      final minutes = raw['minutes'];
      final questId = raw['questId'];
      if (at == null || minutes is! int || questId is! String) continue;
      out.add((questId: questId, minutes: minutes, at: at));
    }
    return out;
  }

  Future<void> logSession(String questId, int minutes) async {
    if (minutes <= 0) return;
    final box = _box;
    if (box == null) return;
    final now = AppClock.now();
    await box.add({
      'questId': questId,
      'minutes': minutes,
      'at': now.toIso8601String(),
    });
    notifyListeners();
  }

  /// Minutes logged today across every quest.
  int minutesToday() {
    final now = AppClock.now();
    return all()
        .where((s) => AppClock.isSameDay(s.at, now))
        .fold<int>(0, (sum, s) => sum + s.minutes);
  }

  /// Minutes logged since Monday of the current week.
  int minutesThisWeek() {
    final now = AppClock.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return all()
        .where((s) => !s.at.isBefore(monday))
        .fold<int>(0, (sum, s) => sum + s.minutes);
  }

  /// How many sessions this quest has had today.
  int sessionsToday(String questId) {
    final now = AppClock.now();
    return all()
        .where((s) => s.questId == questId && AppClock.isSameDay(s.at, now))
        .length;
  }

  /// Minutes logged today for one quest.
  int minutesTodayFor(String questId) {
    final now = AppClock.now();
    return all()
        .where((s) => s.questId == questId && AppClock.isSameDay(s.at, now))
        .fold<int>(0, (sum, s) => sum + s.minutes);
  }
}
