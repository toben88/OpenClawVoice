import 'dart:async';
import 'package:flutter/material.dart';
import '../providers/chat_provider.dart';

class RecordButton extends StatefulWidget {
  final VoiceChatState state;
  final VoidCallback onStartRecording;
  final VoidCallback onStopRecording;

  const RecordButton({
    super.key,
    required this.state,
    required this.onStartRecording,
    required this.onStopRecording,
  });

  @override
  State<RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<RecordButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  Timer? _webSimTimer;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void didUpdateWidget(RecordButton old) {
    super.didUpdateWidget(old);
    if (widget.state == VoiceChatState.recording) {
      _pulseCtrl.repeat(reverse: true);
    } else {
      _pulseCtrl.stop();
      _pulseCtrl.reset();
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _webSimTimer?.cancel();
    super.dispose();
  }

  bool get _isActive =>
      widget.state == VoiceChatState.idle ||
      widget.state == VoiceChatState.ready ||
      widget.state == VoiceChatState.error;

  bool get _isRecording => widget.state == VoiceChatState.recording;

  void _handleTap() {
    if (_isRecording) {
      _webSimTimer?.cancel();
      widget.onStopRecording();
    } else if (_isActive) {
      widget.onStartRecording();
      // Simulate 3-second recording on web
      _webSimTimer = Timer(const Duration(seconds: 3), () {
        if (mounted && widget.state == VoiceChatState.recording) {
          widget.onStopRecording();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool busy = widget.state == VoiceChatState.uploading ||
        widget.state == VoiceChatState.processing;

    Color bgColor;
    Color iconColor;
    IconData icon;

    if (_isRecording) {
      bgColor = Colors.red;
      iconColor = Colors.white;
      icon = Icons.stop;
    } else if (busy) {
      bgColor = theme.colorScheme.surfaceVariant;
      iconColor = theme.colorScheme.onSurfaceVariant;
      icon = Icons.mic;
    } else {
      bgColor = theme.colorScheme.primary;
      iconColor = theme.colorScheme.onPrimary;
      icon = Icons.mic;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScaleTransition(
          scale: _isRecording ? _pulseAnim : const AlwaysStoppedAnimation(1.0),
          child: GestureDetector(
            onTap: busy ? null : _handleTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: bgColor.withOpacity(0.4),
                    blurRadius: _isRecording ? 24 : 12,
                    spreadRadius: _isRecording ? 4 : 0,
                  ),
                ],
              ),
              child: busy
                  ? Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(iconColor),
                        strokeWidth: 3,
                      ),
                    )
                  : Icon(icon, size: 44, color: iconColor),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _isRecording
              ? 'Tap to stop'
              : busy
                  ? 'Please wait...'
                  : 'Tap to record',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
