import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'database_service.dart';
import '../models/teacher_profile.dart';
import '../models/teacher.dart';
import '../models/teacher_with_profile.dart';

class ProfileService {
  static final ProfileService _instance = ProfileService._internal();
  factory ProfileService() => _instance;
  ProfileService._internal();

  static ProfileService get instance => _instance;

  final DatabaseService _db = DatabaseService.instance;

  // Tables are now managed by DatabaseService using centralized schema
  // No need to create tables here - they're created automatically

  /// Get combined teacher with profile data - THIS IS THE PREFERRED METHOD
  /// Use this instead of separate getProfile() calls for UI display
  Future<TeacherWithProfile?> getTeacherWithProfile(String teacherId) async {
    final db = await _db.database;

    try {
      // Get teacher data
      final teacherMaps = await db.query(
        'teachers',
        where: 'id = ?',
        whereArgs: [teacherId],
        limit: 1,
      );

      if (teacherMaps.isEmpty) return null;

      final teacher = Teacher.fromMap(teacherMaps.first);

      // Get profile data (optional)
      final profile = await getProfile(teacherId);

      return TeacherWithProfile(
        teacher: teacher,
        profile: profile,
      );
    } catch (e) {
      debugPrint('Error getting teacher with profile: $e');
      return null;
    }
  }

  /// Get teacher data only (without profile)
  Future<Teacher?> getTeacher(String teacherId) async {
    final db = await _db.database;

    try {
      final maps = await db.query(
        'teachers',
        where: 'id = ?',
        whereArgs: [teacherId],
        limit: 1,
      );

      if (maps.isEmpty) return null;

      return Teacher.fromMap(maps.first);
    } catch (e) {
      debugPrint('Error getting teacher: $e');
      return null;
    }
  }

