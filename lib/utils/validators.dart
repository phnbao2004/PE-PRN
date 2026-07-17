abstract final class Validators {
  static String? requiredText(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field is required.';
    }
    return null;
  }

  static String? email(String? value) {
    final requiredError = requiredText(value, field: 'Email');
    if (requiredError != null) return requiredError;
    final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailPattern.hasMatch(value!.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    final requiredError = requiredText(value, field: 'Password');
    if (requiredError != null) return requiredError;
    if (value!.length < 6) {
      return 'Password must contain at least 6 characters.';
    }
    return null;
  }

  static String? amount(String? value, {bool allowZero = false}) {
    final requiredError = requiredText(value, field: 'Amount');
    if (requiredError != null) return requiredError;
    final normalized = value!.replaceAll(',', '').trim();
    final parsed = double.tryParse(normalized);
    if (parsed == null || !parsed.isFinite) return 'Enter a valid number.';
    if (allowZero ? parsed < 0 : parsed <= 0) {
      return allowZero
          ? 'Amount cannot be negative.'
          : 'Amount must be greater than zero.';
    }
    return null;
  }
}
