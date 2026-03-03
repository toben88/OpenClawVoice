import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _urlCtrl;
  bool _urlEditing = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider).value;
    _urlCtrl = TextEditingController(text: settings?.backendUrl ?? 'http://localhost:8080');
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveUrl() async {
    final url = _urlCtrl.text.trim();
    if (url.isNotEmpty) {
      await ref.read(settingsProvider.notifier).setBackendUrl(url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backend URL saved')),
        );
      }
    }
    setState(() => _urlEditing = false);
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear History'),
        content: const Text('Are you sure you want to delete all chat history? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(chatProvider.notifier).clearHistory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chat history cleared')),
        );
      }
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Sign out and remove your token?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authStateProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Voice Settings section
          _SectionHeader(title: 'Voice'),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: settings.when(
                loading: () => const ListTile(title: Text('Loading...')),
                error: (e, _) => ListTile(title: Text('Error: $e')),
                data: (s) => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reply Voice'),
                  subtitle: const Text('Request audio responses from the assistant'),
                  value: s.replyVoice,
                  onChanged: (val) =>
                      ref.read(settingsProvider.notifier).setReplyVoice(val),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Backend section
          _SectionHeader(title: 'Backend'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Backend URL', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _urlCtrl,
                          enabled: _urlEditing,
                          decoration: InputDecoration(
                            hintText: 'http://localhost:8080',
                            border: const OutlineInputBorder(),
                            isDense: true,
                            filled: !_urlEditing,
                            fillColor: _urlEditing
                                ? null
                                : theme.colorScheme.surfaceVariant.withOpacity(0.5),
                          ),
                          keyboardType: TextInputType.url,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_urlEditing)
                        IconButton.filled(
                          onPressed: _saveUrl,
                          icon: const Icon(Icons.check),
                          tooltip: 'Save',
                        )
                      else
                        IconButton.filledTonal(
                          onPressed: () => setState(() => _urlEditing = true),
                          icon: const Icon(Icons.edit),
                          tooltip: 'Edit',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Data section
          _SectionHeader(title: 'Data'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Clear Chat History'),
                  subtitle: const Text('Remove all conversation history'),
                  onTap: _clearHistory,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Account section
          _SectionHeader(title: 'Account'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.logout,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    'Sign Out',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  subtitle: const Text('Remove your token and sign out'),
                  onTap: _logout,
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
          Center(
            child: Text(
              'OpenClaw Voice v1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