  Future<TeacherProfile?> getProfile(String teacherId) async {
    final db = await _db.database;

    try {
      debugPrint('📝 ProfileService: Loading profile for teacher $teacherId');
      final maps = await db.query(
        'teacher_profiles',
        where: 'teacher_id = ?',
        whereArgs: [teacherId],
        limit: 1,
      );

      if (maps.isEmpty) {
        debugPrint('⚠️ ProfileService: No profile found for teacher $teacherId');
        return null;
      }

      final profileMap = maps.first;
      debugPrint('✅ ProfileService: Found profile data with ${profileMap.keys.length} fields');

      final education = await _getEducation(teacherId);
      final experience = await _getExperience(teacherId);
      debugPrint('📚 ProfileService: Loaded ${education.length} education, ${experience.length} experience records');

      // Ensure created_at and updated_at are strings (SQLite might return them as strings already, but ensure proper format)
      final createdAt = profileMap['created_at'];
      final updatedAt = profileMap['updated_at'];

      return TeacherProfile.fromMap({
        ...profileMap,
        'created_at': createdAt is String ? createdAt : DateTime.now().toIso8601String(),
        'updated_at': updatedAt is String ? updatedAt : DateTime.now().toIso8601String(),
        'contact': profileMap['contact_data'] != null
            ? jsonDecode(profileMap['contact_data'] as String)
            : {},
        'home_address': profileMap['home_address_data'] != null
            ? jsonDecode(profileMap['home_address_data'] as String)
            : null,
        'work_address': profileMap['work_address_data'] != null
            ? jsonDecode(profileMap['work_address_data'] as String)
            : null,
        'education': education.map((e) => e.toMap()).toList(),
        'experience': experience.map((e) => e.toMap()).toList(),
        'settings': profileMap['settings_data'] != null
            ? jsonDecode(profileMap['settings_data'] as String)
            : {},
        'preferences': profileMap['preferences_data'] != null
            ? jsonDecode(profileMap['preferences_data'] as String)
            : {},
      });
    } catch (e, stackTrace) {
      debugPrint('❌ Error getting profile: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    }
  }

  Future<String> createProfile(TeacherProfile profile) async {
    final db = await _db.database;

    try {
      await db.transaction((txn) async {
        final profileMap = profile.toMap();

        await txn.insert(
            'teacher_profiles',
            {
              ...profileMap,
              'contact_data': jsonEncode(profile.contact.toMap()),
              'home_address_data': profile.homeAddress != null
                  ? jsonEncode(profile.homeAddress!.toMap())
                  : null,
              'work_address_data': profile.workAddress != null
                  ? jsonEncode(profile.workAddress!.toMap())
                  : null,
              'education_data':
                  jsonEncode(profile.education.map((e) => e.toMap()).toList()),
              'experience_data':
                  jsonEncode(profile.experience.map((e) => e.toMap()).toList()),
              'settings_data': jsonEncode(profile.settings),
              'preferences_data': jsonEncode(profile.preferences),
            }..removeWhere((key, value) => [
                  'contact',
                  'home_address',
                  'work_address',
                  'education',
                  'experience',
                  'settings',
                  'preferences'
                ].contains(key)));

        for (final education in profile.education) {
          await _createEducation(txn, education, profile.teacherId);
        }

        for (final experience in profile.experience) {
          await _createExperience(txn, experience, profile.teacherId);
        }
      });

      await _updateProfileCompletion(profile.teacherId);
      debugPrint('Profile created: ${profile.teacherId}');
      return profile.teacherId;
    } catch (e) {
      debugPrint('Error creating profile: $e');
      rethrow;
    }
  }

  Future<bool> updateProfile(TeacherProfile profile) async {
    final db = await _db.database;

    try {
      await db.transaction((txn) async {
        final profileMap = profile.toMap();
        debugPrint('Updating profile with data: ${profileMap.keys}');

        final updateData = {
          ...profileMap,
          'contact_data': jsonEncode(profile.contact.toMap()),
          'home_address_data': profile.homeAddress != null
              ? jsonEncode(profile.homeAddress!.toMap())
              : null,
          'work_address_data': profile.workAddress != null
              ? jsonEncode(profile.workAddress!.toMap())
              : null,
          'education_data':
              jsonEncode(profile.education.map((e) => e.toMap()).toList()),
          'experience_data':
              jsonEncode(profile.experience.map((e) => e.toMap()).toList()),
          'settings_data': jsonEncode(profile.settings),
          'preferences_data': jsonEncode(profile.preferences),
          'updated_at': DateTime.now().toIso8601String(),
          'last_profile_update': DateTime.now().toIso8601String(),
        }..removeWhere((key, value) => [
              'contact',
              'home_address',
              'work_address',
              'education',
              'experience',
              'settings',
              'preferences'
            ].contains(key));

        debugPrint('Final update data keys: ${updateData.keys}');

        // Check if profile exists
        final existingProfile = await txn.query(
          'teacher_profiles',
          where: 'teacher_id = ?',
          whereArgs: [profile.teacherId],
          limit: 1,
        );

        int count;
        if (existingProfile.isEmpty) {
          // Profile doesn't exist, insert it
          debugPrint('Profile not found, creating new profile for: ${profile.teacherId}');
          updateData['created_at'] = DateTime.now().toIso8601String();
          await txn.insert('teacher_profiles', updateData);
          count = 1;
        } else {
          // Profile exists, update it
          count = await txn.update(
            'teacher_profiles',
            updateData,
            where: 'teacher_id = ?',
            whereArgs: [profile.teacherId],
          );
        }

        debugPrint('Upsert count: $count');

        // Delete and recreate education and experience records
        await txn.delete('teacher_education',
            where: 'teacher_id = ?', whereArgs: [profile.teacherId]);
        await txn.delete('teacher_experience',
            where: 'teacher_id = ?', whereArgs: [profile.teacherId]);

        for (final education in profile.education) {
          await _createEducation(txn, education, profile.teacherId);
        }

        for (final experience in profile.experience) {
          await _createExperience(txn, experience, profile.teacherId);
        }
      });

      await _updateProfileCompletion(profile.teacherId);
      debugPrint('Profile saved successfully (upsert)');
      return true;
    } catch (e) {
      debugPrint('Error saving profile: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
      return false;
    }
  }

  Future<bool> deleteProfile(String teacherId) async {
    final db = await _db.database;

    try {
      await db.transaction((txn) async {
        await txn.delete('teacher_education',
            where: 'teacher_id = ?', whereArgs: [teacherId]);
        await txn.delete('teacher_experience',
            where: 'teacher_id = ?', whereArgs: [teacherId]);
        await txn.delete('profile_images',
            where: 'teacher_id = ?', whereArgs: [teacherId]);

        final count = await txn.delete(
          'teacher_profiles',
          where: 'teacher_id = ?',
          whereArgs: [teacherId],
        );

        if (count == 0) {
          throw Exception('Profile not found');
        }
      });

      return true;
    } catch (e) {
      debugPrint('Error deleting profile: $e');
      return false;
    }
  }

  Future<List<Education>> _getEducation(String teacherId) async {
    final db = await _db.database;

    final maps = await db.query(
      'teacher_education',
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
      orderBy: 'graduation_date DESC',
    );

    return maps.map((map) => Education.fromMap(map)).toList();
  }

  Future<List<Experience>> _getExperience(String teacherId) async {
    final db = await _db.database;

    final maps = await db.query(
      'teacher_experience',
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
      orderBy: 'start_date DESC',
    );

    return maps.map((map) => Experience.fromMap(map)).toList();
  }

  Future<void> _createEducation(
      dynamic txn, Education education, String teacherId) async {
    await txn.insert('teacher_education', {
      ...education.toMap(),
      'teacher_id': teacherId,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _createExperience(
      dynamic txn, Experience experience, String teacherId) async {
    await txn.insert('teacher_experience', {
      ...experience.toMap(),
      'teacher_id': teacherId,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Education> addEducation(String teacherId, Education education) async {
    final db = await _db.database;

    await _createEducation(db, education, teacherId);
    await _updateProfileCompletion(teacherId);

    debugPrint('Education added for teacher: $teacherId');
    return education;
  }

  Future<bool> updateEducation(Education education) async {
    final db = await _db.database;

    final count = await db.update(
      'teacher_education',
      {
        ...education.toMap(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [education.id],
    );

    return count > 0;
  }

  Future<bool> deleteEducation(String educationId) async {
    final db = await _db.database;

    final count = await db.delete(
      'teacher_education',
      where: 'id = ?',
      whereArgs: [educationId],
    );

    return count > 0;
  }

  Future<Experience> addExperience(
      String teacherId, Experience experience) async {
    final db = await _db.database;

    await _createExperience(db, experience, teacherId);
    await _updateProfileCompletion(teacherId);

    debugPrint('Experience added for teacher: $teacherId');
    return experience;
  }

  Future<bool> updateExperience(Experience experience) async {
    final db = await _db.database;

    final count = await db.update(
      'teacher_experience',
      {
        ...experience.toMap(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [experience.id],
    );

    return count > 0;
  }

  Future<bool> deleteExperience(String experienceId) async {
    final db = await _db.database;

    final count = await db.delete(
      'teacher_experience',
      where: 'id = ?',
      whereArgs: [experienceId],
    );

    return count > 0;
  }

  Future<bool> updateProfileImage(String teacherId, String imagePath,
      {String? imageUrl}) async {
    final db = await _db.database;

    try {
      await db.transaction((txn) async {
        await txn.delete('profile_images',
            where: 'teacher_id = ?', whereArgs: [teacherId]);

        await txn.insert('profile_images', {
          'teacher_id': teacherId,
          'image_path': imagePath,
          'image_url': imageUrl,
          'uploaded_at': DateTime.now().toIso8601String(),
        });

        await txn.update(
          'teacher_profiles',
          {
            'profile_image_url': imageUrl ?? imagePath,
            'updated_at': DateTime.now().toIso8601String(),
          },
          where: 'teacher_id = ?',
          whereArgs: [teacherId],
        );
      });

      await _updateProfileCompletion(teacherId);
      return true;
    } catch (e) {
      debugPrint('Error updating profile image: $e');
      return false;
    }
  }

  Future<String?> getProfileImagePath(String teacherId) async {
    final db = await _db.database;

    final maps = await db.query(
      'profile_images',
      columns: ['image_path'],
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
      limit: 1,
    );

    return maps.isNotEmpty ? maps.first['image_path'] as String? : null;
  }

  Future<bool> updatePrivacySettings(
    String teacherId, {
    bool? isPublic,
    bool? allowStudentContact,
    bool? showContactInfo,
    bool? showPersonalInfo,
  }) async {
    final db = await _db.database;

    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (isPublic != null) updates['is_public'] = isPublic ? 1 : 0;
    if (allowStudentContact != null) {
      updates['allow_student_contact'] = allowStudentContact ? 1 : 0;
    }
    if (showContactInfo != null) {
      updates['show_contact_info'] = showContactInfo ? 1 : 0;
    }
    if (showPersonalInfo != null) {
      updates['show_personal_info'] = showPersonalInfo ? 1 : 0;
    }

    if (updates.length == 1) return true; // Only updated_at, no changes

    final count = await db.update(
      'teacher_profiles',
      updates,
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
    );

    return count > 0;
  }

  Future<bool> updateSettings(
      String teacherId, Map<String, dynamic> settings) async {
    final db = await _db.database;

    final count = await db.update(
      'teacher_profiles',
      {
        'settings_data': jsonEncode(settings),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
    );

    return count > 0;
  }

  Future<bool> updatePreferences(
      String teacherId, Map<String, dynamic> preferences) async {
    final db = await _db.database;

    final count = await db.update(
      'teacher_profiles',
      {
        'preferences_data': jsonEncode(preferences),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
    );

    return count > 0;
  }

  Future<Map<String, dynamic>?> getSettings(String teacherId) async {
    final db = await _db.database;

    final maps = await db.query(
      'teacher_profiles',
      columns: ['settings_data'],
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
      limit: 1,
    );

    if (maps.isEmpty) return null;

    final settingsData = maps.first['settings_data'] as String?;
    return settingsData != null ? jsonDecode(settingsData) : {};
  }

  Future<Map<String, dynamic>?> getPreferences(String teacherId) async {
    final db = await _db.database;

    final maps = await db.query(
      'teacher_profiles',
      columns: ['preferences_data'],
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
      limit: 1,
    );

    if (maps.isEmpty) return null;

    final preferencesData = maps.first['preferences_data'] as String?;
    return preferencesData != null ? jsonDecode(preferencesData) : {};
  }

  Future<List<TeacherProfile>> getPublicProfiles({
    String? departmentFilter,
    String? specializationFilter,
    int? limit,
    int? offset,
  }) async {
    final db = await _db.database;

    String whereClause = 'is_public = 1';
    List<dynamic> whereArgs = [];

    if (departmentFilter != null) {
      final profile = await getProfile(departmentFilter);
      if (profile != null) {
        whereClause += ' AND teaching_subjects LIKE ?';
        whereArgs.add('%$departmentFilter%');
      }
    }

    if (specializationFilter != null) {
      whereClause += ' AND specializations LIKE ?';
      whereArgs.add('%$specializationFilter%');
    }

    final maps = await db.query(
      'teacher_profiles',
      where: whereClause,
      whereArgs: whereArgs,
      limit: limit,
      offset: offset,
      orderBy: 'last_profile_update DESC, created_at DESC',
    );

    final profiles = <TeacherProfile>[];
    for (final profileMap in maps) {
      final teacherId = profileMap['teacher_id'] as String;
      final profile = await getProfile(teacherId);
      if (profile != null) {
        profiles.add(profile);
      }
    }

    return profiles;
  }

  Future<List<Map<String, dynamic>>> getProfileStats() async {
    final db = await _db.database;

    final totalProfiles =
        await db.rawQuery('SELECT COUNT(*) as count FROM teacher_profiles');
    final publicProfiles = await db.rawQuery(
        'SELECT COUNT(*) as count FROM teacher_profiles WHERE is_public = 1');
    final completeProfiles = await db.rawQuery(
        'SELECT COUNT(*) as count FROM teacher_profiles WHERE profile_completion_score >= 80.0');
    final recentUpdates = await db.rawQuery('''
      SELECT COUNT(*) as count FROM teacher_profiles
      WHERE last_profile_update > datetime('now', '-7 days')
    ''');

    return [
      {
        'label': 'Total Profiles',
        'value': totalProfiles.first['count'],
        'icon': 'person',
        'color': 'blue',
      },
      {
        'label': 'Public Profiles',
        'value': publicProfiles.first['count'],
        'icon': 'public',
        'color': 'green',
      },
      {
        'label': 'Complete Profiles',
        'value': completeProfiles.first['count'],
        'icon': 'check_circle',
        'color': 'orange',
      },
      {
        'label': 'Recent Updates',
        'value': recentUpdates.first['count'],
        'icon': 'update',
        'color': 'purple',
      },
    ];
  }

  Future<TeacherProfile?> searchProfile(String query) async {
    final db = await _db.database;

    final maps = await db.query(
      'teacher_profiles',
      where: '''
        first_name LIKE ? OR
        last_name LIKE ? OR
        preferred_name LIKE ? OR
        display_name LIKE ? OR
        employee_id = ? OR
        teaching_subjects LIKE ? OR
        specializations LIKE ?
      ''',
      whereArgs: [
        '%$query%',
        '%$query%',
        '%$query%',
        '%$query%',
        query,
        '%$query%',
        '%$query%',
      ],
      limit: 1,
    );

    if (maps.isEmpty) return null;

    final teacherId = maps.first['teacher_id'] as String;
    return await getProfile(teacherId);
  }

  Future<void> _updateProfileCompletion(String teacherId) async {
    final profile = await getProfile(teacherId);
    if (profile == null) return;

    final db = await _db.database;
    await db.update(
      'teacher_profiles',
      {
        'profile_completion_score': profile.completionPercentage,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
    );
  }

  Future<TeacherProfile> createDefaultProfile(
      String teacherId, String fullName, String email) async {
    try {
      debugPrint(
          'Creating default profile for $teacherId with name: $fullName');

      // Get teacher data from the teachers table
      final db = await _db.database;
      final teacherMaps = await db.query(
        'teachers',
        where: 'id = ?',
        whereArgs: [teacherId],
        limit: 1,
      );

      if (teacherMaps.isEmpty) {
        debugPrint('Teacher not found in database, using provided data');
      }

      final teacherData = teacherMaps.isNotEmpty ? teacherMaps.first : null;

      // Use actual teacher data if available, fallback to provided parameters
      final actualFullName = teacherData?['full_name'] as String? ?? fullName;
      final actualEmail = teacherData?['email'] as String? ?? email;
      final actualBio = teacherData?['bio'] as String?;
      final actualDepartment = teacherData?['department'] as String?;
      final actualProfileImage = teacherData?['profile_image_path'] as String?;

      final nameParts = actualFullName.split(' ');
      final firstName = nameParts.isNotEmpty ? nameParts.first : '';
      final lastName = nameParts.length > 1 ? nameParts.last : '';
      final middleName = nameParts.length > 2
          ? nameParts.sublist(1, nameParts.length - 1).join(' ')
          : null;

      final now = DateTime.now();
      final profile = TeacherProfile(
        teacherId: teacherId,
        firstName: firstName,
        lastName: lastName,
        middleName: middleName,
        displayName: actualFullName,
        personalStatement: actualBio,
        profileImageUrl: actualProfileImage,
        contact: Contact(
          workEmail: actualEmail,
          personalEmail: actualEmail,
        ),
        employmentStatus: EmploymentStatus.fullTime,
        // If we have department info, add it to teaching subjects
        teachingSubjects: actualDepartment != null ? [actualDepartment] : [],
        isPublic: true,
        allowStudentContact: true,
        showContactInfo: true,
        showPersonalInfo: false,
        createdAt: now,
        updatedAt: now,
      );

      // Use updateProfile instead of createProfile to avoid overwriting existing profiles
      // updateProfile now handles upsert (insert if not exists, update if exists)
      await updateProfile(profile);
      debugPrint('Default profile saved successfully from teacher data (upsert)');
      return profile;
    } catch (e) {
      debugPrint('Error creating default profile: $e');
      rethrow;
    }
  }

}
