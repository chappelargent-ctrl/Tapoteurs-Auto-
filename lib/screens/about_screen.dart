import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({
    super.key,
    required this.onClearLocalData,
    required this.isRunning,
    required this.translate,
  });

  final VoidCallback onClearLocalData;
  final bool isRunning;
  final String Function(String key) translate;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('AUTO TAPPER 2')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(Icons.privacy_tip_outlined, size: 48),
            const SizedBox(height: 16),
            Text(translate('privacyText')),
            const SizedBox(height: 12),
            Text(translate('privacyAccess')),
            const SizedBox(height: 20),
            FilledButton.tonalIcon(
              onPressed: isRunning ? null : onClearLocalData,
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(translate('clearData')),
            ),
          ],
        ),
      );
}
