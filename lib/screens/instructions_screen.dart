import 'package:flutter/material.dart';

class InstructionsScreen extends StatelessWidget {
  const InstructionsScreen({super.key, required this.translate});

  final String Function(String key) translate;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(translate('instructions'))),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              translate('accessibilityInfo'),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            for (final key in ['step1', 'step2', 'step3', 'step4'])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  translate(key),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
          ],
        ),
      );
}
