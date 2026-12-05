import 'package:flutter/material.dart';

import '../app_info.dart';
import '../widgets/app_title.dart';

class FirstLaunchScreen extends StatelessWidget {
  final VoidCallback onCreateCharacter;
  final VoidCallback onUseSamples;
  final VoidCallback? onQuickCreateCharacter;

  const FirstLaunchScreen({
    super.key,
    required this.onCreateCharacter,
    required this.onUseSamples,
    this.onQuickCreateCharacter,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const WhetstoneAppTitle()),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        'assets/brand/soulsmith-logo.jpg',
                        width: 88,
                        height: 88,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Your characters, ready for play',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Build your own character, or explore Soulsmith with a '
                    'few ready-made adventurers first.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    key: const ValueKey('first-launch-create-character'),
                    onPressed: onCreateCharacter,
                    icon: const Icon(Icons.add),
                    label: const Text('Create My Character'),
                  ),
                  const SizedBox(height: 12),
                  if (onQuickCreateCharacter != null) ...[
                    OutlinedButton.icon(
                      key: const ValueKey('first-launch-quick-create'),
                      onPressed: onQuickCreateCharacter,
                      icon: const Icon(Icons.bolt),
                      label: const Text('Quick Create'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    key: const ValueKey('first-launch-use-samples'),
                    onPressed: onUseSamples,
                    icon: const Icon(Icons.auto_stories_outlined),
                    label: const Text('Explore Sample Characters'),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Your character data stays on this device unless you '
                    'choose to export it.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    appBuildLabel,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
