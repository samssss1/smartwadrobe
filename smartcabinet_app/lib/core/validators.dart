class Validators {
  static String? required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null;

  static String? email(String? v) {
    final r = required(v, 'Email');
    if (r != null) return r;
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v!.trim());
    return ok ? null : 'Format email tidak valid';
  }

  static String? username(String? v) {
    final r = required(v, 'Username');
    if (r != null) return r;
    if (v!.trim().length < 3) return 'Username minimal 3 karakter';
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(v.trim())) {
      return 'Hanya huruf, angka, _ dan -';
    }
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password wajib diisi';
    if (v.length < 8) return 'Minimal 8 karakter';
    if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Harus ada huruf besar';
    if (!RegExp(r'[a-z]').hasMatch(v)) return 'Harus ada huruf kecil';
    if (!RegExp(r'[0-9]').hasMatch(v)) return 'Harus ada angka';
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(v)) return 'Harus ada simbol';
    return null;
  }

  /// Skor 0-4 untuk indikator kekuatan password.
  static int passwordStrength(String v) {
    var s = 0;
    if (v.length >= 8) s++;
    if (RegExp(r'[A-Z]').hasMatch(v) && RegExp(r'[a-z]').hasMatch(v)) s++;
    if (RegExp(r'[0-9]').hasMatch(v)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(v)) s++;
    return s;
  }
}
