import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/chat_turn.dart';

class DbService {
  Database? _db;
  // In-memory fallback for web
  final List<ChatTurn> _memory = [];

  Future<void> init() async {
    if (kIsWeb) return; // Use in-memory on web
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'openclaw_voice.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE chat_turns (
            turn_id TEXT PRIMARY KEY,
            session_id TEXT NOT NULL,
            user_transcript TEXT NOT NULL,
            assistant_text TEXT NOT NULL,
            assistant_audio_url TEXT,
            status TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> insertTurn(ChatTurn turn) async {
    if (kIsWeb || _db == null) {
      _memory.removeWhere((t) => t.turnId == turn.turnId);
      _memory.add(turn);
      return;
    }
    await _db!.insert(
      'chat_turns',
      turn.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ChatTurn>> getTurnsForSession(String sessionId) async {
    if (kIsWeb || _db == null) {
      return _memory.where((t) => t.sessionId == sessionId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
    final rows = await _db!.query(
      'chat_turns',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'created_at ASC',
    );
    return rows.map(ChatTurn.fromMap).toList();
  }

  Future<void> deleteTurnsForSession(String sessionId) async {
    if (kIsWeb || _db == null) {
      _memory.removeWhere((t) => t.sessionId == sessionId);
      return;
    }
    await _db!.delete(
      'chat_turns',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> updateTurnStatus(String turnId, TurnStatus status) async {
    if (kIsWeb || _db == null) {
      final idx = _memory.indexWhere((t) => t.turnId == turnId);
      if (idx != -1) {
        _memory[idx] = _memory[idx].copyWith(status: status);
      }
      return;
    }
    await _db!.update(
      'chat_turns',
      {'status': status.name},
      where: 'turn_id = ?',
      whereArgs: [turnId],
    );
  }
}
