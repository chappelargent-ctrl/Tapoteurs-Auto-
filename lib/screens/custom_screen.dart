import 'package:flutter/material.dart';

class CustomScreen extends StatelessWidget {
  const CustomScreen({
    super.key,
    required this.title,
    required this.pointEditors,
    required this.canAdd,
    required this.addPointLabel,
    required this.onAddPoint,
  });

  final String title;
  final List<Widget> pointEditors;
  final bool canAdd;
  final String addPointLabel;
  final VoidCallback onAddPoint;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          ...pointEditors,
          if (canAdd)
            FilledButton.tonalIcon(
              onPressed: onAddPoint,
              icon: const Icon(Icons.add),
              label: Text(addPointLabel),
            ),
        ],
      );
}
