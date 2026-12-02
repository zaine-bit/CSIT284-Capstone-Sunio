import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/student_id.dart';

/// Remembers the student ID and cart so a browser refresh keeps you in place.
class SessionService {
  static const _idKey = 'student_id';
  static String _cartKey(String studentId) => 'cart_$studentId';

  // ---------- student ID ----------
  static Future<String?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_idKey);
    return (id != null && StudentId.isValid(id)) ? id : null;
  }

  static Future<void> save(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_idKey, id);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_idKey);
  }

  // ---------- cart (item id -> quantity) ----------
  static Future<Map<String, int>> loadCart(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cartKey(studentId));
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in decoded.entries)
          if (e.value is int && (e.value as int) > 0) e.key: e.value as int,
      };
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveCart(String studentId, Map<String, int> cart) async {
    final prefs = await SharedPreferences.getInstance();
    if (cart.isEmpty) {
      await prefs.remove(_cartKey(studentId));
    } else {
      await prefs.setString(_cartKey(studentId), jsonEncode(cart));
    }
  }
}