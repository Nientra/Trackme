import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/learning_note.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../services/task_note_service.dart';

/// The "what did you do?" sheet shown when a quest is finished (design 50).
/// A line, a photo or a link, saved into the notes timeline. Skipping saves
/// nothing, so finishing a quest never blocks on writing a note.
///
/// Pass [existing] to edit a note that is already saved.
Future<void> showTaskNoteSheet(
  BuildContext context, {
  required String questId,
  required String title,
  required String emoji,
  LearningNote? existing,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => TaskNoteSheet(
      questId: questId,
      title: title,
      emoji: emoji,
      existing: existing,
    ),
  );
}

class TaskNoteSheet extends StatefulWidget {
  final String questId;
  final String title;
  final String emoji;
  final LearningNote? existing;

  const TaskNoteSheet({
    super.key,
    required this.questId,
    required this.title,
    required this.emoji,
    this.existing,
  });

  @override
  State<TaskNoteSheet> createState() => _TaskNoteSheetState();
}

class _TaskNoteSheetState extends State<TaskNoteSheet> {
  late final TextEditingController _text;
  late final TextEditingController _link;
  XFile? _pickedImage;
  bool _imageRemoved = false;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  bool get _hasImage =>
      !_imageRemoved &&
      (_pickedImage != null || widget.existing?.imagePath != null);

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.existing?.text ?? '');
    _link = TextEditingController(text: widget.existing?.linkUrl ?? '');
  }

  @override
  void dispose() {
    _text.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _pickedImage = image;
          _imageRemoved = false;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the photo picker')),
        );
      }
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final text = _text.text.trim();
    final link = _link.text.trim();
    if (text.isEmpty && !_hasImage && link.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write a line, add a photo or paste a link')),
      );
      return;
    }
    setState(() => _saving = true);
    final service = TaskNoteService.instance;
    if (_isEditing) {
      await service.update(
        widget.questId,
        widget.existing!.id,
        text: text,
        pickedImagePath: _pickedImage?.path,
        removeImage: _imageRemoved,
        linkUrl: link.isEmpty ? null : link,
        removeLink: link.isEmpty,
      );
    } else {
      await service.add(
        questId: widget.questId,
        title: widget.title,
        emoji: widget.emoji,
        text: text,
        pickedImagePath: _pickedImage?.path,
        linkUrl: link.isEmpty ? null : link,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceBorder,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                Text(
                  _isEditing ? 'EDIT NOTE' : 'TASK COMPLETE',
                  style: AppTextStyles.caption.copyWith(
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isEditing ? 'Edit this note' : 'What did\nyou do?',
                  style: AppTextStyles.display.copyWith(fontSize: 34),
                ),
                const SizedBox(height: 6),
                Text(
                  'A line, a photo or a link. It saves to Notes.',
                  style: AppTextStyles.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _text,
                  minLines: 3,
                  maxLines: 6,
                  autofocus: !_isEditing,
                  style: AppTextStyles.body,
                  decoration: const InputDecoration(
                    hintText: 'Finished the two-pointer pattern. Wrote the dry run first, then coded it.',
                  ),
                ),
                if (_hasImage) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Image.file(
                          File(_pickedImage?.path ??
                              widget.existing!.imagePath!),
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: InkWell(
                          onTap: () => setState(() {
                            _pickedImage = null;
                            _imageRemoved = true;
                          }),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                                color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _AttachTile(
                        icon: Icons.image_outlined,
                        label: _hasImage ? 'PHOTO ADDED' : 'PHOTO',
                        onTap: _pickImage,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _AttachTile(
                        icon: Icons.link_rounded,
                        label: 'LINK',
                        onTap: () async {
                          final controller =
                              TextEditingController(text: _link.text);
                          final value = await showDialog<String>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: AppColors.surface,
                              title: const Text('Paste a link',
                                  style: AppTextStyles.title),
                              content: TextField(
                                controller: controller,
                                autofocus: true,
                                keyboardType: TextInputType.url,
                                style: AppTextStyles.body,
                                decoration: const InputDecoration(
                                    hintText: 'https://...'),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(ctx, controller.text),
                                  child: const Text('Add'),
                                ),
                              ],
                            ),
                          );
                          if (value != null && mounted) {
                            setState(() => _link.text = value.trim());
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (_link.text.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      const Icon(Icons.link,
                          size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _link.text.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            size: 16, color: AppColors.textMuted),
                        onPressed: () => setState(() => _link.clear()),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.surfaceBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.menu_book_outlined,
                          size: 18, color: AppColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: AppTextStyles.caption,
                            children: [
                              const TextSpan(text: 'Saves to Notes as '),
                              TextSpan(
                                text: '${widget.emoji} ${widget.title}'.trim(),
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              TextSpan(
                                text:
                                    ' · ${DateFormat('MMM d').format(DateTime.now())}',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            _saving ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                        child: const Text('Skip'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.purpleMid,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.2, color: Colors.white),
                              )
                            : Text(_isEditing ? 'Save changes' : 'Save note',
                                style: AppTextStyles.button),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttachTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _AttachTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.surfaceBorder),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, size: 20, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
                fontSize: 10,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
