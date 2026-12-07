
class Validators {
  Validators._();

  static String? requiredField(
    String? value, {
    String fieldName = 'Field ini',
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName wajib diisi';
    }
    return null;
  }

  // Validasi label alamat
  static String? validateLabel(String? value) {
    final error = requiredField(value, fieldName: 'Label alamat');
    if (error != null) return '$error.';
    return null;
  }

  // Validasi alamat
  static String? validateAlamat(String? value) {
    final error = requiredField(value, fieldName: 'Alamat');
    if (error != null) return '$error.';
    return null;
  }

  // Validasi email
  static String? email(String? value) {
    final requiredError = requiredField(value, fieldName: 'Email');
    if (requiredError != null) return requiredError;

    final emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

    if (!emailRegex.hasMatch(value!.trim())) {
      return 'Format email tidak valid';
    }

    return null;
  }

  // Validasi password
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi';
    }

    if (value.length < 8) {
      return 'Password minimal 8 karakter';
    }

    return null;
  }

  // Validasi panjang karakter minimum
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

  // Validasi rating 1 sampai 5
  static String? rating(String? value) {
    final requiredError = requiredField(value, fieldName: 'Rating');
    if (requiredError != null) return requiredError;

    final number = int.tryParse(value!.trim());

    if (number == null) {
      return 'Rating harus berupa angka';
    }

    if (number < 1 || number > 5) {
      return 'Rating harus di antara 1 sampai 5';
    }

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

  /// Validasi satu field untuk Nomor HP ATAU Email (Gmail).
  static String? emailOrPhone(String? value) {
    final input = (value ?? '').trim();

    if (input.isEmpty) {
      return 'Nomor HP atau email wajib diisi';
    }

    final isEmail = input.contains('@') || _letterRegex.hasMatch(input);

    if (isEmail) {
      if (!_gmailRegex.hasMatch(input)) {
        return 'Email harus menggunakan @gmail.com (contoh: nama@gmail.com)';
      }
      return null;
    }

    // Dianggap nomor HP
    if (!_onlyDigitsRegex.hasMatch(input)) {
      return 'Nomor HP hanya boleh berisi angka';
    }
    if (input.length < 11) {
      return 'Nomor HP minimal 11 angka';
    }
    if (input.length > 15) {
      return 'Nomor HP maksimal 15 angka';
    }
    return null;
  }

  /// Validasi kata sandi kuat (cek berurutan, hanya satu pesan error).
  static String? strongPassword(String? value) {
    final password = value ?? '';

    if (password.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (password.length < 8) {
      return 'Kata sandi minimal 8 karakter';
    }
    if (password.length > 16) {
      return 'Kata sandi maksimal 16 karakter';
    }
    if (!_letterRegex.hasMatch(password)) {
      return 'Kata sandi harus mengandung huruf';
    }
    if (!_digitRegex.hasMatch(password)) {
      return 'Kata sandi harus mengandung angka';
    }
    if (!_specialRegex.hasMatch(password)) {
      return 'Kata sandi harus mengandung karakter unik (contoh: @, #, !)';
    }
    return null;
  }
}