import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';

/// Selected filters for the quest log (design screen 13).
///
/// [type] null means "All". [state] is 'open', 'cleared', 'missed' or null
/// for every state. [sort] is 'time' or 'xp'. There is deliberately no rank
/// filter: the app stores a quest's difficulty, not a per-quest rank, so a
/// rank row would be decoration rather than a filter.
class QuestFilter {
  final String? type;
  final String? state;
  final String sort;

  const QuestFilter({this.type, this.state, this.sort = 'time'});

  bool get isActive => type != null || state != null;

  QuestFilter copyWith({String? type, String? state, String? sort, bool clearType = false, bool clearState = false}) =>
      QuestFilter(
        type: clearType ? null : (type ?? this.type),
        state: clearState ? null : (state ?? this.state),
        sort: sort ?? this.sort,
      );

  static const empty = QuestFilter();
}

const questTypes = ['Fitness', 'Study', 'Mindfulness', 'Skill', 'Custom'];
const questStates = [('open', 'Open'), ('cleared', 'Cleared'), ('missed', 'Missed')];
const questSorts = [('time', 'Time'), ('xp', 'XP')];

/// Opens the filter sheet. Returns the chosen filter, or null if dismissed.
Future<QuestFilter?> showQuestFilterSheet(
  BuildContext context, {
  required QuestFilter current,
  required List<(String, String)> quests,
}) {
  return showModalBottomSheet<QuestFilter>(
    context: context,
    backgroundColor: AppColors.background,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (ctx) => _FilterSheet(initial: current, quests: quests),
  );
}

class _FilterSheet extends StatefulWidget {
  final QuestFilter initial;
  final List<(String, String)> quests;
  const _FilterSheet({required this.initial, required this.quests});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late QuestFilter _draft = widget.initial;

  int get _matchCount => widget.quests
      .where((q) =>
          (_draft.type == null || q.$1 == _draft.type) &&
          (_draft.state == null || q.$2 == _draft.state))
      .length;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceBorder,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            Row(
              children: [
                Text('Filter quests',
                    style: AppTextStyles.display.copyWith(fontSize: 26)),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() => _draft = QuestFilter(sort: _draft.sort)),
                  child: Text('Reset',
                      style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const _SectionLabel('TYPE'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Chip(
                  label: 'All',
                  selected: _draft.type == null,
                  onTap: () => setState(() => _draft = _draft.copyWith(clearType: true)),
                ),
                for (final t in questTypes)
                  _Chip(
                    label: t,
                    selected: _draft.type == t,
                    onTap: () => setState(() => _draft = _draft.copyWith(type: t)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const _SectionLabel('STATE'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in questStates)
                  _Chip(
                    label: s.$2,
                    selected: _draft.state == s.$1,
                    onTap: () => setState(() => _draft = _draft.state == s.$1
                        ? _draft.copyWith(clearState: true)
                        : _draft.copyWith(state: s.$1)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const _SectionLabel('SORT BY'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in questSorts)
                  _Chip(
                    label: s.$2,
                    selected: _draft.sort == s.$1,
                    onTap: () => setState(() => _draft = _draft.copyWith(sort: s.$1)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_draft),
                child: Text(_matchCount == 1
                    ? 'Show 1 quest'
                    : 'Show $_matchCount quests'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: AppTextStyles.caption
                .copyWith(letterSpacing: 1.8, fontWeight: FontWeight.w800)),
      );
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.flameOrange.withValues(alpha: 0.55)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(label,
            style: AppTextStyles.body.copyWith(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: AppColors.textPrimary)),
      ),
    );
  }
}
