import 'package:flutter/material.dart';
import '../models/tap_configuration.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.darkMode,
    required this.isRunning,
    required this.darkModeLabel,
    required this.profile,
    required this.profileLabel,
    required this.profileNames,
    required this.onProfileChanged,
    required this.repetitions,
    required this.durationSeconds,
    required this.sequencePauseMs,
    required this.repetitionsLabel,
    required this.durationLabel,
    required this.sequencePauseLabel,
    required this.repetitionsHint,
    required this.durationHint,
    required this.sequencePauseHint,
    required this.onRepetitionsChanged,
    required this.onDurationChanged,
    required this.onSequencePauseChanged,
    required this.accessibilityLabel,
    required this.accessibilityInfo,
    required this.overlayControlsLabel,
    required this.overlayControlsInfo,
    required this.showFloatingControlsLabel,
    required this.hideFloatingControlsLabel,
    required this.overlayVisible,
    required this.notificationsLabel,
    required this.notificationsInfo,
    required this.notificationsState,
    required this.resetCounterLabel,
    required this.privacyLabel,
    required this.onAccessibilitySettings,
    required this.onOverlayControls,
    required this.onNotificationSettings,
    required this.onResetCounter,
    required this.onPrivacy,
    required this.onThemeChanged,
  });

  final bool darkMode;
  final bool isRunning;
  final String darkModeLabel;
  final TapProfile profile;
  final String profileLabel;
  final Map<TapProfile, String> profileNames;
  final ValueChanged<TapProfile> onProfileChanged;
  final int repetitions;
  final int durationSeconds;
  final int sequencePauseMs;
  final String repetitionsLabel;
  final String durationLabel;
  final String sequencePauseLabel;
  final String repetitionsHint;
  final String durationHint;
  final String sequencePauseHint;
  final ValueChanged<int> onRepetitionsChanged;
  final ValueChanged<int> onDurationChanged;
  final ValueChanged<int> onSequencePauseChanged;
  final String accessibilityLabel;
  final String accessibilityInfo;
  final String overlayControlsLabel;
  final String overlayControlsInfo;
  final String showFloatingControlsLabel;
  final String hideFloatingControlsLabel;
  final bool overlayVisible;
  final String notificationsLabel;
  final String notificationsInfo;
  final String notificationsState;
  final String resetCounterLabel;
  final String privacyLabel;
  final VoidCallback onAccessibilitySettings;
  final VoidCallback onOverlayControls;
  final VoidCallback onNotificationSettings;
  final VoidCallback onResetCounter;
  final VoidCallback onPrivacy;
  final ValueChanged<bool> onThemeChanged;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ListTile(
            leading: const Icon(Icons.accessibility_new_rounded),
            title: Text(accessibilityLabel),
            subtitle: Text(accessibilityInfo),
            onTap: onAccessibilitySettings,
          ),
          ListTile(
            leading: const Icon(Icons.open_in_new_rounded),
            title: Text(overlayControlsLabel),
            subtitle: Text(overlayControlsInfo),
            trailing: TextButton(
              onPressed: onOverlayControls,
              child: Text(
                overlayVisible
                    ? hideFloatingControlsLabel
                    : showFloatingControlsLabel,
              ),
            ),
            ),
            ListTile(
              leading: const Icon(Icons.notifications_active_outlined),
              title: Text(notificationsLabel),
              subtitle: Text('$notificationsInfo\n$notificationsState'),
              onTap: onNotificationSettings,
            ),
          _numberSetting(
            label: repetitionsLabel,
            value: repetitions,
            hint: repetitionsHint,
            onChanged: onRepetitionsChanged,
            enabled: !isRunning,
          ),
          _numberSetting(
            label: durationLabel,
            value: durationSeconds,
            hint: durationHint,
            onChanged: onDurationChanged,
            enabled: !isRunning,
          ),
          _numberSetting(
            label: sequencePauseLabel,
            value: sequencePauseMs,
            hint: sequencePauseHint,
            onChanged: onSequencePauseChanged,
            enabled: !isRunning,
          ),
          SwitchListTile(
            value: darkMode,
            title: Text(darkModeLabel),
            onChanged: onThemeChanged,
          ),
          ListTile(
            title: Text(profileLabel),
            trailing: DropdownButton<TapProfile>(
              value: profile,
              onChanged: isRunning
                  ? null
                  : (value) {
                if (value != null) onProfileChanged(value);
              },
              items: TapProfile.values
                  .map((value) => DropdownMenuItem(
                        value: value,
                        child: Text(profileNames[value]!),
                      ))
                  .toList(),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: Text(resetCounterLabel),
            onTap: onResetCounter,
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(privacyLabel),
            onTap: onPrivacy,
          ),
        ],
      );

  Widget _numberSetting({
    required String label,
    required int value,
    required String hint,
    required ValueChanged<int> onChanged,
    required bool enabled,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: TextFormField(
          key: ValueKey('$label-$value'),
          initialValue: '$value',
          enabled: enabled,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: label, helperText: hint),
          onFieldSubmitted: (text) {
            final parsed = int.tryParse(text);
            if (parsed != null) onChanged(parsed);
          },
        ),
      );
}
