import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/quest.dart';
import '../../services/quest_share.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';

/// Share a quest as a code (design screen 19).
///
/// The code is the app's own [QuestShare] payload - the same one the quest
/// menu has always produced - shown in full so it can be copied, plus the
/// usual share sheet. There is no short code like the design's "TRK-7F2A":
/// a short code needs a server to map it back to the quest, and TrackMe is
/// local-first, so the real code is what gets shared.
class ShareQuestScreen extends StatelessWidget {
  const ShareQuestScreen({super.key, required this.quest});

  final Quest quest;

  @override
  Widget build(BuildContext context) {
    final code = QuestShare.encode(quest);
    final window = quest.startTime == null
        ? null
        : (quest.endTime == null
            ? quest.startTime
            : '${quest.startTime} - ${quest.endTime}');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Share quest'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x148A6F4E), blurRadius: 12, offset: Offset(0, 4)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('QUEST',
                          style: AppTextStyles.caption
                              .copyWith(letterSpacing: 1.8, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: AppColors.surfaceBorder),
                        ),
                        child: Text(quest.difficulty.toUpperCase(),
                            style: AppTextStyles.caption
                                .copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('${quest.emoji} ${quest.title}',
                      style: AppTextStyles.headline.copyWith(fontSize: 22)),
                  const SizedBox(height: 6),
                  Text(
                    [
                      '${quest.items.length} goals',
                      if (window != null) window,
                      quest.type,
                    ].join(' · '),
                    style: AppTextStyles.bodyMuted.copyWith(fontSize: 14),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: AppColors.surfaceBorder),
                  ),
                  Row(
                    children: [
                      Text('Reward',
                          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text('+${quest.xp} XP',
                          style: AppTextStyles.title
                              .copyWith(fontSize: 16, color: AppColors.purpleMid)),
                    ],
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
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x148A6F4E), blurRadius: 14, offset: Offset(0, 5)),
                ],
              ),
              child: Column(
                children: [
                  Text('SHARE CODE',
                      style: AppTextStyles.caption
                          .copyWith(letterSpacing: 2.4, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: SelectableText(
                      code,
                      textAlign: TextAlign.center,
                      maxLines: 4,
                      style: AppTextStyles.caption.copyWith(
                          fontSize: 11.5,
                          letterSpacing: 0.6,
                          height: 1.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'A friend can add this quest with the code, not a link.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMuted.copyWith(fontSize: 13.5),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Code copied')),
                        );
                      },
                      child: const Text('Copy code'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => SharePlus.instance.share(
                        ShareParams(text: QuestShare.shareText(quest), subject: 'TrackMe quest')),
                    child: Text('Share the whole message instead',
                        style: AppTextStyles.body.copyWith(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Icon(Icons.info_outline, size: 15, color: AppColors.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'The friend keeps their own streak; the code only copies the quest.',
                    style: AppTextStyles.bodyMuted.copyWith(fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
