import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../models/chat_turn.dart';

class ChatBubble extends StatefulWidget {
  final ChatTurn turn;
  final VoidCallback? onRetry;

  const ChatBubble({super.key, required this.turn, this.onRetry});

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {
  AudioPlayer? _player;
  PlayerState? _playerState;

  bool get _hasAudio => widget.turn.assistantAudioUrl != null;

  @override
  void initState() {
    super.initState();
    if (_hasAudio) _initPlayer();
  }

  @override
  void didUpdateWidget(ChatBubble old) {
    super.didUpdateWidget(old);
    if (widget.turn.assistantAudioUrl != old.turn.assistantAudioUrl) {
      _player?.dispose();
      _player = null;
      if (_hasAudio) _initPlayer();
    }
  }

  void _initPlayer() {
    _player = AudioPlayer();
    _player!.playerStateStream.listen((s) {
      if (mounted) setState(() => _playerState = s);
    });
    _player!.setUrl(widget.turn.assistantAudioUrl!).catchError((_) {});
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _togglePlayback() async {
    if (_player == null) return;
    final ps = _playerState;
    if (ps == null) return;

    if (ps.playing) {
      await _player!.pause();
    } else {
      if (ps.processingState == ProcessingState.completed) {
        await _player!.seek(Duration.zero);
      }
      await _player!.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool failed = widget.turn.status == TurnStatus.failed;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // User bubble
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: failed
                    ? theme.colorScheme.errorContainer
                    : theme.colorScheme.primary,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(4),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (failed)
                        Icon(
                          Icons.error_outline,
                          size: 14,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      if (failed) const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          widget.turn.userTranscript.isNotEmpty
                              ? widget.turn.userTranscript
                              : '[Voice message]',
                          style: TextStyle(
                            color: failed
                                ? theme.colorScheme.onErrorContainer
                                : theme.colorScheme.onPrimary,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (failed && widget.onRetry != null) ...[
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: widget.onRetry,
                      child: Text(
                        'Tap to retry',
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                          fontSize: 12,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Assistant bubble
          if (widget.turn.assistantText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.75,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.turn.assistantText,
                      style: TextStyle(
                        color: theme.colorScheme.onSecondaryContainer,
                        fontSize: 15,
                      ),
                    ),
                    if (_hasAudio) ...[
                      const SizedBox(height: 8),
                      _AudioPlaybackBar(
                        player: _player,
                        playerState: _playerState,
                        onToggle: _togglePlayback,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],

          // Timestamp
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 2, right: 4),
              child: Text(
                _formatTime(widget.turn.createdAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _AudioPlaybackBar extends StatelessWidget {
  final AudioPlayer? player;
  final PlayerState? playerState;
  final VoidCallback onToggle;
  final Color color;

  const _AudioPlaybackBar({
    required this.player,
    required this.playerState,
    required this.onToggle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final ps = playerState;
    final bool loading = ps == null ||
        ps.processingState == ProcessingState.loading ||
        ps.processingState == ProcessingState.buffering;
    final bool playing = ps?.playing ?? false;
    final bool completed = ps?.processingState == ProcessingState.completed;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 32,
          height: 32,
          child: loading
              ? Padding(
                  padding: const EdgeInsets.all(6),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(color.withOpacity(0.7)),
                  ),
                )
              : IconButton(
                  padding: EdgeInsets.zero,
                  iconSize: 22,
                  icon: Icon(
                    playing
                        ? Icons.pause_circle_filled
                        : completed
                            ? Icons.replay_circle_filled
                            : Icons.play_circle_filled,
                    color: color,
                  ),
                  onPressed: onToggle,
                ),
        ),
        const SizedBox(width: 4),
        StreamBuilder<Duration>(
          stream: player?.positionStream,
          builder: (ctx, snap) {
            final pos = snap.data ?? Duration.zero;
            return StreamBuilder<Duration?>(
              stream: player?.durationStream,
              builder: (ctx2, snap2) {
                final dur = snap2.data;
                if (dur == null || dur == Duration.zero) {
                  return Text(
                    _fmt(pos),
                    style:
                        TextStyle(fontSize: 12, color: color.withOpacity(0.7)),
                  );
                }
                return Text(
                  '${_fmt(pos)} / ${_fmt(dur)}',
                  style:
                      TextStyle(fontSize: 12, color: color.withOpacity(0.7)),
                );
              },
            );
          },
        ),
      ],
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
