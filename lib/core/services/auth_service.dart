import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../models/teacher.dart';
import 'database_service.dart';
import 'local_storage_service.dart';

enum AuthResult {
  success,
  userNotFound,
  wrongPassword,
  userExists,
  invalidInput,
  error
}

class AuthResponse {
  final AuthResult result;
  final Teacher? teacher;
  final String message;

  AuthResponse({
    required this.result,
    this.teacher,
    required this.message,
  });

  bool get isSuccess => result == AuthResult.success;
}

class AuthService {
  static AuthService? _instance;
  final DatabaseService _databaseService;
  final LocalStorageService _localStorage;
  Teacher? _currentTeacher;

  AuthService._({
    required DatabaseService databaseService,
    required LocalStorageService localStorage,
  })  : _databaseService = databaseService,
        _localStorage = localStorage;

  static AuthService get instance {
    _instance ??= AuthService._(
      databaseService: DatabaseService.instance,
      localStorage: LocalStorageService.instance,
    );
    return _instance!;
  }

  // Hash password using SHA256
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Register new teacher
  Future<AuthResponse> register({
    required String username,
    required String fullName,
    required String university,
    required String password,
    String? email,
    String? bio,
    String? department,
  }) async {
    try {
      // Validate input
      if (username.trim().isEmpty ||
          fullName.trim().isEmpty ||
          university.trim().isEmpty ||
          password.isEmpty) {
        return AuthResponse(
          result: AuthResult.invalidInput,
          message: 'Please fill in all required fields',
        );
      }

      if (password.length < 6) {
        return AuthResponse(
          result: AuthResult.invalidInput,
          message: 'Password must be at least 6 characters long',
        );
      }

      // Check if username already exists
      final existingUser = await _databaseService
          .getTeacherByUsername(username.trim().toLowerCase());
      if (existingUser != null) {
        return AuthResponse(
          result: AuthResult.userExists,
          message:
              'Username already exists. Please choose a different username.',
        );
      }

      // Check if email already exists (if provided)
      if (email != null && email.trim().isNotEmpty) {
        final existingEmail = await _databaseService
            .getTeacherByEmail(email.trim().toLowerCase());
        if (existingEmail != null) {
          return AuthResponse(
            result: AuthResult.userExists,
            message: 'Email already exists. Please use a different email.',
          );
        }
      }

      // Create new teacher
      final teacherId = const Uuid().v4();
      final now = DateTime.now();
      final hashedPassword = _hashPassword(password);

      final teacherData = {
        'id': teacherId,
        'username': username.trim().toLowerCase(),
        'email': email?.trim().toLowerCase(),
        'full_name': fullName.trim(),
        'bio': bio?.trim(),
        'university': university.trim(),
        'department': department?.trim(),
        'password_hash': hashedPassword,
        'profile_image_path': null,
        'is_active': 1,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      };

      await _databaseService.insertTeacher(teacherData);

      // Create teacher object
      final teacher = Teacher.fromMap(teacherData);
      _currentTeacher = teacher;

      // Save session
      await _localStorage.setCurrentTeacherId(teacherId);

      debugPrint('Teacher registered successfully: ${teacher.username}');

      return AuthResponse(
        result: AuthResult.success,
        teacher: teacher,
        message: 'Registration successful! Welcome, ${teacher.fullName}!',
      );
    } catch (e) {
      debugPrint('Registration error: $e');
      return AuthResponse(
        result: AuthResult.error,
        message: 'Registration failed. Please try again.',
      );
    }
  }

  // Login existing teacher
  Future<AuthResponse> login({
    required String username,
    required String password,
    bool rememberMe = false,
  }) async {
    try {
      // Validate input
      if (username.trim().isEmpty || password.isEmpty) {
        return AuthResponse(
          result: AuthResult.invalidInput,
          message: 'Please enter both username and password',
        );
      }

      // Find teacher by username
      final teacherData = await _databaseService
          .getTeacherByUsername(username.trim().toLowerCase());
      if (teacherData == null) {
        return AuthResponse(
          result: AuthResult.userNotFound,
          message:
              'Username not found. Please check your username or register a new account.',
        );
      }

      // Verify password
      final hashedPassword = _hashPassword(password);
      if (teacherData['password_hash'] != hashedPassword) {
        return AuthResponse(
          result: AuthResult.wrongPassword,
          message: 'Incorrect password. Please try again.',
        );
      }

      // Check if account is active
      if ((teacherData['is_active'] as int) != 1) {
        return AuthResponse(
          result: AuthResult.error,
          message: 'Account is deactivated. Please contact support.',
        );
      }

      // Create teacher object
      final teacher = Teacher.fromMap(teacherData);
      _currentTeacher = teacher;

      // Save session
      await _localStorage.setCurrentTeacherId(teacher.id);

      // Save remember me preference
      if (rememberMe) {
        await _localStorage.setRememberLogin(true);
        await _localStorage
            .setRememberedUsername(username.trim().toLowerCase());
      } else {
        await _localStorage.setRememberLogin(false);
        await _localStorage.remove('remembered_username');
      }

      debugPrint('Teacher logged in successfully: ${teacher.username}');

      return AuthResponse(
        result: AuthResult.success,
        teacher: teacher,
        message: 'Welcome back, ${teacher.fullName}!',
      );
    } catch (e) {
      debugPrint('Login error: $e');
      return AuthResponse(
        result: AuthResult.error,
        message: 'Login failed. Please try again.',
      );
    }
  }

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    final teacherId = _localStorage.getCurrentTeacherId();
    if (teacherId == null) return false;

