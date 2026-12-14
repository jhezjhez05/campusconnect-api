import 'package:hive_flutter/hive_flutter.dart';
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/student_model.dart';

class StudentLocalDataSource {
  static const _boxName = 'students_cache';
  static const _keyName = 'students_cache_encryption_key';
  static const _secureStorage = FlutterSecureStorage();

  // OPEN HIVE BOX

  Future<Box<StudentModel>> _box() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final userJson = prefs.getString('user_data');
    final user = userJson == null
        ? null
        : jsonDecode(userJson) as Map<String, dynamic>;
    if (token == null || token.isEmpty || user?['role'] != 'admin') {
      await clearCache();
      throw StateError('Administrator access is required for student data.');
    }

    return _openEncryptedBox();
  }

  Future<void> clearCache() async {
    final box = await _openEncryptedBox();
    await box.clear();
  }

  Future<Box<StudentModel>> _openEncryptedBox() async {
    final existingKey = await _secureStorage.read(key: _keyName);

    if (existingKey == null) {
      final legacyBox = Hive.isBoxOpen(_boxName)
          ? Hive.box<StudentModel>(_boxName)
          : await Hive.openBox<StudentModel>(_boxName);
      await legacyBox.clear();
      await legacyBox.close();

      final random = Random.secure();
      final key = List<int>.generate(32, (_) => random.nextInt(256));
      final encodedKey = base64UrlEncode(key);
      await _secureStorage.write(key: _keyName, value: encodedKey);
    }

    final key = await _secureStorage.read(key: _keyName);
    if (key == null) {
      throw StateError('Could not access encrypted student cache key.');
    }

    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box<StudentModel>(_boxName);
    }

    return Hive.openBox<StudentModel>(
      _boxName,
      encryptionCipher: HiveAesCipher(base64Url.decode(key)),
    );
  }

  // GET CACHED STUDENTS

  Future<List<StudentModel>> getCachedStudents() async {
    final box = await _box();

    return box.values.toList();
  }

  // CACHE STUDENTS

  Future<void> cacheStudents(List<StudentModel> students) async {
    final box = await _box();

    await box.clear();

    final map = {for (final s in students) s.id: s};

    await box.putAll(map);
  }

  // ADD OR UPDATE CACHED STUDENT

  Future<void> putStudent(StudentModel student) async {
    final box = await _box();

    await box.put(student.id, student);
  }

  // REMOVE CACHED STUDENT

  Future<void> removeStudent(int id) async {
    final box = await _box();

    await box.delete(id);
  }
}
