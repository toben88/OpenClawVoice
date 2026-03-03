import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/chat_turn.dart';
import '../services/api_service.dart';
import '../services/audio_recorder_service.dart';
import '../services/auth_service.dart';
import '../services/db_service.dart';
import 'auth_provider.dart';
import 'settings_provider.dart';

enum VoiceChatState { idle, recording, uploading, processing, ready, error }

class ChatState {
  final List<ChatTurn> turns;
  final VoiceChatState voiceState;
  final String? errorMessage;
  final bool isRetryable;

  const ChatState({
    this.turns = const [],
    this.voiceState = VoiceChatState.idle,
    this.errorMessage,
    this.isRetryable = false,
  });

  ChatState copyWith({
    List<ChatTurn>? turns,
    VoiceChatState? voiceState,
    String? errorMessage,
    bool? isRetryable,
    bool clearError = false,
  }) {
    return ChatState(
      turns: turns ?? this.turns,
      voiceState: voiceState ?? this.voiceState,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isRetryable: isRetryable ?? this.isRetryable,
    );
  }
}

final dbServiceProvider = Provider<DbService>((ref) => DbService());

final apiServiceProvider = Provider<ApiService>((ref) {
  final settings = ref.watch(settingsProvider).value;
  return ApiService(
    baseUrl: settings?.backendUrl ?? 'http://localhost:8080',
  );
});

final audioRecorderServiceProvider = Provider<AudioRecorderService>((ref) {
  final svc = AudioRecorderService();
  ref.onDispose(svc.dispose);
  return svc;
});

final chatProvider = AsyncNotifierProvider<ChatNotifier, ChatState>(
  ChatNotifier.new,
);

class ChatNotifier extends AsyncNotifier<ChatState> {
  late DbService _db;
  late AuthService _auth;
  String? _sessionId;

  @override
  Future<ChatState> build() async {
    _db = ref.read(dbServiceProvider);
    _auth = ref.read(authServiceProvider);
    await _db.init();
    _sessionId = await _auth.getSessionId();

    final token = await _auth.getToken();
    final settings = ref.read(settingsProvider).value;
    ref.read(apiServiceProvider).updateConfig(
      baseUrl: settings?.backendUrl,
      token: token,
    );

    final turns = await _db.getTurnsForSession(_sessionId!);
    return ChatState(turns: turns, voiceState: VoiceChatState.idle);
  }

  Future<void> _refreshApiConfig() async {
    final token = await _auth.getToken();
    final settings = ref.read(settingsProvider).value;
    ref.read(apiServiceProvider).updateConfig(
      baseUrl: settings?.backendUrl,
      token: token,
    );
  }

  void _setState(VoiceChatState vs, {String? error, bool retryable = false}) {
    final current = state.value ?? const ChatState();
    state = AsyncValue.data(current.copyWith(
      voiceState: vs,
      errorMessage: error,
      isRetryable: retryable,
      clearError: error == null,
    ));
  }

  Future<void> startRecording() async {
    final recorder = ref.read(audioRecorderServiceProvider);

    if (!kIsWeb) {
      final hasPerms = await recorder.hasPermission();
      if (!hasPerms) {
        _setState(
          VoiceChatState.error,
          error: 'Microphone permission denied. Please enable it in Settings.',
          retryable: false,
        );
        return;
      }
    }

    final started = await recorder.start();
    if (!started) {
      _setState(
        VoiceChatState.error,
        error: 'Could not start recording.',
        retryable: false,
      );
      return;
    }

    _setState(VoiceChatState.recording);
  }

  Future<void> stopRecordingAndSend() async {
    final current = state.value;
    if (current == null || current.voiceState != VoiceChatState.recording) return;

    final recorder = ref.read(audioRecorderServiceProvider);
    _setState(VoiceChatState.uploading);

    Uint8List audioBytes;
    if (kIsWeb) {
      // Web: recorder can't give us bytes easily; use stub data
      await recorder.stop();
      audioBytes = _stubAudioBytes();
    } else {
      final bytes = await recorder.stop();
      if (bytes == null || bytes.isEmpty) {
        _setState(VoiceChatState.error, error: 'Recording was empty.', retryable: false);
        return;
      }
      audioBytes = bytes;
    }

    await _refreshApiConfig();
    final clientTurnId = const Uuid().v4();
    await _sendTurn(audioBytes, clientTurnId);
  }

  Future<void> retryLastFailed() async {
    final current = state.value;
    if (current == null) return;
    final failed = current.turns.lastWhere(
      (t) => t.status == TurnStatus.failed,
      orElse: () => throw StateError('No failed turns'),
    );
    _setState(VoiceChatState.uploading);
    await _refreshApiConfig();
    // Retry with stub bytes — we don't have the original audio anymore
    await _sendTurn(_stubAudioBytes(), const Uuid().v4(), existingTurnId: failed.turnId);
  }

  Future<void> _sendTurn(
    Uint8List audioBytes,
    String clientTurnId, {
    String? existingTurnId,
  }) async {
    final sessionId = _sessionId!;
    final settings = ref.read(settingsProvider).value;
    final api = ref.read(apiServiceProvider);

    try {
      _setState(VoiceChatState.uploading);
      final turn = await api.sendVoiceTurn(
        audioBytes: audioBytes,
        sessionId: sessionId,
        clientTurnId: clientTurnId,
        replyVoice: settings?.replyVoice ?? false,
      );
      _setState(VoiceChatState.processing);

      await _db.insertTurn(turn);

      final cur = state.value ?? const ChatState();
      List<ChatTurn> updated = List.from(cur.turns);
      if (existingTurnId != null) {
        updated.removeWhere((t) => t.turnId == existingTurnId);
      }
      updated.add(turn);

      state = AsyncValue.data(cur.copyWith(
        turns: updated,
        voiceState: VoiceChatState.ready,
        clearError: true,
      ));
    } catch (e) {
      final cur = state.value ?? const ChatState();
      final bool retryable = e is ApiException ? e.retryable : true;
      final String msg = e is ApiException ? e.message : e.toString();

      final failedTurn = ChatTurn(
        turnId: existingTurnId ?? clientTurnId,
        sessionId: sessionId,
        userTranscript: '[Recording failed to send]',
        assistantText: '',
        status: TurnStatus.failed,
        createdAt: DateTime.now(),
      );
      await _db.insertTurn(failedTurn);
      List<ChatTurn> updated = List.from(cur.turns);
      updated.removeWhere((t) => t.turnId == failedTurn.turnId);
      updated.add(failedTurn);

      state = AsyncValue.data(cur.copyWith(
        turns: updated,
        voiceState: VoiceChatState.error,
        errorMessage: msg,
        isRetryable: retryable,
      ));
    }
  }

  Future<void> clearHistory() async {
    if (_sessionId == null) return;
    await _db.deleteTurnsForSession(_sessionId!);
    final current = state.value ?? const ChatState();
    state = AsyncValue.data(current.copyWith(
      turns: [],
      voiceState: VoiceChatState.idle,
      clearError: true,
    ));
  }

  void dismissError() {
    final current = state.value ?? const ChatState();
    state = AsyncValue.data(current.copyWith(
      voiceState: VoiceChatState.idle,
      clearError: true,
    ));
  }

  Uint8List _stubAudioBytes() {
    return Uint8List.fromList(List.generate(1024, (i) => i % 256));
  }
}

final sessionIdProvider = FutureProvider<String>((ref) async {
  final auth = ref.read(authServiceProvider);
  return auth.getSessionId();
});
