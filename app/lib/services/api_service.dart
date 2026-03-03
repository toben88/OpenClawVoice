import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/chat_turn.dart';

class ApiException implements Exception {
  final String code;
  final String message;
  final bool retryable;

  ApiException({
    required this.code,
    required this.message,
    this.retryable = false,
  });

  @override
  String toString() => 'ApiException($code): $message';
}

class ApiService {
  Dio _dio;
  String _baseUrl;
  String? _token;

  ApiService({required String baseUrl, String? token})
      : _baseUrl = baseUrl,
        _token = token,
        _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
        ));

  void updateConfig({String? baseUrl, String? token}) {
    if (baseUrl != null && baseUrl != _baseUrl) {
      _baseUrl = baseUrl;
      _dio = Dio(BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
      ));
    }
    if (token != null) {
      _token = token;
    }
  }

  Options get _authOptions => Options(
    headers: _token != null ? {'Authorization': 'Bearer $_token'} : {},
  );

  Future<ChatTurn> sendVoiceTurn({
    required Uint8List audioBytes,
    required String sessionId,
    required String clientTurnId,
    required bool replyVoice,
    String filename = 'recording.webm',
  }) async {
    final formData = FormData.fromMap({
      'audio': MultipartFile.fromBytes(audioBytes, filename: filename),
      'session_id': sessionId,
      'client_turn_id': clientTurnId,
      'reply_voice': replyVoice.toString(),
    });

    try {
      final resp = await _dio.post(
        '/v1/voice-turn',
        data: formData,
        options: _authOptions,
      );
      return ChatTurn.fromApiResponse(resp.data as Map<String, dynamic>, sessionId);
    } on DioException catch (e) {
      _handleDioError(e);
    }
    throw ApiException(code: 'unknown', message: 'Unknown error');
  }

  Future<List<ChatTurn>> fetchHistory(String sessionId) async {
    try {
      final resp = await _dio.get(
        '/v1/history',
        queryParameters: {'session_id': sessionId},
        options: _authOptions,
      );
      final items = (resp.data['items'] as List?) ?? [];
      return items
          .map((e) => ChatTurn.fromApiResponse(e as Map<String, dynamic>, sessionId))
          .toList();
    } on DioException catch (e) {
      _handleDioError(e);
    }
    return [];
  }

  Never _handleDioError(DioException e) {
    if (e.response != null) {
      final data = e.response!.data;
      if (data is Map && data['error'] != null) {
        final err = data['error'] as Map;
        throw ApiException(
          code: err['code']?.toString() ?? 'api_error',
          message: err['message']?.toString() ?? 'An error occurred',
          retryable: err['retryable'] == true,
        );
      }
      throw ApiException(
        code: 'http_${e.response!.statusCode}',
        message: 'HTTP ${e.response!.statusCode}: ${e.response!.statusMessage}',
        retryable: (e.response!.statusCode ?? 0) >= 500,
      );
    }
    throw ApiException(
      code: 'network_error',
      message: e.message ?? 'Network error',
      retryable: true,
    );
  }
}
