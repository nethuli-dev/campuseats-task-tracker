import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class DeviceFeatureScreen extends StatelessWidget {
  const DeviceFeatureScreen({super.key});

  static final Uri _url = Uri.parse('https://flutter.dev');

  Future<void> _openWebsite(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (!await launchUrl(_url)) {
        throw Exception('Unable to open the URL');
      }
    } catch (e) {
      // Failure or cancellation is handled gracefully with feedback.
      messenger.showSnackBar(SnackBar(content: Text('Could not open $_url')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Device Feature')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.open_in_browser, size: 96, color: colors.primary),
                const SizedBox(height: 16),
                Text('Open a website', style: text.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  'Uses url_launcher to open $_url in the device browser.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => _openWebsite(context),
                  icon: const Icon(Icons.launch),
                  label: const Text('Open flutter.dev'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
