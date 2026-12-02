import 'package:flutter/services.dart';

/// Student ID format: 2 digits - 4 digits - 3 digits (example 24-7804-474).
class StudentId {
  static final RegExp _pattern = RegExp(r'^\d{2}-\d{4}-\d{3}$');

  static bool isValid(String id) => _pattern.hasMatch(id.trim());

  /// Returns an error message, or null if the ID is fine.
  static String? validate(String? value) {
    final id = (value ?? '').trim();
    if (id.isEmpty) return 'Enter your student ID to continue';
    if (!_pattern.hasMatch(id)) {
      return 'Use the format 24-1234-567 (digits only)';
    }
    return null;
  }
}

/// Lets the user type digits only and adds the dashes automatically.
class StudentIdFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.length > 9 ? digits.substring(0, 9) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      if (i == 2 || i == 6) buffer.write('-');
      buffer.write(capped[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}