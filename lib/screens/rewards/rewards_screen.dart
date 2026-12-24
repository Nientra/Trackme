import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/progression_service.dart';
import '../../services/rewards_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';

/// Rewards store (design screen 31).
///
/// The shelf holds one item on purpose: a streak freeze, which the streak
/// logic really consumes when a day is missed. Gold is the app's own
/// progression balance - earned only by clearing quests - and a purchase
/// writes a redemption record. Nothing else is sold until it does something.
class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  bool _busy = false;

  Future<void> _buy() async {
    if (_busy) return;
    final progression = context.read<ProgressionService>();
    setState(() => _busy = true);
    final paid = await progression.spend(RewardsStore.freezeCost);
    if (paid) {
      await RewardsStore.addFreeze(1);
      await RewardsStore.recordRedemption(
          RewardsStore.freezeItemId, RewardsStore.freezeCost);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(paid
          ? 'Streak freeze bought. You have ${RewardsStore.freezeCount}.'
          : 'Not enough gold yet. Clear a quest to earn more.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final progression = context.watch<ProgressionService>();
    final gold = progression.gold;
    final freezes = RewardsStore.freezeCount;
    final history = RewardsStore.redemptions;
    final canAfford = gold >= RewardsStore.freezeCost;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Rewards'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.purpleLight.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YOUR GOLD',
                          style: AppTextStyles.caption
                              .copyWith(letterSpacing: 2, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('$gold',
                              style: AppTextStyles.display
                                  .copyWith(fontSize: 40, color: const Color(0xFFB98A4B))),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('earned from quests',
                                style: AppTextStyles.bodyMuted.copyWith(fontSize: 13)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.savings_outlined,
                        color: Color(0xFFB98A4B), size: 24),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('SPEND IT ON',
                style: AppTextStyles.caption
                    .copyWith(letterSpacing: 1.8, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Container(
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
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(Icons.ac_unit, size: 20, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(RewardsStore.freezeItemLabel,
                            style: AppTextStyles.title.copyWith(fontSize: 16)),
                        const SizedBox(height: 2),
                        Text('Protects one missed day. You have $freezes.',
                            style: AppTextStyles.bodyMuted.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: (canAfford && !_busy) ? _buy : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canAfford
                          ? AppColors.success
                          : AppColors.surfaceLight,
                      foregroundColor:
                          canAfford ? Colors.white : AppColors.textMuted,
                      minimumSize: const Size(74, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill)),
                    ),
                    child: Text(canAfford ? '${RewardsStore.freezeCost} G' : 'Need ${RewardsStore.freezeCost - gold} more',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                'Gold comes from cleared quests only. Nothing here costs money.',
                style: AppTextStyles.body.copyWith(
                    fontSize: 13.5, color: AppColors.textSecondary),
              ),
            ),
            if (history.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Text('REDEEMED',
                  style: AppTextStyles.caption
                      .copyWith(letterSpacing: 1.8, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (final r in history.take(10))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.item == RewardsStore.freezeItemId
                              ? RewardsStore.freezeItemLabel
                              : r.item,
                          style: AppTextStyles.body.copyWith(fontSize: 14),
                        ),
                      ),
                      Text('-${r.cost} G',
                          style: AppTextStyles.bodyMuted.copyWith(fontSize: 13)),
                      const SizedBox(width: 10),
                      Text('${r.date.day}/${r.date.month}',
                          style: AppTextStyles.caption),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
