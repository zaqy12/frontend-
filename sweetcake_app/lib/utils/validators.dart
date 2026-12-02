/// Validasi form di sisi Flutter, sejalan dengan aturan Zod di backend.
class Validators {
  const Validators._();

  static String? required(String? value, [String label = 'Kolom ini']) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  static String? name(String? value) {
    final empty = required(value, 'Nama');
    if (empty != null) return empty;
    if (value!.trim().length < 2) return 'Nama minimal 2 karakter';
    return null;
  }

  static String? email(String? value) {
    final empty = required(value, 'Email');
    if (empty != null) return empty;
    final pattern = RegExp(r'^[\w.+\-]+@[\w\-]+\.[\w.\-]+$');
    if (!pattern.hasMatch(value!.trim())) return 'Format email tidak valid';
    return null;
  }

  static String? password(String? value) {
    final empty = required(value, 'Password');
    if (empty != null) return empty;
    if (value!.length < 8) return 'Password minimal 8 karakter';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final empty = required(value, 'Konfirmasi password');
    if (empty != null) return empty;
    if (value != original) return 'Konfirmasi password tidak sama';
    return null;
  }

  static String? price(String? value) {
    final empty = required(value, 'Harga');
    if (empty != null) return empty;
    final parsed = num.tryParse(value!.replaceAll('.', '').replaceAll(',', '.'));
    if (parsed == null) return 'Harga harus berupa angka';
    if (parsed < 0) return 'Harga tidak boleh negatif';
    return null;
  }

  static String? stock(String? value) {
    final empty = required(value, 'Stok');
    if (empty != null) return empty;
    final parsed = int.tryParse(value!);
    if (parsed == null) return 'Stok harus bilangan bulat';
    if (parsed < 0) return 'Stok tidak boleh negatif';
    return null;
  }
}
