import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/chat_turn.dart';
import '../providers/chat_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/record_button.dart';
import '../widgets/state_indicator.dart';
import 'settings_screen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatAsync = ref.watch(chatProvider);
    final theme = Theme.of(context);

    ref.listen<AsyncValue<ChatState>>(chatProvider, (prev, next) {
      final prevCount = prev?.value?.turns.length ?? 0;
      final nextCount = next.value?.turns.length ?? 0;
      if (nextCount > prevCount) {
        _scrollToBottom();
      }

      // Show error snackbar
      final prevState = prev?.value?.voiceState;
      final nextState = next.value?.voiceState;
      if (nextState == VoiceChatState.error && prevState != VoiceChatState.error) {
        final error = next.value?.errorMessage ?? 'An error occurred';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: theme.colorScheme.error,
            action: next.value?.isRetryable == true
                ? SnackBarAction(
                    label: 'Retry',
                    textColor: theme.colorScheme.onError,
                    onPressed: () =>
                        ref.read(chatProvider.notifier).retryLastFailed(),
                  )
                : null,
          ),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('OpenClaw Voice'),
        centerTitle: true,
        actions: [
          chatAsync.when(
            data: (state) => StateIndicator(state: state.voiceState),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: chatAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline,
                    size: 48, color: theme.colorScheme.error),
                const SizedBox(height: 16),
                Text('Failed to load: $e',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error)),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => ref.invalidate(chatProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (state) => _ChatBody(
          state: state,
          scrollCtrl: _scrollCtrl,
          onStartRecording: () =>
              ref.read(chatProvider.notifier).startRecording(),
          onStopRecording: () =>
              ref.read(chatProvider.notifier).stopRecordingAndSend(),
          onRetry: () => ref.read(chatProvider.notifier).retryLastFailed(),
          onDismissError: () =>
              ref.read(chatProvider.notifier).dismissError(),
        ),
      ),
    );
  }
}

class _ChatBody extends StatelessWidget {
  final ChatState state;
  final ScrollController scrollCtrl;
  final VoidCallback onStartRecording;
  final VoidCallback onStopRecording;
  final VoidCallback onRetry;
  final VoidCallback onDismissError;

  const _ChatBody({
    required this.state,
    required this.scrollCtrl,
    required this.onStartRecording,
    required this.onStopRecording,
    required this.onRetry,
    required this.onDismissError,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final turns = state.turns;

    return Column(
      children: [
        // Chat history
        Expanded(
          child: turns.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 64,
                        color: theme.colorScheme.outline.withOpacity(0.4),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No messages yet',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap the button below to start talking',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  itemCount: turns.length,
                  itemBuilder: (ctx, i) {
                    final turn = turns[i];
                    return ChatBubble(
                      key: ValueKey(turn.turnId),
                      turn: turn,
                      onRetry: turn.status == TurnStatus.failed ? onRetry : null,
                    );
                  },
                ),
        ),

        // Divider
        const Divider(height: 1),

        // Recording panel
        Container(
          color: theme.colorScheme.surface,
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Center(
            child: RecordButton(
              state: state.voiceState,
              onStartRecording: onStartRecording,
              onStopRecording: onStopRecording,
            ),
          ),
        ),
      ],
    );
  }
}