    if (_currentTeacher?.id == teacherId) return true;

    // Try to restore teacher from database
    final teacherData = await _databaseService.getTeacher(teacherId);
    if (teacherData != null) {
      _currentTeacher = Teacher.fromMap(teacherData);
      return true;
    }

    // Clear invalid session
    await logout();
    return false;
  }

  // Get current teacher
  Future<Teacher?> getCurrentTeacher() async {
    if (_currentTeacher != null) return _currentTeacher;

    final teacherId = _localStorage.getCurrentTeacherId();
    if (teacherId == null) return null;

    final teacherData = await _databaseService.getTeacher(teacherId);
    if (teacherData != null) {
      _currentTeacher = Teacher.fromMap(teacherData);
      return _currentTeacher;
    }

    return null;
  }

  // Get remembered username
  String? getRememberedUsername() {
    return _localStorage.getRememberedUsername();
  }

  // Check if remember login is enabled
  bool getRememberLogin() {
    return _localStorage.getRememberLogin();
  }

  // Update teacher profile
  Future<AuthResponse> updateProfile({
    String? fullName,
    String? email,
    String? bio,
    String? department,
    String? profileImagePath,
  }) async {
    try {
      if (_currentTeacher == null) {
        return AuthResponse(
          result: AuthResult.error,
          message: 'No user logged in',
        );
      }

      final updateData = <String, dynamic>{
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (fullName != null) updateData['full_name'] = fullName.trim();
      if (email != null) updateData['email'] = email.trim().toLowerCase();
      if (bio != null) updateData['bio'] = bio.trim();
      if (department != null) updateData['department'] = department.trim();
      if (profileImagePath != null)
        updateData['profile_image_path'] = profileImagePath;

      // Check if email is being changed and if it already exists
      if (email != null &&
          email.trim().isNotEmpty &&
          email.trim().toLowerCase() != _currentTeacher!.email) {
        final existingEmail = await _databaseService
            .getTeacherByEmail(email.trim().toLowerCase());
        if (existingEmail != null) {
          return AuthResponse(
            result: AuthResult.userExists,
            message: 'Email already exists. Please use a different email.',
          );
        }
      }

      await _databaseService.updateTeacher(_currentTeacher!.id, updateData);

      // Reload teacher data
      final updatedTeacherData =
          await _databaseService.getTeacher(_currentTeacher!.id);
      if (updatedTeacherData != null) {
        _currentTeacher = Teacher.fromMap(updatedTeacherData);
      }

      return AuthResponse(
        result: AuthResult.success,
        teacher: _currentTeacher,
        message: 'Profile updated successfully',
      );
    } catch (e) {
      debugPrint('Profile update error: $e');
      return AuthResponse(
        result: AuthResult.error,
        message: 'Failed to update profile. Please try again.',
      );
    }
  }

  // Change password
  Future<AuthResponse> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      if (_currentTeacher == null) {
        return AuthResponse(
          result: AuthResult.error,
          message: 'No user logged in',
        );
      }

      if (newPassword.length < 6) {
        return AuthResponse(
          result: AuthResult.invalidInput,
          message: 'New password must be at least 6 characters long',
        );
      }

      // Get current teacher data to verify current password
      final teacherData =
          await _databaseService.getTeacher(_currentTeacher!.id);
      if (teacherData == null) {
        return AuthResponse(
          result: AuthResult.error,
          message: 'Teacher not found',
        );
      }

      // Verify current password
      final hashedCurrentPassword = _hashPassword(currentPassword);
      if (teacherData['password_hash'] != hashedCurrentPassword) {
        return AuthResponse(
          result: AuthResult.wrongPassword,
          message: 'Current password is incorrect',
        );
      }

      // Update password
      final hashedNewPassword = _hashPassword(newPassword);
      final updateData = {
        'password_hash': hashedNewPassword,
        'updated_at': DateTime.now().toIso8601String(),
      };

      await _databaseService.updateTeacher(_currentTeacher!.id, updateData);

      return AuthResponse(
        result: AuthResult.success,
        message: 'Password changed successfully',
      );
    } catch (e) {
      debugPrint('Password change error: $e');
      return AuthResponse(
        result: AuthResult.error,
        message: 'Failed to change password. Please try again.',
      );
    }
  }

  // Logout
  Future<void> logout() async {
    _currentTeacher = null;
    await _localStorage.logout();
    debugPrint('Teacher logged out successfully');
  }

  // Clear all data (for app reset)
  Future<void> clearAllData() async {
    _currentTeacher = null;
    await _localStorage.clearAllUserData();
    await _databaseService.clearAllData();
    debugPrint('All teacher data cleared');
  }
}
