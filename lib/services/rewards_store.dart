import 'dart:convert';

import '../models/goal.dart';
import 'hive_service.dart';

/// One thing the user bought with gold.
class Redemption {
  final String item;
  final int cost;
  final DateTime date;

  const Redemption({required this.item, required this.cost, required this.date});

  Map<String, dynamic> toJson() =>
      {'item': item, 'cost': cost, 'date': date.toIso8601String()};

  static Redemption? fromJson(Object? raw) {
    if (raw is! String) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final date = DateTime.tryParse((map['date'] as String?) ?? '');
      final item = map['item'] as String?;
      final cost = map['cost'] as int?;
      if (date == null || item == null || cost == null) return null;
      return Redemption(item: item, cost: cost, date: date);
    } catch (_) {
      return null;
    }
  }
}

/// Gold spending and streak freezes (design screens 27 and 31).
///
/// Kept in the settings box so it stays local-first like the rest of the
/// app: the freeze count and the redemption log never leave the phone.
/// Existing users start with zero freezes and zero redemptions, so their
/// streaks behave exactly as before.
class RewardsStore {
  RewardsStore._();

  static const int freezeCost = 120;
  static const String freezeItemId = 'streak_freeze';
  static const String freezeItemLabel = 'Streak freeze';

  static const _kFreezes = 'streak_freezes';
  static const _kRedemptions = 'redemptions';

  static int get freezeCount => (HiveService.settingsBox.get(_kFreezes) as int?) ?? 0;

  static List<Redemption> get redemptions {
    final raw = (HiveService.settingsBox.get(_kRedemptions) as List?) ?? const [];
    return raw.map(Redemption.fromJson).whereType<Redemption>().toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  static Future<void> addFreeze(int count) async {
    await HiveService.settingsBox.put(_kFreezes, freezeCount + count);
  }

  static Future<void> consumeFreeze() async {
    final left = freezeCount - 1;
    await HiveService.settingsBox.put(_kFreezes, left < 0 ? 0 : left);
  }

  static Future<void> recordRedemption(String item, int cost) async {
    final list = (HiveService.settingsBox.get(_kRedemptions) as List?)?.toList() ?? [];
    list.add(jsonEncode(
        Redemption(item: item, cost: cost, date: DateTime.now()).toJson()));
    await HiveService.settingsBox.put(_kRedemptions, list);
  }

  /// If [goal] missed one or more days since its last completion, spend
  /// freezes to cover them. Returns true when the streak was saved.
  ///
  /// Freezes are only spent when they cover every missed day - a partial
  /// cover would waste them without saving the streak.
  static bool coverMissedDays(Goal goal) {
    if (goal.streak == 0) return false;
    final last = goal.lastCompleted;
    if (last == null) return false;

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final lastDate = DateTime(last.year, last.month, last.day);
    final gap = todayDate.difference(lastDate).inDays;
    if (gap <= 1) return false; // completed today or yesterday: nothing missed

    final missed = gap - 1;
    if (freezeCount < missed) return false;

    for (var i = 0; i < missed; i++) {
      consumeFreeze();
    }
    // The last covered day becomes "yesterday" so the streak continues if
    // the user shows up today.
    goal.lastCompleted = todayDate.subtract(const Duration(days: 1));
    return true;
  }
}
