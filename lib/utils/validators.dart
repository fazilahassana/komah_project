class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(r'^[\w.\-+]+@[\w\-]+(\.[\w\-]+)+$');
  // 08xxxxxxxx atau 62xxxxxxxx, total 10-13 digit
  static final RegExp _phoneRegex = RegExp(r'^(08|62)\d{8,11}$');
  static final RegExp _nameRegex = RegExp(r"^[a-zA-Z\s.'\-]+$");

  static String _cleanPhone(String v) => v.replaceAll(RegExp(r'[\s\-+]'), '');

  static bool isEmail(String v) => _emailRegex.hasMatch(v.trim());
  static bool isPhone(String v) => _phoneRegex.hasMatch(_cleanPhone(v));

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Nama lengkap wajib diisi.';
    if (v.length < 3) return 'Nama minimal 3 karakter.';
    if (!_nameRegex.hasMatch(v)) return 'Nama hanya boleh berisi huruf.';
    return null;
  }

  static String? identifier(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Nomor HP atau email wajib diisi.';
    if (isEmail(v) || isPhone(v)) return null;
    if (v.contains('@')) return 'Format email tidak valid.';
    if (RegExp(r'^[\d\s\-+]+$').hasMatch(v)) {
      return 'Nomor HP tidak valid (contoh: 081234567890).';
    }
    return 'Masukkan email atau nomor HP yang valid.';
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Kata sandi wajib diisi.';
    if (v.length < 8) return 'Kata sandi minimal 8 karakter.';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Kata sandi harus mengandung huruf dan angka.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final v = value ?? '';
    if (v.isEmpty) return 'Verifikasi kata sandi wajib diisi.';
    if (v != original) return 'Kata sandi tidak cocok.';
    return null;
  }

  static String? requiredField(
    String? value, {
    String fieldName = 'Field ini',
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName wajib diisi';
    }
    return null;
  }

  static String? validateLabel(String? value) {
    final error = requiredField(value, fieldName: 'Label alamat');
    if (error != null) return '$error.';
    return null;
  }

  static String? validateAlamat(String? value) {
    final error = requiredField(value, fieldName: 'Alamat');
    if (error != null) return '$error.';
    return null;
  }

  static String? email(String? value) {
    final requiredError = requiredField(value, fieldName: 'Email');
    if (requiredError != null) return requiredError;
    if (!_emailRegex.hasMatch(value!.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? minLength(
    String? value,
    int min, {
    String fieldName = 'Field ini',
  }) {
    final requiredError = requiredField(value, fieldName: fieldName);
    if (requiredError != null) return requiredError;
    if (value!.trim().length < min) {
      return '$fieldName minimal $min karakter';
    }
    return null;
  }

  static String? rating(String? value) {
    final requiredError = requiredField(value, fieldName: 'Rating');
    if (requiredError != null) return requiredError;
    final number = int.tryParse(value!.trim());
    if (number == null) return 'Rating harus berupa angka';
    if (number < 1 || number > 5) return 'Rating harus di antara 1 sampai 5';
    return null;
  }

  static final RegExp _gmailRegex = RegExp(
    r'^[a-z0-9._+\-]+@gmail\.com$',
    caseSensitive: false,
  );
  static final RegExp _letterRegex = RegExp(r'[A-Za-z]');
  static final RegExp _digitRegex = RegExp(r'[0-9]');
  static final RegExp _onlyDigitsRegex = RegExp(r'^[0-9]+$');
  static final RegExp _specialRegex = RegExp(r'[^A-Za-z0-9]');

  static String? emailOrPhone(String? value) {
    final input = (value ?? '').trim();
    if (input.isEmpty) return 'Nomor HP atau email wajib diisi';
    final isEmailInput = input.contains('@') || _letterRegex.hasMatch(input);
    if (isEmailInput) {
      if (!_gmailRegex.hasMatch(input)) {
        return 'Email harus menggunakan @gmail.com (contoh: nama@gmail.com)';
      }
      return null;
    }
    if (!_onlyDigitsRegex.hasMatch(input)) {
      return 'Nomor HP hanya boleh berisi angka';
    }
    if (input.length < 11) return 'Nomor HP minimal 11 angka';
    if (input.length > 15) return 'Nomor HP maksimal 15 angka';
    return null;
  }

  static String? strongPassword(String? value) {
    final pwd = value ?? '';
    if (pwd.isEmpty) return 'Kata sandi wajib diisi';
    if (pwd.length < 8) return 'Kata sandi minimal 8 karakter';
    if (pwd.length > 16) return 'Kata sandi maksimal 16 karakter';
    if (!_letterRegex.hasMatch(pwd)) return 'Kata sandi harus mengandung huruf';
    if (!_digitRegex.hasMatch(pwd)) return 'Kata sandi harus mengandung angka';
    if (!_specialRegex.hasMatch(pwd)) {
      return 'Kata sandi harus mengandung karakter unik (contoh: @, #, !)';
    }
    return null;
  }
}
