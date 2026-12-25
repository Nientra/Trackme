import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/sloth_sticker.dart';
import '../../widgets/system_ui.dart';

/// Rank up (design 30). Shown when a completion pushes the player across a
/// rank boundary (E -> D at level 5, D -> C at 10, C -> B at 20, B -> A at 35,
/// A -> S at 50). Only real numbers appear: the rank names and titles come
/// from SysRank, and the gains are the XP and gold this quest actually paid.
class RankUpScreen extends StatelessWidget {
  final int level;
  final int xpEarned;
  final int goldEarned;

  const RankUpScreen({
    super.key,
    required this.level,
    this.xpEarned = 0,
    this.goldEarned = 0,
  });

  static String _titleCase(String raw) {
    if (raw.isEmpty) return raw;
    final lower = raw.toLowerCase();
    return lower
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  /// The level at which the next rank begins, or null at the top rank.
  static int? nextRankLevel(int level) {
    if (level < 5) return 5;
    if (level < 10) return 10;
    if (level < 20) return 20;
    if (level < 35) return 35;
    if (level < 50) return 50;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final toRank = SysRank.rank(level);
    final fromRank = SysRank.rank(level - 1 < 1 ? 1 : level - 1);
    final title = _titleCase(SysRank.title(level));
    final next = nextRankLevel(level);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(leading: const BackButton()),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.sm),
              Text(
                'RANK UP',
                style: AppTextStyles.caption.copyWith(
                  letterSpacing: 3,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const SlothStickerView(sticker: SlothSticker.levelUp, size: 150),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RankBubble(label: fromRank, filled: false),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md),
                    child: Text(
                      '›',
                      style: AppTextStyles.title.copyWith(
                        fontSize: 26,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  _RankBubble(label: toRank, filled: true),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Rank $toRank',
                  style: AppTextStyles.display.copyWith(fontSize: 40)),
              const SizedBox(height: 6),
              Text.rich(
                TextSpan(
                  style: AppTextStyles.bodyMuted,
                  children: [
                    const TextSpan(text: 'New title: '),
                    TextSpan(
                      text: title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding:
                    const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.surfaceBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Gain(value: '+$xpEarned', label: 'XP'),
                    Container(
                        width: 1,
                        height: 34,
                        color: AppColors.surfaceBorder),
                    _Gain(value: '+$goldEarned', label: 'GOLD'),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                next == null
                    ? 'Rank S is the top rank. There is nothing left to climb.'
                    : 'Level $next starts rank ${SysRank.rank(next)}.',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.purpleMid,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  child: Text('Continue', style: AppTextStyles.button),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class _RankBubble extends StatelessWidget {
  final String label;
  final bool filled;
  const _RankBubble({required this.label, required this.filled});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? AppColors.purpleMid : AppColors.surfaceLight,
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Text(
        label,
        style: AppTextStyles.headline.copyWith(
          fontSize: 22,
          color: filled ? Colors.white : AppColors.textMuted,
        ),
      ),
    );
  }
}

class _Gain extends StatelessWidget {
  final String value;
  final String label;
  const _Gain({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style: AppTextStyles.headline.copyWith(
                fontSize: 22, color: AppColors.flameOrange)),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            letterSpacing: 1.4,
            fontWeight: FontWeight.w800,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
