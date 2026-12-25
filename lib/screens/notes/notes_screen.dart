import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/goal.dart';
import '../../models/learning_note.dart';
import '../../services/goal_service.dart';
import '../../services/task_note_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_clock.dart';
import '../../widgets/edit_note_sheet.dart';
import '../../widgets/task_note_sheet.dart';

/// The notes timeline (design 34). Notes come from two places: the habit
/// notes written when a goal is marked done, and the quest notes written from
/// the "what did you do?" sheet when a quest is finished. Both are shown here
/// in one list, newest first.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goalService = context.watch<GoalService>();
    final taskNotes = TaskNoteService.instance;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Notes'),
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: taskNotes,
          builder: (context, _) {
            final entries = _collect(goalService, taskNotes);
            final thisMonth = entries
                .where((e) =>
                    e.date.year == AppClock.now().year &&
                    e.date.month == AppClock.now().month)
                .length;
            final bestStreak = goalService.goals.isEmpty
                ? 0
                : goalService.goals
                    .map((g) => g.streak)
                    .reduce((a, b) => a > b ? a : b);

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
                  child: TextField(
                    controller: _searchController,
                    style: AppTextStyles.body,
                    decoration: InputDecoration(
                      hintText: 'Search your notes...',
                      prefixIcon: const Icon(Icons.search,
                          color: AppColors.textMuted, size: 20),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close,
                                  color: AppColors.textMuted, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                Expanded(
                  child: entries.isEmpty
                      ? _EmptyNotes(hasQuery: _query.isNotEmpty)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.md,
                              AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
                          itemCount: entries.length + 2,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm),
                                child: _MonthHeader(
                                  count: thisMonth,
                                  streak: bestStreak,
                                ),
                              );
                            }
                            if (index == entries.length + 1) {
                              return const _NotesFooter();
                            }
                            final entry = entries[index - 1];
                            return Padding(
                              padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm),
                              child: _NoteTile(
                                entry: entry,
                                onOpen: () => _open(context, entry),
                                onEdit: () => _open(context, entry),
                                onDelete: () => _delete(context, entry),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Merges habit notes and quest notes, applies the search box, newest first.
  List<_NoteEntry> _collect(
      GoalService goalService, TaskNoteService taskNotes) {
    final q = _query.trim().toLowerCase();
    final out = <_NoteEntry>[];

    for (final e in goalService.allNotes(query: _query)) {
      out.add(_NoteEntry(
        note: e.note,
        label: e.goal.title,
        emoji: e.goal.emoji,
        date: e.note.date,
        goal: e.goal,
      ));
    }
    for (final e in taskNotes.allNotes()) {
      if (q.isNotEmpty) {
        final matches = e.note.text.toLowerCase().contains(q) ||
            e.title.toLowerCase().contains(q);
        if (!matches) continue;
      }
      out.add(_NoteEntry(
        note: e.note,
        label: e.title,
        emoji: e.emoji,
        date: e.note.date,
        questId: e.questId,
      ));
    }

    out.sort((a, b) => b.date.compareTo(a.date));
    return out;
  }

  Future<void> _open(BuildContext context, _NoteEntry entry) async {
    if (entry.goal != null) {
      await showEditNoteSheet(context,
          goal: entry.goal!, note: entry.note);
      return;
    }
    await showTaskNoteSheet(
      context,
      questId: entry.questId!,
      title: entry.label,
      emoji: entry.emoji,
      existing: entry.note,
    );
  }

  Future<void> _delete(BuildContext context, _NoteEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete this note?', style: AppTextStyles.title),
        content: const Text(
          'This removes the note and any attached photo or link. It won\'t change your streak.',
          style: AppTextStyles.bodyMuted,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (entry.goal != null) {
      await context.read<GoalService>().deleteNote(entry.goal!, entry.note.id);
    } else {
      await TaskNoteService.instance
          .delete(entry.questId!, entry.note.id);
    }
  }
}

class _NoteEntry {
  final LearningNote note;
  final String label;
  final String emoji;
  final DateTime date;
  final Goal? goal;
  final String? questId;

  const _NoteEntry({
    required this.note,
    required this.label,
    required this.emoji,
    required this.date,
    this.goal,
    this.questId,
  });
}

class _MonthHeader extends StatelessWidget {
  final int count;
  final int streak;
  const _MonthHeader({required this.count, required this.streak});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              count == 1 ? '1 note this month' : '$count notes this month',
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.flameOrange.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              'STREAK $streak',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: AppColors.flameRed,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  final _NoteEntry entry;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NoteTile({
    required this.entry,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  String get _title {
    final firstLine = entry.note.text
        .split('\n')
        .firstWhere((l) => l.trim().isNotEmpty, orElse: () => '')
        .trim();
    if (firstLine.isNotEmpty) return firstLine;
    if (entry.note.imagePath != null) return 'Photo note';
    if (entry.note.linkUrl != null) return 'Link note';
    return 'Note';
  }

  String get _when {
    final now = AppClock.now();
    final diff = now.difference(entry.date);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${entry.date.day}/${entry.date.month}';
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = entry.note.imagePath != null &&
        File(entry.note.imagePath!).existsSync();
    final hasLink = entry.note.linkUrl != null;

    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.title.copyWith(fontSize: 16),
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.more_horiz,
                    size: 18, color: AppColors.textMuted),
                color: AppColors.surfaceLight,
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(
                    value: 'delete',
                    child:
                        Text('Delete', style: TextStyle(color: AppColors.danger)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${entry.emoji} ${entry.label} · $_when'.trim(),
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              if (hasPhoto)
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Image.file(
                    File(entry.note.imagePath!),
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
                )
              else if (hasLink)
                GestureDetector(
                  onTap: () => _openLink(context, entry.note.linkUrl!),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(Icons.link_rounded,
                        size: 22, color: AppColors.textPrimary),
                  ),
                )
              else
                const SizedBox.shrink(),
              if (hasPhoto || hasLink) const SizedBox(width: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: const Text('OPEN NOTE'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.surfaceBorder),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  textStyle: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    fontSize: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openLink(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open that link')),
      );
    }
  }
}

class _NotesFooter extends StatelessWidget {
  const _NotesFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.add, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Text(
            'Notes come from finished tasks',
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyNotes extends StatelessWidget {
  final bool hasQuery;
  const _EmptyNotes({required this.hasQuery});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasQuery ? Icons.search_off : Icons.menu_book_outlined,
              size: 56,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              hasQuery ? 'No notes match your search' : 'No notes yet',
              style: AppTextStyles.title,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasQuery
                  ? 'Try a different keyword'
                  : 'Finish a task and write what you did.\nNotes show up here.',
              style: AppTextStyles.bodyMuted,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
