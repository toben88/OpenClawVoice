import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class AudioRecorderService {
  final AudioRecorder _recorder = AudioRecorder();
  String? _currentPath;

  /// Returns true if mic permission is granted.
  Future<bool> hasPermission() => _recorder.hasPermission();

  /// Start recording to a temp m4a file. Returns false if no permission.
  Future<bool> start() async {
    if (kIsWeb) {
      // Web: use default config, path ignored by plugin on web
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: 'recording.m4a',
      );
      _currentPath = null;
      return true;
    }

    final hasPerms = await _recorder.hasPermission();
    if (!hasPerms) return false;

    final dir = await getTemporaryDirectory();
    _currentPath =
        p.join(dir.path, 'oc_${DateTime.now().millisecondsSinceEpoch}.m4a');

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        sampleRate: 44100,
        bitRate: 128000,
        numChannels: 1,
      ),
      path: _currentPath!,
    );
    return true;
  }

  /// Stop recording and return the file bytes, or null on failure.
  Future<Uint8List?> stop() async {
    final path = await _recorder.stop();
    if (path == null) return null;

    if (kIsWeb) {
      // On web, record plugin may return a blob URL — we can't read bytes.
      // Return null; callers should handle web differently.
      return null;
    }

    final file = File(path);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    // Clean up temp file
    await file.delete().catchError((_) => file);
    _currentPath = null;
    return bytes;
  }

  /// Cancel recording without returning data.
  Future<void> cancel() async {
    await _recorder.cancel();
    if (_currentPath != null) {
      final f = File(_currentPath!);
      await f.delete().catchError((_) => f);
      _currentPath = null;
    }
  }

  Future<bool> get isRecording => _recorder.isRecording();

  void dispose() {
    _recorder.dispose();
  }
}
