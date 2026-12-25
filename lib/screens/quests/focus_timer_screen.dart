import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/focus_log_service.dart';
import '../../services/quest_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/quest_ui.dart';
import '../../widgets/sloth_sticker.dart';

/// Pomodoro-style focus timer for a quest, in the three states the design
/// asks for (20-22): a start, a middle and an end. Minutes spent are added to
/// the quest's focus total when the session ends or is stopped early, and the
/// same session is recorded in the focus log so the totals shown afterwards
/// are real.
class FocusTimerScreen extends StatefulWidget {
  final String questId;
  const FocusTimerScreen({super.key, required this.questId});

  @override
  State<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends State<FocusTimerScreen> {
  static const _presets = [15, 25, 45];
  int _minutes = 25;
  int _remaining = 25 * 60;
  Timer? _timer;
  bool _finished = false;
  int _loggedMinutes = 0;

  bool get _running => _timer != null;
  int get _elapsedMinutes => ((_minutes * 60 - _remaining) / 60).floor();

  void _start() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _complete();
      } else {
        setState(() => _remaining--);
      }
    });
    setState(() {});
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _timer = null);
  }

  Future<void> _complete() async {
    _timer?.cancel();
    _timer = null;
    await _log(_minutes);
    if (mounted) {
      setState(() {
        _remaining = 0;
        _loggedMinutes = _minutes;
        _finished = true;
      });
    }
  }

  Future<void> _stopEarly() async {
    final minutes = _elapsedMinutes;
    _pause();
    if (minutes > 0) {
      await _log(minutes);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _log(int minutes) async {
    await context.read<QuestService>().logFocusMinutes(widget.questId, minutes);
    await FocusLogService.instance.logSession(widget.questId, minutes);
  }

  void _anotherSession() {
    setState(() {
      _finished = false;
      _remaining = _minutes * 60;
      _loggedMinutes = 0;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quest = context.watch<QuestService>().questById(widget.questId);
    final total = _minutes * 60;
    final progress = total == 0 ? 0.0 : 1 - _remaining / total;
    final mm = (_remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (_remaining % 60).toString().padLeft(2, '0');
    final focusLog = FocusLogService.instance;
    final sessionsToday = focusLog.sessionsToday(widget.questId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Focus'),
        actions: [
          if (quest != null)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: Center(
                child: Text(
                  '${quest.focusMinutes} MIN TOTAL',
                  style: AppTextStyles.caption.copyWith(
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.sm),
              if (quest != null)
                Text(
                  quest.title.toUpperCase(),
                  style: AppTextStyles.caption.copyWith(
                    letterSpacing: 2,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              SlothStickerView(
                sticker:
                    _finished ? SlothSticker.cheering : SlothSticker.focused,
                size: 110,
              ),
              const SizedBox(height: AppSpacing.md),
              ProgressRing(
                progress: _finished ? 1 : progress,
                size: 220,
                stroke: 14,
                color: _finished ? AppColors.success : AppColors.flameOrange,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_finished ? '$_loggedMinutes' : '$mm:$ss',
                      style: AppTextStyles.display.copyWith(fontSize: 48)),
                  Text(
                    _finished
                        ? 'MINUTES LOGGED'
                        : (_running
                            ? 'LEFT · $_minutes MIN SESSION'
                            : '$_minutes MIN SESSION'),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMuted,
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_finished)
                _DoneStats(
                  minutes: _loggedMinutes,
                  sessionsToday: sessionsToday,
                  minToday: focusLog.minutesToday(),
                  minThisWeek: focusLog.minutesThisWeek(),
                  questTotal: quest?.focusMinutes ?? 0,
                )
              else if (_running)
                _RunningCard(
                  sessionsToday: sessionsToday,
                  progress: progress,
                  minutes: _minutes,
                )
              else
                Wrap(
                  spacing: 8,
                  children: [
                    for (final m in _presets)
                      ChoiceChip(
                        label: Text('$m min'),
                        selected: _minutes == m,
                        onSelected: (_) => setState(() {
                          _minutes = m;
                          _remaining = m * 60;
                        }),
                      ),
                  ],
                ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _finished
                    ? 'Take five. The quest is still open until you tick the goals.'
                    : (_running
                        ? 'Your sloth is studying too. No notifications until this ends.'
                        : 'Pick a length, then start. Minutes are logged to this quest.'),
                textAlign: TextAlign.center,
                style: AppTextStyles.caption,
              ),
              const Spacer(),
              if (_finished)
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                      child: const Text('Back to quest'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _anotherSession,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.flameOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                      child: const Text('Another session'),
                    ),
                  ),
                ])
              else if (_running)
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pause,
                      icon: const Icon(Icons.pause, size: 18),
                      label: const Text('Pause'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _stopEarly,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.flameOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                      child: const Text('Finish early'),
                    ),
                  ),
                ])
              else
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _start,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Start focus'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.flameOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    ),
                  ),
                ]),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class _RunningCard extends StatelessWidget {
  final int sessionsToday;
  final double progress;
  final int minutes;

  const _RunningCard({
    required this.sessionsToday,
    required this.progress,
    required this.minutes,
  });

  @override
  Widget build(BuildContext context) {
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
            children: [
              Expanded(
                child: Text(
                  sessionsToday == 0
                      ? 'First session today'
                      : 'Session ${sessionsToday + 1} today',
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text('$minutes MIN',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  )),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.surfaceBorder,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.flameOrange),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoneStats extends StatelessWidget {
  final int minutes;
  final int sessionsToday;
  final int minToday;
  final int minThisWeek;
  final int questTotal;

  const _DoneStats({
    required this.minutes,
    required this.sessionsToday,
    required this.minToday,
    required this.minThisWeek,
    required this.questTotal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _Stat(value: '$minToday', label: 'MIN TODAY'),
              _divider(),
              _Stat(value: '$minThisWeek', label: 'MIN THIS WEEK'),
              _divider(),
              _Stat(value: '$questTotal', label: 'THIS QUEST'),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            sessionsToday == 1
                ? '1 session today'
                : '$sessionsToday sessions today',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 34, color: AppColors.surfaceBorder);
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style: AppTextStyles.headline.copyWith(fontSize: 20)),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontSize: 9,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w800,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
