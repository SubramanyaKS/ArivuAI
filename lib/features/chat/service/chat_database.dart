import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../models/chat_message.dart';

class ChatDatabase {
  ChatDatabase._();

  static final ChatDatabase instance = ChatDatabase._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'chat_history.db');

    _database = await openDatabase(
      path,
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE conversations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            is_pinned INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE messages (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            conversation_id INTEGER NOT NULL,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (conversation_id)
              REFERENCES conversations(id)
              ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE reminders (
            id INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            scheduled_at INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            is_completed INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE documents (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            path TEXT NOT NULL,
            size_bytes INTEGER NOT NULL,
            full_text TEXT NOT NULL,
            chunk_count INTEGER NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE memories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fact TEXT NOT NULL,
            category TEXT NOT NULL DEFAULT 'general',
            created_at INTEGER NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_messages_conversation ON messages(conversation_id, created_at)',
        );
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_conversations_updated ON conversations(updated_at DESC)',
        );
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_reminders_active ON reminders(is_completed, scheduled_at)',
        );
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_documents_created ON documents(created_at DESC)',
        );
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_memories_created ON memories(created_at DESC)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS reminders (
              id INTEGER PRIMARY KEY,
              title TEXT NOT NULL,
              scheduled_at INTEGER NOT NULL,
              created_at INTEGER NOT NULL,
              is_completed INTEGER NOT NULL DEFAULT 0
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_messages_conversation ON messages(conversation_id, created_at)',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_conversations_updated ON conversations(updated_at DESC)',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_reminders_active ON reminders(is_completed, scheduled_at)',
          );
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS documents (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              path TEXT NOT NULL,
              size_bytes INTEGER NOT NULL,
              full_text TEXT NOT NULL,
              chunk_count INTEGER NOT NULL,
              created_at INTEGER NOT NULL
            )
          ''');
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_documents_created ON documents(created_at DESC)',
          );
        }
        if (oldVersion < 5) {
          await db.execute(
            'ALTER TABLE conversations ADD COLUMN is_pinned INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 6) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS memories (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              fact TEXT NOT NULL,
              category TEXT NOT NULL DEFAULT 'general',
              created_at INTEGER NOT NULL
            )
          ''');
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_memories_created ON memories(created_at DESC)',
          );
        }
      },
    );

    return _database!;
  }

  // Create a new conversation.
  Future<int> createConversation(String title) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    return db.insert('conversations', {
      'title': title,
      'created_at': now,
      'updated_at': now,
    });
  }

  // Save a message into one conversation and update the timestamp.
  Future<int> saveMessage(ChatMessage message) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    return db.transaction((txn) async {
      final id = await txn.insert('messages', message.toMap());
      final updatedRows = await txn.update(
        'conversations',
        {'updated_at': now},
        where: 'id = ?',
        whereArgs: [message.conversationId],
      );

      if (updatedRows == 0) {
        throw StateError(
          'Conversation ${message.conversationId} does not exist.',
        );
      }

      return id;
    });
  }

  // Load all messages in one conversation.
  Future<List<ChatMessage>> getMessages(int conversationId) async {
    final db = await database;

    final maps = await db.query(
      'messages',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'created_at ASC, id ASC',
    );

    return maps.map(ChatMessage.fromMap).toList();
  }

  // Load the conversation list, pinned first then newest first.
  Future<List<Map<String, dynamic>>> getConversations() async {
    final db = await database;

    return db.query(
      'conversations',
      orderBy: 'is_pinned DESC, updated_at DESC, id DESC',
    );
  }

  /// Toggles whether a conversation is pinned to the top of the drawer.
  Future<void> togglePinConversation(int id, bool isPinned) async {
    final db = await database;
    await db.update(
      'conversations',
      {'is_pinned': isPinned ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Renames a conversation's title.
  Future<void> renameConversation(int id, String newTitle) async {
    final clean = newTitle.trim();
    if (clean.isEmpty) return;
    final db = await database;
    await db.update(
      'conversations',
      {'title': clean},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Searches conversations matching the query string in title or message contents.
  /// Returns conversations with optional [matching_snippet] when a message matched.
  Future<List<Map<String, dynamic>>> searchConversations(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return getConversations();

    final db = await database;
    final pattern = '%$cleanQuery%';

    return db.rawQuery('''
      SELECT DISTINCT c.id, c.title, c.created_at, c.updated_at, c.is_pinned,
             (SELECT m.content FROM messages m 
              WHERE m.conversation_id = c.id AND m.content LIKE ? 
              ORDER BY m.created_at DESC LIMIT 1) AS matching_snippet
      FROM conversations c
      LEFT JOIN messages m ON m.conversation_id = c.id
      WHERE c.title LIKE ? OR m.content LIKE ?
      ORDER BY c.is_pinned DESC, c.updated_at DESC, c.id DESC
    ''', [pattern, pattern, pattern]);
  }

  // Delete one conversation and its messages.
  Future<void> deleteConversation(int id) async {
    final db = await database;

    await db.delete('conversations', where: 'id = ?', whereArgs: [id]);
  }

  /// Delete a specific message by its primary key ID.
  Future<void> deleteMessage(int messageId) async {
    final db = await database;
    await db.delete('messages', where: 'id = ?', whereArgs: [messageId]);
  }

  /// Delete a message and all subsequent messages in a conversation (used when editing a past prompt).
  Future<void> deleteMessagesFrom({
    required int conversationId,
    int? messageId,
    required int createdAtMillis,
  }) async {
    final db = await database;
    if (messageId != null) {
      await db.delete(
        'messages',
        where:
            'conversation_id = ? AND (created_at > ? OR (created_at = ? AND id >= ?))',
        whereArgs: [conversationId, createdAtMillis, createdAtMillis, messageId],
      );
    } else {
      await db.delete(
        'messages',
        where: 'conversation_id = ? AND created_at >= ?',
        whereArgs: [conversationId, createdAtMillis],
      );
    }
  }

  /// Permanently delete all chat history (conversations and messages).
  Future<void> clearAllChatHistory() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('messages');
      await txn.delete('conversations');
    });
  }

  // ------------------ Reminders Methods ------------------

  Future<void> saveReminder({
    required int id,
    required String title,
    required int scheduledAt,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      'reminders',
      {
        'id': id,
        'title': title,
        'scheduled_at': scheduledAt,
        'created_at': now,
        'is_completed': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getActiveReminders() async {
    final db = await database;
    return db.query(
      'reminders',
      where: 'is_completed = 0',
      orderBy: 'scheduled_at ASC',
    );
  }

  Future<void> deleteReminder(int id) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markReminderCompleted(int id) async {
    final db = await database;
    await db.update(
      'reminders',
      {'is_completed': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ------------------ Document Intelligence Library Methods ------------------

  Future<void> saveDocumentRecord({
    required String id,
    required String name,
    required String path,
    required int sizeBytes,
    required String fullText,
    required int chunkCount,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      'documents',
      {
        'id': id,
        'name': name,
        'path': path,
        'size_bytes': sizeBytes,
        'full_text': fullText,
        'chunk_count': chunkCount,
        'created_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getSavedDocumentRecords() async {
    final db = await database;
    return db.query(
      'documents',
      orderBy: 'created_at DESC',
    );
  }

  Future<void> deleteDocumentRecord(String id) async {
    final db = await database;
    await db.delete('documents', where: 'id = ?', whereArgs: [id]);
  }

  // ------------------ Personal Memory Methods (v2.0) ------------------

  Future<int> saveMemory(String fact, {String category = 'general'}) async {
    final clean = fact.trim();
    if (clean.isEmpty) return -1;
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    return db.insert('memories', {
      'fact': clean,
      'category': category,
      'created_at': now,
    });
  }

  Future<List<Map<String, dynamic>>> getMemories({int? limit}) async {
    final db = await database;
    return db.query(
      'memories',
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
  }

  Future<void> deleteMemory(int id) async {
    final db = await database;
    await db.delete('memories', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAllMemories() async {
    final db = await database;
    await db.delete('memories');
  }
}
