/// Reusable form-field validators, so every form speaks the same language.
class Validators {
  /// Fails when the field is empty.
  static String? required(String? value, {String message = 'Required'}) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  /// A Pakistani mobile number: at least 10 digits, ignoring spaces/symbols.
  static String? phone(String? value) {
    final empty = required(value, message: 'Please enter your phone number');
    if (empty != null) return empty;
    final digits = value!.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) return 'Enter a valid phone number';
    return null;
  }

  /// A password of at least [minLength] characters.
  static String? password(String? value, {int minLength = 6}) {
    final empty = required(value, message: 'Please enter your password');
    if (empty != null) return empty;
    if (value!.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    return null;
  }

  /// A number (integer or decimal). Set [allowZero] to accept 0.
  static String? number(String? value, {bool allowZero = false}) {
    final empty = required(value, message: 'Please enter a number');
    if (empty != null) return empty;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null) return 'Please enter a valid number';
    if (!allowZero && parsed <= 0) return 'Value must be greater than 0';
    return null;
  }
}
