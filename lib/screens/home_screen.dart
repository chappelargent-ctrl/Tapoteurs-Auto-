import 'package:flutter/material.dart';
import '../widgets/app_components.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.tapCount,
    required this.sessionTapCount,
    required this.sessionCount,
    required this.sessionTapsLabel,
    required this.sessionsLabel,
    required this.durationLabel,
    required this.durationValue,
    required this.status,
    required this.mode,
    required this.singleLabel,
    required this.multipleLabel,
    required this.canChangeMode,
    required this.modeHint,
    required this.intervalLabel,
    required this.opacityLabel,
    required this.intervalMs,
    required this.opacity,
    required this.onModeChanged,
    required this.onIntervalChanged,
    required this.onOpacityChanged,
    required this.pointEditors,
    required this.tapsLabel,
    required this.tapUnit,
    required this.fastLabel,
    required this.slowLabel,
    required this.startLabel,
    required this.stopLabel,
    required this.isRunning,
    required this.isPaused,
    required this.pauseLabel,
    required this.resumeLabel,
    required this.adLabel,
    required this.instructionsLabel,
    required this.onStartStop,
    required this.onPause,
    required this.onInstructions,
  });

  final int tapCount;
  final int sessionTapCount;
  final int sessionCount;
  final String sessionTapsLabel;
  final String sessionsLabel;
  final String durationLabel;
  final String durationValue;
  final String status;
  final String mode;
  final String singleLabel;
  final String multipleLabel;
  final bool canChangeMode;
  final String modeHint;
  final String intervalLabel;
  final String opacityLabel;
  final double intervalMs;
  final double opacity;
  final ValueChanged<String> onModeChanged;
  final ValueChanged<double> onIntervalChanged;
  final ValueChanged<double> onOpacityChanged;
  final List<Widget> pointEditors;
  final String tapsLabel;
  final String tapUnit;
  final String fastLabel;
  final String slowLabel;
  final String startLabel;
  final String stopLabel;
  final bool isRunning;
  final bool isPaused;
  final String pauseLabel;
  final String resumeLabel;
  final String adLabel;
  final String instructionsLabel;
  final VoidCallback onStartStop;
  final VoidCallback onPause;
  final VoidCallback onInstructions;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          AppHeroCard(tapCount: tapCount, status: status, tapUnit: tapUnit),
          const SizedBox(height: 18),
          Text(modeHint, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          Opacity(
            opacity: canChangeMode ? 1 : .5,
            child: IgnorePointer(
              ignoring: !canChangeMode,
              child: Row(
                children: [
              Expanded(
                child: ModeCard(
                  title: singleLabel,
                  icon: Icons.touch_app_rounded,
                  selected: mode == 'single',
                  onTap: () => onModeChanged('single'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ModeCard(
                  title: multipleLabel,
                  icon: Icons.grid_view_rounded,
                  selected: mode == 'multiple',
                  onTap: () => onModeChanged('multiple'),
                ),
              ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SettingsPanel(
            intervalLabel: intervalLabel,
            opacityLabel: opacityLabel,
            intervalMs: intervalMs,
            opacity: opacity,
            intervalEnabled: canChangeMode,
            fastLabel: fastLabel,
            slowLabel: slowLabel,
            onIntervalChanged: onIntervalChanged,
            onOpacityChanged: onOpacityChanged,
          ),
          const SizedBox(height: 12),
          ...pointEditors,
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: tapsLabel,
                  value: '$tapCount',
                  icon: Icons.ads_click_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: intervalLabel,
                  value: '${intervalMs.round()} ms',
                  icon: Icons.timer_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: sessionTapsLabel,
                  value: '$sessionTapCount',
                  icon: Icons.ads_click_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: sessionsLabel,
                  value: '$sessionCount',
                  icon: Icons.repeat_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: durationLabel,
                  value: durationValue,
                  icon: Icons.timelapse_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: onStartStop,
            icon: Icon(isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded),
            label: Text(isRunning ? stopLabel : startLabel),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(58),
              backgroundColor: isRunning ? const Color(0xFFE34B55) : appBlue,
              foregroundColor: Colors.white,
              textStyle:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          if (isRunning) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onPause,
              icon: Icon(isPaused ? Icons.play_arrow : Icons.pause),
              label: Text(isPaused ? resumeLabel : pauseLabel),
            ),
          ],
          const SizedBox(height: 14),
          AdPlaceholder(label: adLabel),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onInstructions,
            icon: const Icon(Icons.help_outline_rounded),
            label: Text(instructionsLabel),
          ),
        ],
      );
}
