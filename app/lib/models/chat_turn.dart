enum TurnStatus { pending, sent, failed }

class ChatTurn {
  final String turnId;
  final String sessionId;
  final String userTranscript;
  final String assistantText;
  final String? assistantAudioUrl;
  final TurnStatus status;
  final DateTime createdAt;

  ChatTurn({
    required this.turnId,
    required this.sessionId,
    required this.userTranscript,
    required this.assistantText,
    this.assistantAudioUrl,
    required this.status,
    required this.createdAt,
  });

  ChatTurn copyWith({
    String? turnId,
    String? sessionId,
    String? userTranscript,
    String? assistantText,
    String? assistantAudioUrl,
    TurnStatus? status,
    DateTime? createdAt,
  }) {
    return ChatTurn(
      turnId: turnId ?? this.turnId,
      sessionId: sessionId ?? this.sessionId,
      userTranscript: userTranscript ?? this.userTranscript,
      assistantText: assistantText ?? this.assistantText,
      assistantAudioUrl: assistantAudioUrl ?? this.assistantAudioUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'turn_id': turnId,
      'session_id': sessionId,
      'user_transcript': userTranscript,
      'assistant_text': assistantText,
      'assistant_audio_url': assistantAudioUrl,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ChatTurn.fromMap(Map<String, dynamic> map) {
    return ChatTurn(
      turnId: map['turn_id'] as String,
      sessionId: map['session_id'] as String,
      userTranscript: map['user_transcript'] as String,
      assistantText: map['assistant_text'] as String,
      assistantAudioUrl: map['assistant_audio_url'] as String?,
      status: TurnStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TurnStatus.sent,
      ),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  factory ChatTurn.fromApiResponse(
    Map<String, dynamic> json,
    String sessionId,
  ) {
    return ChatTurn(
      turnId: json['turn_id'] as String,
      sessionId: sessionId,
      userTranscript: json['transcript'] as String? ?? '',
      assistantText: json['assistant_text'] as String? ?? '',
      assistantAudioUrl: json['assistant_audio_url'] as String?,
      status: TurnStatus.sent,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }
}
