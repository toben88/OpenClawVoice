import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = AsyncNotifierProvider<AuthNotifier, bool>(AuthNotifier.new);

class AuthNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final service = ref.read(authServiceProvider);
    return service.isLoggedIn();
  }

  Future<void> login(String token) async {
    state = const AsyncValue.loading();
    final service = ref.read(authServiceProvider);
    await service.setToken(token);
    state = const AsyncValue.data(true);
  }

  Future<void> logout() async {
    final service = ref.read(authServiceProvider);
    await service.clearToken();
    state = const AsyncValue.data(false);
  }
}
