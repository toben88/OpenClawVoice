import 'package:flutter/material.dart';
import '../providers/chat_provider.dart';

class StateIndicator extends StatelessWidget {
  final VoiceChatState state;

  const StateIndicator({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, color, icon) = switch (state) {
      VoiceChatState.idle => ('Idle', theme.colorScheme.outline, Icons.mic_none),
      VoiceChatState.recording => ('Recording', Colors.red, Icons.mic),
      VoiceChatState.uploading => ('Uploading', Colors.orange, Icons.cloud_upload),
      VoiceChatState.processing => ('Processing', Colors.blue, Icons.hourglass_top),
      VoiceChatState.ready => ('Ready', Colors.green, Icons.check_circle),
      VoiceChatState.error => ('Error', theme.colorScheme.error, Icons.error_outline),
    };

    final bool showPulse = state == VoiceChatState.recording;
    final bool showSpinner = state == VoiceChatState.uploading || state == VoiceChatState.processing;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showSpinner)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            )
          else if (showPulse)
            _PulsingDot(color: color)
          else
            Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
