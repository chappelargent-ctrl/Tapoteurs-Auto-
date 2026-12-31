import 'package:flutter/material.dart';

const Color appBlue = Color(0xFF1687F8);

class AppHeroCard extends StatelessWidget {
  const AppHeroCard({
    super.key,
    required this.tapCount,
    required this.status,
    required this.tapUnit,
  });

  final int tapCount;
  final String status;
  final String tapUnit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1687F8), Color(0xFF55B4FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: appBlue.withValues(alpha: .18),
            blurRadius: 22, offset: const Offset(0, 10)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .20),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.touch_app_rounded,
              color: Colors.white, size: 38),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AUTO TAPPER',
                  style: TextStyle(color: Colors.white,
                    fontSize: 19, fontWeight: FontWeight.w900)),
                const SizedBox(height: 5),
                Text(status,
                  style: TextStyle(color: Colors.white.withValues(alpha: .95),
                    fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          Column(
            children: [
              Text('$tapCount',
                style: const TextStyle(color: Colors.white,
                  fontSize: 22, fontWeight: FontWeight.w900)),
              Text(tapUnit,
                style: TextStyle(color: Colors.white, fontSize: 10,
                  fontWeight: FontWeight.w700, letterSpacing: 1)),
            ],
          ),
        ],
      ),
    );
  }
}

class ModeCard extends StatelessWidget {
  const ModeCard({
    super.key,
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? appBlue : scheme.outlineVariant,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 30, color: selected ? appBlue : const Color(0xFF7890A8)),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700,
                color: selected ? scheme.onPrimaryContainer : scheme.onSurface)),
          ],
        ),
      ),
    );
  }
}

class SettingsPanel extends StatelessWidget {
  const SettingsPanel({
    super.key,
    required this.intervalLabel,
    required this.opacityLabel,
    required this.intervalMs,
    required this.opacity,
    required this.intervalEnabled,
    required this.fastLabel,
    required this.slowLabel,
    required this.onIntervalChanged,
    required this.onOpacityChanged,
  });

  final String intervalLabel;
  final String opacityLabel;
  final double intervalMs;
  final double opacity;
  final bool intervalEnabled;
  final String fastLabel;
  final String slowLabel;
  final ValueChanged<double> onIntervalChanged;
  final ValueChanged<double> onOpacityChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(intervalLabel, style: TextStyle(
            fontSize: 16, fontWeight: FontWeight.w800, color: scheme.onSurface)),
          Slider(
            value: intervalMs,
            min: 50,
            max: 2000,
            divisions: 39,
            label: '${intervalMs.round()} ms',
            onChanged: intervalEnabled ? onIntervalChanged : null,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(fastLabel, style: const TextStyle(color: Colors.blueGrey)),
              Text('${intervalMs.round()} ms',
                style: const TextStyle(color: appBlue, fontWeight: FontWeight.w800)),
              Text(slowLabel, style: const TextStyle(color: Colors.blueGrey)),
            ],
          ),
          const SizedBox(height: 14),
          Text(opacityLabel, style: TextStyle(
            fontSize: 16, fontWeight: FontWeight.w800, color: scheme.onSurface)),
          Slider(
            value: opacity,
            min: .15,
            max: 1,
            divisions: 17,
            label: '${(opacity * 100).round()}%',
            onChanged: onOpacityChanged,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Text('${(opacity * 100).round()}%',
              style: const TextStyle(color: appBlue, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, color: appBlue, size: 25),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
              const SizedBox(height: 3),
              Text(value, style: TextStyle(
                fontWeight: FontWeight.w900, fontSize: 16, color: scheme.onSurface)),
            ],
          )),
        ],
      ),
    );
  }
}

class AdPlaceholder extends StatelessWidget {
  const AdPlaceholder({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 62,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.campaign_outlined, color: scheme.onSurfaceVariant, size: 19),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(
            color: scheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
