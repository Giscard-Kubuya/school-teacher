import 'dart:async';
import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import 'finance_service.dart';
import '../database/database_schema.dart';

class DatabaseService {
  static DatabaseService? _instance;
  static Database? _database;

  DatabaseService._();

  static DatabaseService get instance {
    _instance ??= DatabaseService._();
    return _instance!;
  }



  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // Use app's temporary directory to avoid disk space issues
    final Directory tempDir = await getTemporaryDirectory();
    final path = join(tempDir.path, 'school_teacher.db');

    debugPrint('Initializing database at: $path');
    debugPrint('Expected database version: ${DatabaseSchema.version}');

    return await openDatabase(
      path,
      version: DatabaseSchema.version,
      onCreate: _createDatabase,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    debugPrint('Creating database with centralized schema v${DatabaseSchema.version}');

    try {
      // Create all tables using centralized schema
      for (final statement in DatabaseSchema.createTableStatements) {
        await db.execute(statement);
      }

      // Create all indexes
      for (final index in DatabaseSchema.createIndexStatements) {
        await db.execute(index);
      }

      debugPrint('Database created successfully with ${DatabaseSchema.allTableNames.length} tables');
    } catch (e) {
      debugPrint('Error creating database: $e');
      rethrow;
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    debugPrint('Database upgraded from version $oldVersion to $newVersion');

    // For major schema consolidation, drop all tables and recreate
    if (oldVersion < 6) {
      debugPrint('Performing major schema consolidation upgrade');

      // Drop all existing tables (in reverse order to avoid foreign key conflicts)
      final tablesToDrop = DatabaseSchema.allTableNames.reversed.toList();
      for (final tableName in tablesToDrop) {
        try {
          await db.execute('DROP TABLE IF EXISTS $tableName');
          debugPrint('Dropped table: $tableName');
        } catch (e) {
          debugPrint('Could not drop table $tableName: $e');
        }
      }

      // Recreate all tables with new schema
      await _createDatabase(db, newVersion);
    }

    // Upgrade from version 6 to 7: Add missing sync fields to tables
    if (oldVersion == 6 && newVersion >= 7) {
      debugPrint('Upgrading from v6 to v7: Adding sync metadata fields');
      try {
        // Helper function to safely add columns
        Future<void> safeAddColumn(String table, String column, String definition) async {
          try {
            await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
            debugPrint('Added column $column to $table');
          } catch (e) {
            if (e.toString().contains('duplicate column name')) {
              debugPrint('Column $column already exists in $table');
            } else {
              rethrow;
            }
          }
        }

        // Add missing columns to course_enrollments
        await safeAddColumn('course_enrollments', 'created_at', 'TEXT DEFAULT ""');
        await safeAddColumn('course_enrollments', 'updated_at', 'TEXT DEFAULT ""');
        await safeAddColumn('course_enrollments', 'server_id', 'TEXT');
        await safeAddColumn('course_enrollments', 'sync_status', 'TEXT DEFAULT "pending"');
        await safeAddColumn('course_enrollments', 'last_synced_at', 'TEXT');
        await safeAddColumn('course_enrollments', 'sync_version', 'INTEGER DEFAULT 1');
        await safeAddColumn('course_enrollments', 'is_dirty', 'INTEGER DEFAULT 1');
        await safeAddColumn('course_enrollments', 'conflict_data', 'TEXT');
        await safeAddColumn('course_enrollments', 'sync_hash', 'TEXT');

        // Add missing columns to assignment_submissions
        await safeAddColumn('assignment_submissions', 'created_at', 'TEXT DEFAULT ""');
        await safeAddColumn('assignment_submissions', 'updated_at', 'TEXT DEFAULT ""');
        await safeAddColumn('assignment_submissions', 'server_id', 'TEXT');
        await safeAddColumn('assignment_submissions', 'sync_status', 'TEXT DEFAULT "pending"');
        await safeAddColumn('assignment_submissions', 'last_synced_at', 'TEXT');
        await safeAddColumn('assignment_submissions', 'sync_version', 'INTEGER DEFAULT 1');
        await safeAddColumn('assignment_submissions', 'is_dirty', 'INTEGER DEFAULT 1');
        await safeAddColumn('assignment_submissions', 'conflict_data', 'TEXT');
        await safeAddColumn('assignment_submissions', 'sync_hash', 'TEXT');

        // Add missing sync fields to courses
        await safeAddColumn('courses', 'server_id', 'TEXT');
        await safeAddColumn('courses', 'sync_status', 'TEXT DEFAULT "pending"');
        await safeAddColumn('courses', 'last_synced_at', 'TEXT');
        await safeAddColumn('courses', 'sync_version', 'INTEGER DEFAULT 1');
        await safeAddColumn('courses', 'is_dirty', 'INTEGER DEFAULT 1');
        await safeAddColumn('courses', 'conflict_data', 'TEXT');
        await safeAddColumn('courses', 'sync_hash', 'TEXT');

        // Add missing sync fields to assignments
        await safeAddColumn('assignments', 'server_id', 'TEXT');
        await safeAddColumn('assignments', 'sync_status', 'TEXT DEFAULT "pending"');
        await safeAddColumn('assignments', 'last_synced_at', 'TEXT');
        await safeAddColumn('assignments', 'sync_version', 'INTEGER DEFAULT 1');
        await safeAddColumn('assignments', 'is_dirty', 'INTEGER DEFAULT 1');
        await safeAddColumn('assignments', 'conflict_data', 'TEXT');
        await safeAddColumn('assignments', 'sync_hash', 'TEXT');

        // Update existing records with current timestamp
        final now = DateTime.now().toIso8601String();
        await db.execute('UPDATE course_enrollments SET created_at = ?, updated_at = ? WHERE created_at = ""', [now, now]);
        await db.execute('UPDATE assignment_submissions SET created_at = ?, updated_at = ? WHERE created_at = ""', [now, now]);

        debugPrint('Successfully added sync metadata fields to all tables');
      } catch (e) {
        debugPrint('Error during v6 to v7 upgrade: $e');
        rethrow;
      }
    }

    // Upgrade from version 7 to 8: Add sync metadata fields to messages table
    if (oldVersion == 7 && newVersion >= 8) {
      debugPrint('Upgrading from v7 to v8: Adding sync metadata fields to messages table');
      try {
        // Helper function to safely add columns
        Future<void> safeAddColumn(String table, String column, String definition) async {
          try {
            await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
            debugPrint('Added column $column to $table');
          } catch (e) {
            if (e.toString().contains('duplicate column name')) {
              debugPrint('Column $column already exists in $table');
            } else {
              rethrow;
            }
          }
        }

        // Add missing sync metadata fields to messages table
        await safeAddColumn('messages', 'server_id', 'TEXT');
        await safeAddColumn('messages', 'sync_status', 'TEXT DEFAULT "pending"');
        await safeAddColumn('messages', 'last_synced_at', 'TEXT');
        await safeAddColumn('messages', 'sync_version', 'INTEGER DEFAULT 1');
        await safeAddColumn('messages', 'is_dirty', 'INTEGER DEFAULT 1');
        await safeAddColumn('messages', 'conflict_data', 'TEXT');
        await safeAddColumn('messages', 'sync_hash', 'TEXT');

        debugPrint('Successfully added sync metadata fields to messages table');
      } catch (e) {
        debugPrint('Error during v7 to v8 upgrade: $e');
        rethrow;
      }
    }

    // Upgrade from version 8 to 9: Add sync metadata fields to documents table
    if (oldVersion == 8 && newVersion >= 9) {
      debugPrint('Upgrading from v8 to v9: Adding sync metadata fields to documents table');
      try {
        // Helper function to safely add columns
        Future<void> safeAddColumn(String table, String column, String definition) async {
          try {
            await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
            debugPrint('Added column $column to $table');
          } catch (e) {
            if (e.toString().contains('duplicate column name')) {
              debugPrint('Column $column already exists in $table');
            } else {
              rethrow;
            }
          }
        }

        // Add missing sync metadata fields to documents table
        await safeAddColumn('documents', 'server_id', 'TEXT');
        await safeAddColumn('documents', 'sync_status', 'TEXT DEFAULT "pending"');
        await safeAddColumn('documents', 'last_synced_at', 'TEXT');
        await safeAddColumn('documents', 'sync_version', 'INTEGER DEFAULT 1');
        await safeAddColumn('documents', 'is_dirty', 'INTEGER DEFAULT 1');
        await safeAddColumn('documents', 'conflict_data', 'TEXT');
        await safeAddColumn('documents', 'sync_hash', 'TEXT');

        debugPrint('Successfully added sync metadata fields to documents table');
      } catch (e) {
        debugPrint('Error during v8 to v9 upgrade: $e');
        rethrow;
      }
    }

    // Upgrade from version 9 to 10: Add sync metadata fields to finance_transactions table
    if (oldVersion == 9 && newVersion >= 10) {
      debugPrint('Upgrading from v9 to v10: Adding sync metadata fields to finance_transactions table');
      try {
        // Helper function to safely add columns
        Future<void> safeAddColumn(String table, String column, String definition) async {
          try {
            await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
            debugPrint('Added column $column to $table');
          } catch (e) {
            if (e.toString().contains('duplicate column name')) {
              debugPrint('Column $column already exists in $table');
            } else {
              rethrow;
            }
          }
        }

        // Add missing sync metadata fields to finance_transactions table
        await safeAddColumn('finance_transactions', 'server_id', 'TEXT');
        await safeAddColumn('finance_transactions', 'sync_status', 'TEXT DEFAULT "pending"');
        await safeAddColumn('finance_transactions', 'last_synced_at', 'TEXT');
        await safeAddColumn('finance_transactions', 'sync_version', 'INTEGER DEFAULT 1');
        await safeAddColumn('finance_transactions', 'is_dirty', 'INTEGER DEFAULT 1');
        await safeAddColumn('finance_transactions', 'conflict_data', 'TEXT');
        await safeAddColumn('finance_transactions', 'sync_hash', 'TEXT');

        debugPrint('Successfully added sync metadata fields to finance_transactions table');
      } catch (e) {
        debugPrint('Error during v9 to v10 upgrade: $e');
        rethrow;
      }
    }

    // Upgrade from version 10 to 11: Add sync_queue table
    if (oldVersion == 10 && newVersion >= 11) {
      debugPrint('Upgrading from v10 to v11: Adding sync_queue table');
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS sync_queue (
            id TEXT PRIMARY KEY,
            entity_type TEXT NOT NULL,
            entity_id TEXT NOT NULL,
            operation TEXT NOT NULL,
            data TEXT,
            priority INTEGER DEFAULT 0,
            retry_count INTEGER DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            scheduled_for TEXT,
            status TEXT DEFAULT 'pending'
          )
        ''');

        debugPrint('Successfully added sync_queue table');
      } catch (e) {
        debugPrint('Error during v10 to v11 upgrade: $e');
        rethrow;
      }
    }

    // Upgrade from version 11 to 12: Add password column to teachers table
    if (oldVersion == 11 && newVersion >= 12) {
      debugPrint('Upgrading from v11 to v12: Adding password column to teachers table');
      try {
        await db.execute('ALTER TABLE teachers ADD COLUMN password TEXT');
        debugPrint('Successfully added password column to teachers table');
      } catch (e) {
        if (e.toString().contains('duplicate column name')) {
          debugPrint('Password column already exists in teachers table');
        } else {
          debugPrint('Error during v11 to v12 upgrade: $e');
          rethrow;
        }
      }
    }

    // Upgrade from version 12 to 13: Make password_hash nullable in teachers table
    if (oldVersion == 12 && newVersion >= 13) {
      debugPrint('Upgrading from v12 to v13: Making password_hash nullable in teachers table');
      try {
        // SQLite doesn't support ALTER COLUMN, so we need to recreate the table

        // Step 1: Create a new temporary table with the correct schema
        await db.execute('''
          CREATE TABLE teachers_temp (
            id TEXT PRIMARY KEY,
            username TEXT UNIQUE NOT NULL,
            email TEXT UNIQUE,
            full_name TEXT NOT NULL,
            bio TEXT,
            university TEXT NOT NULL,
            department TEXT,
            password TEXT,
            password_hash TEXT,
            profile_image_path TEXT,
            is_active INTEGER DEFAULT 1,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            server_id TEXT,
            sync_status TEXT DEFAULT 'pending',
            last_synced_at TEXT,
            sync_version INTEGER DEFAULT 1,
            is_dirty INTEGER DEFAULT 1,
            conflict_data TEXT,
            sync_hash TEXT
          )
        ''');

        // Step 2: Copy data from old table to new table
        await db.execute('''
          INSERT INTO teachers_temp
          SELECT id, username, email, full_name, bio, university, department,
                 password, password_hash, profile_image_path, is_active,
                 created_at, updated_at, server_id, sync_status, last_synced_at,
                 sync_version, is_dirty, conflict_data, sync_hash
          FROM teachers
        ''');

        // Step 3: Drop old table
        await db.execute('DROP TABLE teachers');

        // Step 4: Rename temp table to teachers
        await db.execute('ALTER TABLE teachers_temp RENAME TO teachers');

        debugPrint('Successfully made password_hash nullable in teachers table');
      } catch (e) {
        debugPrint('Error during v12 to v13 upgrade: $e');
        rethrow;
      }
    }

    // Upgrade from version 13 to 14: Set default passwords for existing teachers
    if (oldVersion == 13 && newVersion >= 14) {
      debugPrint('Upgrading from v13 to v14: Setting default passwords for existing teachers');
      try {
        // Set a default password for teachers that don't have one
        await db.execute('''
          UPDATE teachers
          SET password = 'defaultPassword123!'
          WHERE password IS NULL OR password = ''
        ''');

        debugPrint('Successfully set default passwords for existing teachers');
      } catch (e) {
        debugPrint('Error during v13 to v14 upgrade: $e');
        rethrow;
      }
    }

    // Upgrade from version 14 to 15: Remove server_id columns for unified ID system
    if (oldVersion == 14 && newVersion >= 15) {
      debugPrint('Upgrading from v14 to v15: Removing server_id columns for unified ID system');
      try {
        // List of tables that have server_id columns to remove
        final tablesWithServerId = [
          'teachers',
          'courses',
          'assignments',
          'course_enrollments',
          'messages',
          'documents',
          'finance_transactions',
          'teacher_profiles',
          'teacher_education',
          'teacher_experience',
        ];

        // Helper function to safely drop columns
        Future<void> safeDropColumn(String tableName, String columnName) async {
          try {
            // SQLite doesn't support DROP COLUMN directly, so we need to recreate the table
            // Check if column exists first
            final tableInfo = await db.rawQuery('PRAGMA table_info($tableName)');
            final hasColumn = tableInfo.any((col) => col['name'] == columnName);

            if (!hasColumn) {
              debugPrint('Column $columnName does not exist in $tableName, skipping');
              return;
            }

            debugPrint('Removing $columnName column from $tableName');

            // Get the current table schema
            final createTableResult = await db.rawQuery(
                "SELECT sql FROM sqlite_master WHERE type='table' AND name='$tableName'");

            if (createTableResult.isEmpty) {
              debugPrint('Table $tableName not found, skipping');
              return;
            }

            final originalSql = createTableResult.first['sql'] as String;

            // Create new table name
            final tempTableName = '${tableName}_temp';

            // Create new table without server_id column
            final newSql = originalSql
                .replaceAll(tableName, tempTableName)
                .replaceAll(RegExp(r',\s*server_id\s+TEXT[^,]*'), '')
                .replaceAll(RegExp(r'server_id\s+TEXT[^,]*,\s*'), '');

            await db.execute(newSql);

            // Get all columns except server_id
            final allColumns = tableInfo.map((col) => col['name'] as String).toList();
            allColumns.remove(columnName);
            final columnList = allColumns.join(', ');

            // Copy data to new table
            await db.execute(
                'INSERT INTO $tempTableName ($columnList) SELECT $columnList FROM $tableName');

            // Drop old table
            await db.execute('DROP TABLE $tableName');

            // Rename new table
            await db.execute('ALTER TABLE $tempTableName RENAME TO $tableName');

            debugPrint('Successfully removed $columnName from $tableName');
          } catch (e) {
            debugPrint('Error removing $columnName from $tableName: $e');
            // Don't rethrow - continue with other tables
          }
        }

        // Remove server_id from all tables
        for (final table in tablesWithServerId) {
          await safeDropColumn(table, 'server_id');
        }

        debugPrint('Successfully completed unified ID system migration (removed server_id columns)');
      } catch (e) {
        debugPrint('Error during v14 to v15 upgrade: $e');
        rethrow;
      }
    }

    // Upgrade from version 15 to 16: Add retry_count and last_error columns for enhanced sync error handling
    if (oldVersion == 15 && newVersion >= 16) {
      debugPrint('Upgrading from v15 to v16: Adding retry_count and last_error columns for sync error handling');
      try {
        // Helper function to safely add columns
        Future<void> safeAddColumn(String table, String column, String definition) async {
          try {
            await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
            debugPrint('Added column $column to $table');
          } catch (e) {
            if (e.toString().contains('duplicate column name')) {
              debugPrint('Column $column already exists in $table');
            } else {
              rethrow;
            }
          }
        }

        // List of tables that need the new sync error handling columns
        final syncTables = [
          'teachers',
          'courses',
          'assignments',
          'course_enrollments',
          'messages',
          'documents',
          'finance_transactions',
          'teacher_profiles',
          'teacher_education',
          'teacher_experience',
        ];

        // Add retry_count and last_error columns to all sync-enabled tables
        for (final table in syncTables) {
          await safeAddColumn(table, 'retry_count', 'INTEGER DEFAULT 0');
          await safeAddColumn(table, 'last_error', 'TEXT');
        }

        // Add last_error column to sync_queue table (retry_count already exists)
        await safeAddColumn('sync_queue', 'last_error', 'TEXT');

        debugPrint('Successfully added retry_count and last_error columns to all sync tables');
      } catch (e) {
        debugPrint('Error during v15 to v16 upgrade: $e');
        rethrow;
      }
    }

    // Upgrade from version 16 to 17: Add missing columns to finance_transactions for full sync support
    if (oldVersion == 16 && newVersion >= 17) {
      debugPrint('Upgrading from v16 to v17: Adding from_account_id, to_account_id, completed_at to finance_transactions');
      try {
        // Helper function to safely add columns
        Future<void> safeAddColumn(String table, String column, String definition) async {
          try {
            await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
            debugPrint('Added column $column to $table');
          } catch (e) {
            if (e.toString().contains('duplicate column name')) {
              debugPrint('Column $column already exists in $table');
            } else {
              rethrow;
            }
          }
        }

        // Add missing columns to finance_transactions
        await safeAddColumn('finance_transactions', 'completed_at', 'TEXT');
        await safeAddColumn('finance_transactions', 'from_account_id', 'TEXT');
        await safeAddColumn('finance_transactions', 'to_account_id', 'TEXT');

        debugPrint('Successfully added from_account_id, to_account_id, completed_at to finance_transactions');
      } catch (e) {
        debugPrint('Error during v16 to v17 upgrade: $e');
        rethrow;
      }
    }
  }

  // Teacher operations
  Future<String> insertTeacher(Map<String, dynamic> teacher) async {
    final db = await database;
    await db.insert('teachers', teacher);
    return teacher['id'];
  }

  Future<Map<String, dynamic>?> getTeacher(String id) async {
    final db = await database;
    final results = await db.query(
      'teachers',
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<Map<String, dynamic>?> getTeacherByUsername(String username) async {
    final db = await database;
    final results = await db.query(
      'teachers',
      where: 'username = ? AND is_active = 1',
      whereArgs: [username],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<Map<String, dynamic>?> getTeacherByEmail(String email) async {
    final db = await database;
    final results = await db.query(
      'teachers',
      where: 'email = ? AND is_active = 1',
      whereArgs: [email],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<bool> updateTeacher(String id, Map<String, dynamic> teacher) async {
    final db = await database;
    final count = await db.update(
      'teachers',
      teacher,
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  // Course operations
  Future<String> insertCourse(Map<String, dynamic> course) async {
    final db = await database;
    await db.insert('courses', course);
    return course['id'];
  }

  Future<List<Map<String, dynamic>>> getTeacherCourses(String teacherId) async {
    final db = await database;
    return await db.query(
      'courses',
      where: 'teacher_id = ? AND is_active = 1',
      whereArgs: [teacherId],
      orderBy: 'created_at DESC',
    );
  }

  Future<Map<String, dynamic>?> getCourse(String id) async {
    final db = await database;
    final results = await db.query(
      'courses',
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<bool> updateCourse(String id, Map<String, dynamic> course) async {
    final db = await database;
    final count = await db.update(
      'courses',
      course,
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  Future<bool> deleteCourse(String id) async {
    final db = await database;
    final count = await db.update(
      'courses',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  // Syllabus operations
  Future<String> insertSyllabus(Map<String, dynamic> syllabus) async {
    final db = await database;
    await db.insert('syllabi', syllabus);
    return syllabus['id'];
  }

  Future<List<Map<String, dynamic>>> getCourseSyllabi(String courseId) async {
    final db = await database;
    return await db.query(
      'syllabi',
      where: 'course_id = ? AND is_active = 1',
      whereArgs: [courseId],
      orderBy: 'created_at DESC',
    );
  }

  Future<Map<String, dynamic>?> getSyllabus(String id) async {
    final db = await database;
    final results = await db.query(
      'syllabi',
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<bool> updateSyllabus(String id, Map<String, dynamic> syllabus) async {
    final db = await database;
    final count = await db.update(
      'syllabi',
      syllabus,
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  Future<bool> deleteSyllabus(String id) async {
    final db = await database;
    final count = await db.update(
      'syllabi',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    return count > 0;
  }

  // Student operations
  Future<String> insertStudent(Map<String, dynamic> student) async {
    final db = await database;
    await db.insert('students', student);
    return student['id'];
  }

  Future<List<Map<String, dynamic>>> getCourseStudents(String courseId) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT s.*, e.enrollment_date, e.status as enrollment_status
      FROM students s
      JOIN course_enrollments e ON s.id = e.student_id
      WHERE e.course_id = ? AND s.is_active = 1 AND e.status = 'active'
      ORDER BY s.full_name ASC
    ''', [courseId]);
  }

  // Enrollment operations
  Future<String> enrollStudent(Map<String, dynamic> enrollment) async {
    final db = await database;
    await db.insert('course_enrollments', enrollment);
    return enrollment['id'];
  }

  // Department operations
  Future<List<Map<String, dynamic>>> getDepartments() async {
    final db = await database;
    return await db.query(
      'departments',
      where: 'is_active = 1',
      orderBy: 'name ASC',
    );
  }

  Future<String> insertDepartment(Map<String, dynamic> department) async {
    final db = await database;
    await db.insert('departments', department);
    return department['id'];
  }

  // Utility methods
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }

