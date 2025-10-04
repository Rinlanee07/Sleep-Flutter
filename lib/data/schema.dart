// db_provider.dart
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';

final _uuid = Uuid();

class DBProvider {
  DBProvider._privateConstructor();
  static final DBProvider instance = DBProvider._privateConstructor();

  static const _dbName = 'sleep_tracker.db';
  static const _dbVersion = 1;

  Database? _db;

  // ----- เพิ่ม schemaTables -----
  static const List<String> schemaTables = [
    'users',
    'sleep_sessions',
    'sleep_stages',
    'mood_entries',
    'pet_profiles',
    'sync_meta',
  ];

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // implement migrations here
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        name TEXT,
        birthday TEXT,
        timezone TEXT,
        created_at TEXT,
        updated_at TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sleep_sessions (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        start_ts TEXT NOT NULL,
        end_ts TEXT NOT NULL,
        duration_minutes INTEGER,
        source TEXT,
        device_meta TEXT,
        sleep_score INTEGER,
        notes TEXT,
        created_at TEXT,
        updated_at TEXT,
        deleted_at TEXT,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sleep_stages (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        stage_type TEXT NOT NULL,
        start_ts TEXT NOT NULL,
        end_ts TEXT NOT NULL,
        FOREIGN KEY (session_id) REFERENCES sleep_sessions(id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS mood_entries (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        entry_date TEXT NOT NULL,
        mood_score INTEGER NOT NULL,
        tags TEXT,
        notes TEXT,
        created_at TEXT,
        updated_at TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS pet_profiles (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        pet_type TEXT,
        pet_name TEXT,
        avatar_key TEXT,
        state_json TEXT,
        created_at TEXT,
        updated_at TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_meta (
        id TEXT PRIMARY KEY,
        ref_table TEXT NOT NULL,
        ref_id TEXT NOT NULL,
        change_type TEXT NOT NULL,
        payload TEXT,
        created_at TEXT,
        synced INTEGER DEFAULT 0
      );
    ''');

    // indexes
    await db.execute('CREATE INDEX IF NOT EXISTS idx_sleep_sessions_user_start ON sleep_sessions(user_id, start_ts);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_sleep_stages_session ON sleep_stages(session_id);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_mood_entries_user_date ON mood_entries(user_id, entry_date);');
  }

  // ----------------------------
  // Utility helpers
  // ----------------------------
  String _nowIso() => DateTime.now().toUtc().toIso8601String();
  String newId() => _uuid.v4();

  // ----------------------------
  // Sleep sessions
  // ----------------------------
  Future<String> insertSleepSession(Map<String, dynamic> session) async {
    final db = await database;
    final id = session['id'] ?? newId();
    final record = {
      'id': id,
      'user_id': session['user_id'],
      'start_ts': session['start_ts'],
      'end_ts': session['end_ts'],
      'duration_minutes': session['duration_minutes'],
      'source': session['source'],
      'device_meta': session['device_meta'] != null ? jsonEncode(session['device_meta']) : null,
      'sleep_score': session['sleep_score'],
      'notes': session['notes'],
      'created_at': session['created_at'] ?? _nowIso(),
      'updated_at': session['updated_at'] ?? _nowIso(),
      'deleted_at': session['deleted_at'],
    };
    await db.insert('sleep_sessions', record, conflictAlgorithm: ConflictAlgorithm.replace);
    return id;
  }

  Future<List<Map<String, dynamic>>> fetchSleepSessions({String? userId, int limit = 100}) async {
    final db = await database;
    final where = userId != null ? 'WHERE user_id = ? AND deleted_at IS NULL' : 'WHERE deleted_at IS NULL';
    final args = userId != null ? [userId, limit] : [limit];
    final rows = await db.rawQuery('SELECT * FROM sleep_sessions $where ORDER BY start_ts DESC LIMIT ?', args);
    return rows.map((r) {
      if (r['device_meta'] != null) {
        try {
          r['device_meta'] = jsonDecode(r['device_meta'] as String);
        } catch (e) {}
      }
      return r;
    }).toList();
  }

  Future<int> updateSleepSession(String id, Map<String, dynamic> changes) async {
    final db = await database;
    final patch = Map<String, dynamic>.from(changes);
    patch['updated_at'] = _nowIso();
    if (patch.containsKey('device_meta')) {
      patch['device_meta'] = jsonEncode(patch['device_meta']);
    }
    return await db.update('sleep_sessions', patch, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> softDeleteSleepSession(String id) async {
    final db = await database;
    return await db.update('sleep_sessions', {'deleted_at': _nowIso(), 'updated_at': _nowIso()}, where: 'id = ?', whereArgs: [id]);
  }

  // ----------------------------
  // Sleep stages
  // ----------------------------
  Future<String> insertSleepStage(Map<String, dynamic> stage) async {
    final db = await database;
    final id = stage['id'] ?? newId();
    final record = {
      'id': id,
      'session_id': stage['session_id'],
      'stage_type': stage['stage_type'],
      'start_ts': stage['start_ts'],
      'end_ts': stage['end_ts'],
    };
    await db.insert('sleep_stages', record, conflictAlgorithm: ConflictAlgorithm.replace);
    return id;
  }

  Future<List<Map<String, dynamic>>> fetchStagesBySession(String sessionId) async {
    final db = await database;
    final rows = await db.query('sleep_stages', where: 'session_id = ?', whereArgs: [sessionId], orderBy: 'start_ts ASC');
    return rows;
  }

  // ----------------------------
  // Mood entries
  // ----------------------------
  Future<String> insertMoodEntry(Map<String, dynamic> mood) async {
    final db = await database;
    final id = mood['id'] ?? newId();
    final record = {
      'id': id,
      'user_id': mood['user_id'],
      'entry_date': mood['entry_date'], // yyyy-MM-dd
      'mood_score': mood['mood_score'],
      'tags': mood['tags'] is String ? mood['tags'] : (mood['tags'] != null ? jsonEncode(mood['tags']) : null),
      'notes': mood['notes'],
      'created_at': mood['created_at'] ?? _nowIso(),
      'updated_at': mood['updated_at'] ?? _nowIso(),
    };
    await db.insert('mood_entries', record, conflictAlgorithm: ConflictAlgorithm.replace);
    return id;
  }

  Future<List<Map<String, dynamic>>> fetchMoodEntries({String? userId, String? fromDate, String? toDate}) async {
    final db = await database;
    final whereClauses = <String>[];
    final args = <dynamic>[];
    if (userId != null) {
      whereClauses.add('user_id = ?');
      args.add(userId);
    }
    if (fromDate != null) {
      whereClauses.add('entry_date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      whereClauses.add('entry_date <= ?');
      args.add(toDate);
    }
    final where = whereClauses.isNotEmpty ? 'WHERE ${whereClauses.join(' AND ')}' : '';
    final rows = await db.rawQuery('SELECT * FROM mood_entries $where ORDER BY entry_date DESC', args);
    return rows.map((r) {
      if (r['tags'] != null) {
        try {
          r['tags'] = jsonDecode(r['tags'] as String);
        } catch (_) {}
      }
      return r;
    }).toList();
  }

  // ----------------------------
  // Pet profiles
  // ----------------------------
  Future<String> insertOrUpdatePet(Map<String, dynamic> pet) async {
    final db = await database;
    final id = pet['id'] ?? newId();
    final record = {
      'id': id,
      'user_id': pet['user_id'],
      'pet_type': pet['pet_type'],
      'pet_name': pet['pet_name'],
      'avatar_key': pet['avatar_key'],
      'state_json': pet['state_json'] is String ? pet['state_json'] : (pet['state_json'] != null ? jsonEncode(pet['state_json']) : null),
      'created_at': pet['created_at'] ?? _nowIso(),
      'updated_at': _nowIso(),
    };
    await db.insert('pet_profiles', record, conflictAlgorithm: ConflictAlgorithm.replace);
    return id;
  }

  Future<List<Map<String, dynamic>>> fetchPetsByUser(String? userId) async {
    final db = await database;
    final rows = userId != null ? await db.query('pet_profiles', where: 'user_id = ?', whereArgs: [userId]) : await db.query('pet_profiles');
    return rows.map((r) {
      if (r['state_json'] != null) {
        try {
          r['state_json'] = jsonDecode(r['state_json'] as String);
        } catch (_) {}
      }
      return r;
    }).toList();
  }

  // ----------------------------
  // Sync meta (queue)
  // ----------------------------
  Future<String> enqueueSync(String refTable, String refId, String changeType, Map<String, dynamic>? payload) async {
    final db = await database;
    final id = newId();
    final record = {
      'id': id,
      'ref_table': refTable,
      'ref_id': refId,
      'change_type': changeType,
      'payload': payload != null ? jsonEncode(payload) : null,
      'created_at': _nowIso(),
      'synced': 0
    };
    await db.insert('sync_meta', record, conflictAlgorithm: ConflictAlgorithm.replace);
    return id;
  }

  Future<List<Map<String, dynamic>>> fetchPendingSync({int limit = 100}) async {
    final db = await database;
    final rows = await db.query('sync_meta', where: 'synced = ?', whereArgs: [0], orderBy: 'created_at ASC', limit: limit);
    return rows.map((r) {
      if (r['payload'] != null) {
        try {
          r['payload'] = jsonDecode(r['payload'] as String);
        } catch (_) {}
      }
      return r;
    }).toList();
  }

  Future<int> markSyncDone(List<String> ids) async {
    final db = await database;
    final batches = ids.map((_) => '?').join(',');
    return await db.rawUpdate('UPDATE sync_meta SET synced = 1 WHERE id IN ($batches)', ids);
  }

  // ----------------------------
  // Close DB
  // ----------------------------
  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
      _db = null;
    }
  }
}
