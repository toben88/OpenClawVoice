import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppSettings {
  final String backendUrl;
  final bool replyVoice;

  const AppSettings({
    this.backendUrl = 'http://localhost:8080',
    this.replyVoice = false,
  });

  AppSettings copyWith({String? backendUrl, bool? replyVoice}) {
    return AppSettings(
      backendUrl: backendUrl ?? this.backendUrl,
      replyVoice: replyVoice ?? this.replyVoice,
    );
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  static const _storage = FlutterSecureStorage();
  static const _backendUrlKey = 'backend_url';
  static const _replyVoiceKey = 'reply_voice';

  @override
  Future<AppSettings> build() async {
    final url = await _storage.read(key: _backendUrlKey);
    final voice = await _storage.read(key: _replyVoiceKey);
    return AppSettings(
      backendUrl: url ?? 'http://localhost:8080',
      replyVoice: voice == 'true',
    );
  }

  Future<void> setBackendUrl(String url) async {
    await _storage.write(key: _backendUrlKey, value: url);
    state = AsyncValue.data(state.value!.copyWith(backendUrl: url));
  }

  Future<void> setReplyVoice(bool value) async {
    await _storage.write(key: _replyVoiceKey, value: value.toString());
    state = AsyncValue.data(state.value!.copyWith(replyVoice: value));
  }
}
