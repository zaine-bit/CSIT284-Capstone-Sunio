import 'package:shared_preferences/shared_preferences.dart';

import '../utils/student_id.dart';

/// Remembers the student ID so a browser refresh keeps you in the menu.
class SessionService {
  static const _key = 'student_id';

  static Future<String?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_key);
    return (id != null && StudentId.isValid(id)) ? id : null;
  }

  static Future<void> save(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, id);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}