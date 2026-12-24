import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/settings_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/sloth_sticker.dart';

/// First-launch walkthrough, drawn from the warm design set (screens 01-03).
///
/// Three pages: welcome, how a quest works, and the home-screen widget.
/// Finishing or skipping calls [SettingsService.markOnboardingSeen] so it
/// only shows once; Settings has an entry that replays it.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await context.read<SettingsService>().markOnboardingSeen();
    if (!mounted) return;
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  void _next() {
    if (_page >= 2) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _WelcomePage(onStart: _next, onSkip: _finish),
                  _StepsPage(
                    title: 'Make your\nfirst quest',
                    subtitle: 'A quest is a habit with targets. Not a to-do list.',
                    steps: const [
                      ('Write the quest', 'Name it, pick a type and a time window. Two taps.'),
                      ('Break it into goals', 'Pushups 15 x 3. Two DSA problems. 3 km.'),
                      ('Clear it daily', 'Tick the goals, the quest closes, the streak grows.'),
                    ],
                    onNext: _next,
                    onSkip: _finish,
                  ),
                  _WidgetPage(onNext: _finish, onSkip: _finish),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  final VoidCallback onStart;
  final VoidCallback onSkip;
  const _WelcomePage({required this.onStart, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: 5,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE0B2), Color(0xFFFFC9A3), Color(0xFFFFF3E0)],
              ),
            ),
            child: const Center(
              child: SlothStickerView(sticker: SlothSticker.cheering, size: 230),
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TRACKME',
                    style: AppTextStyles.caption.copyWith(
                      letterSpacing: 3.2,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    )),
                const SizedBox(height: AppSpacing.sm),
                Text('Turn your day\ninto quests.',
                    style: AppTextStyles.display.copyWith(fontSize: 38, height: 1.08)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Small tasks, streaks and a sloth who notices when you show up.',
                  style: AppTextStyles.body.copyWith(
                      fontSize: 16, color: AppColors.textSecondary, height: 1.45),
                ),
                const Spacer(),
                Row(children: [
                  _Dot(active: true),
                  _Dot(active: false),
                  _Dot(active: false),
                ]),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onStart,
                    child: const Text('Get started'),
                  ),
                ),
                Center(
                  child: TextButton(
                    onPressed: onSkip,
                    child: Text('Skip for now',
                        style: AppTextStyles.body.copyWith(
                            color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StepsPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<(String, String)> steps;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  const _StepsPage({
    required this.title,
    required this.subtitle,
    required this.steps,
    required this.onNext,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onSkip,
              child: Text('SKIP',
                  style: AppTextStyles.caption.copyWith(
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary)),
            ),
          ),
          Text(title,
              style: AppTextStyles.display.copyWith(fontSize: 34, height: 1.12)),
          const SizedBox(height: 6),
          Text(subtitle,
              style: AppTextStyles.body.copyWith(
                  fontSize: 15, color: AppColors.textSecondary)),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < steps.length; i++) ...[
            _NumberedCard(number: i + 1, title: steps[i].$1, body: steps[i].$2),
            const SizedBox(height: AppSpacing.md),
          ],
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: onNext, child: const Text('Next')),
          ),
        ],
      ),
    );
  }
}

class _NumberedCard extends StatelessWidget {
  final int number;
  final String title;
  final String body;
  const _NumberedCard({required this.number, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: const [
          BoxShadow(color: Color(0x1A8A6F4E), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 46,
            child: Text(
              number.toString().padLeft(2, '0'),
              style: AppTextStyles.display.copyWith(
                  fontSize: 30, color: AppColors.purpleMid),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.title.copyWith(fontSize: 17)),
                const SizedBox(height: 4),
                Text(body,
                    style: AppTextStyles.body.copyWith(
                        fontSize: 14.5, color: AppColors.textSecondary, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WidgetPage extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onSkip;
  const _WidgetPage({required this.onNext, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onSkip,
              child: Text('SKIP',
                  style: AppTextStyles.caption.copyWith(
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary)),
            ),
          ),
          Text('Your streak,\non the home screen',
              style: AppTextStyles.display.copyWith(fontSize: 34, height: 1.12)),
          const SizedBox(height: 6),
          Text('Tick a goal without opening the app.',
              style: AppTextStyles.body.copyWith(
                  fontSize: 15, color: AppColors.textSecondary)),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: const [
                BoxShadow(color: Color(0x1A8A6F4E), blurRadius: 14, offset: Offset(0, 5)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.purpleLight.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          size: 16, color: Color(0xFF7A3B12)),
                      const SizedBox(width: 6),
                      Text('30 days',
                          style: AppTextStyles.title.copyWith(
                              fontSize: 15, color: const Color(0xFF4A2A12))),
                      const Spacer(),
                      Text('2x1',
                          style: AppTextStyles.caption
                              .copyWith(color: const Color(0xFF6B4A32))),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('STREAK',
                        style: AppTextStyles.caption.copyWith(letterSpacing: 2.2)),
                    const Spacer(),
                    const SlothStickerView(sticker: SlothSticker.ready, size: 54),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final d in ['M', 'T', 'W', 'T', 'F'])
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                            color: AppColors.success, shape: BoxShape.circle),
                        child: const Icon(Icons.check, size: 16, color: Colors.white),
                      ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.flameOrange.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                          color: AppColors.surfaceLight, shape: BoxShape.circle),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.flameOrange.withValues(alpha: 0.30),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text('Check in today',
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _MiniStep(number: 1, text: 'Long-press your home screen, tap Widgets.'),
          const _MiniStep(number: 2, text: 'Find TrackMe and drop it where you want.'),
          const _MiniStep(number: 3, text: 'Pick a colour for it in Settings.'),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: onNext, child: const Text('Next')),
          ),
        ],
      ),
    );
  }
}

class _MiniStep extends StatelessWidget {
  final int number;
  final String text;
  const _MiniStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: AppColors.success, shape: BoxShape.circle),
            child: Text('$number',
                style: const TextStyle(
                    color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: AppTextStyles.body.copyWith(
                    fontSize: 14.5, color: AppColors.textSecondary, height: 1.35)),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final bool active;
  const _Dot({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: active ? 22 : 8,
      height: 8,
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: active ? AppColors.purpleMid : AppColors.surfaceBorder,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }
}
