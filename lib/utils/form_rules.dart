/// Aturan validasi form akun, pesan mengikuti desain.
class FormRules {
  FormRules._();

  static final _email = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
  static final _phone = RegExp(r'^(\+62|62|0)8[1-9][0-9]{6,11}$');
  static final _nim = RegExp(r'^[0-9]{6,20}$');
  static final _nameChars = RegExp(r"^[\p{L} .'-]+$", unicode: true);

  static String? name(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Nama lengkap wajib diisi, ya.';
    if (t.length < 3) return 'Nama minimal 3 karakter, ya.';
    if (t.length > 50) return 'Nama maksimal 50 karakter, ya.';
    if (!_nameChars.hasMatch(t)) return 'Nama hanya boleh berisi huruf, ya.';
    return null;
  }

  static String? nim(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'NIM wajib diisi, ya.';
    if (!_nim.hasMatch(t)) return 'NIM harus berupa angka 6-20 digit.';
    return null;
  }

  static String? email(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Email wajib diisi, ya.';
    if (!_email.hasMatch(t)) return 'Masukkan alamat email yang valid.';
    return null;
  }

  static String? phone(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Nomor HP wajib diisi, ya.';
    final normalized = t.replaceAll(RegExp(r'[\s-]'), '');
    if (!_phone.hasMatch(normalized)) {
      return 'Masukkan nomor HP yang valid (contoh: 08xxxx).';
    }
    return null;
  }

  static String? identifier(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Email, nomor HP, atau NIM wajib diisi, ya.';
    final phone = t.replaceAll(RegExp(r'[\s-]'), '');
    if (_email.hasMatch(t) || _phone.hasMatch(phone) || _nim.hasMatch(t)) {
      return null;
    }
    return 'Masukkan email, nomor HP, atau NIM yang valid.';
  }

  /// Untuk Registrasi dan Ubah Password.
  static String? newPassword(String? v) {
    final t = v ?? '';
    if (t.isEmpty) return 'Kata sandi wajib diisi, ya.';
    if (t.length < 8) return 'Pakai minimal 8 karakter, ya.';
    if (!RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'[0-9]').hasMatch(t)) {
      return 'Kata sandi harus kombinasi huruf dan angka.';
    }
    return null;
  }

  /// Untuk Login (cukup tidak kosong; benar/salah dicek server).
  static String? loginPassword(String? v) =>
      (v == null || v.isEmpty) ? 'Kata sandi wajib diisi, ya.' : null;

  static String? confirm(String? v, String original) {
    if (v == null || v.isEmpty) return 'Verifikasi kata sandi wajib diisi, ya.';
    if (v != original) return 'Kata sandinya belum sama. Cek lagi, ya.';
    return null;
  }
}