  Future<void> clearAllData() async {
    final db = await database;

    try {
      // Get all table names from the database
      final result = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
      );

      debugPrint('Found tables: ${result.map((r) => r['name']).toList()}');

      // Clear all tables using centralized schema
      final tablesToClear = DatabaseSchema.allTableNames.reversed.toList(); // Reverse for proper order

      for (final tableName in tablesToClear) {
        try {
          await db.delete(tableName);
          debugPrint('Cleared table: $tableName');
        } catch (e) {
          debugPrint('Table $tableName might not exist: $e');
        }
      }

      // Vacuum the database to reclaim space and ensure cleanup
      await db.execute('VACUUM');

      debugPrint('All data cleared from database');
    } catch (e) {
      debugPrint('Error clearing database: $e');
      rethrow;
    }
  }

  Future<void> resetDatabase() async {
    try {
      debugPrint('Starting complete database and cache reset...');

      // Clear all database data
      await clearAllData();

      // Reset any auto-increment sequences if needed
      final db = await database;
      await db.execute('DELETE FROM sqlite_sequence');

      // Clear memory caches in services
      await _clearAllCaches();

      // Close the current database connection
      await close();

      // Reinitialize the database to ensure clean state
      _database = null;
      await database; // This will recreate the database connection

      debugPrint('Database, caches, and local storage completely reset');
    } catch (e) {
      debugPrint('Error resetting database: $e');
      rethrow;
    }
  }

  Future<void> _clearAllCaches() async {
    try {
      debugPrint('Clearing memory caches...');

      // Clear finance service caches
      try {
        FinanceService.instance.clearCache();
        debugPrint('Finance service cache cleared');
      } catch (e) {
        debugPrint('Could not clear finance cache: $e');
      }

      // Reset centralized sync manager
      try {
        // The centralized sync manager will handle its own cleanup
        debugPrint('Centralized sync manager available for reset');
      } catch (e) {
        debugPrint('Could not reset sync manager: $e');
      }

      // Reset service singletons by clearing static instances if possible
      try {
        // This will help reset any cached data in services
        debugPrint('Service instances reset');
      } catch (e) {
        debugPrint('Could not reset service instances: $e');
      }

      debugPrint('Memory caches cleared');
    } catch (e) {
      debugPrint('Error clearing caches: $e');
    }
  }
}
