/// Validator untuk form (dipakai `TextFormField.validator`).
class Validators {
  const Validators._();

  /// Wajib diisi.
  static String? required(String? value, {String label = 'Kolom'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }

    return null;
  }

  /// Wajib diisi dengan panjang minimal [min].
  static String? minLength(
    String? value, {
    required int min,
    String label = 'Kolom',
  }) {
    final emptyCheck = required(value, label: label);

    if (emptyCheck != null) {
      return emptyCheck;
    }

    if (value!.trim().length < min) {
      return '$label minimal $min karakter';
    }

    return null;
  }

  /// Harus berupa angka (boleh desimal) dan tidak negatif.
  static String? nonNegativeNumber(String? value, {String label = 'Nilai'}) {
    final emptyCheck = required(value, label: label);

    if (emptyCheck != null) {
      return emptyCheck;
    }

    final number = double.tryParse(value!.trim());

    if (number == null) {
      return '$label harus berupa angka';
    }

    if (number < 0) {
      return '$label tidak boleh negatif';
    }

    return null;
  }

  /// Harus berupa bilangan bulat positif (>= 1).
  static String? positiveInteger(String? value, {String label = 'Nilai'}) {
    final emptyCheck = required(value, label: label);

    if (emptyCheck != null) {
      return emptyCheck;
    }

    final number = int.tryParse(value!.trim());

    if (number == null) {
      return '$label harus berupa angka bulat';
    }

    if (number < 1) {
      return '$label minimal 1';
    }

    return null;
  }

  /// Harus berupa bilangan bulat dan tidak negatif.
  static String? nonNegativeInteger(String? value, {String label = 'Nilai'}) {
    final emptyCheck = required(value, label: label);

    if (emptyCheck != null) {
      return emptyCheck;
    }

    final number = int.tryParse(value!.trim());

    if (number == null) {
      return '$label harus berupa angka bulat';
    }

    if (number < 0) {
      return '$label tidak boleh negatif';
    }

    return null;
  }

  /// URL harus diawali http:// atau https:// (opsional, boleh kosong).
  static String? optionalUrl(String? value, {String label = 'URL'}) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final uri = Uri.tryParse(value.trim());

    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return '$label harus berupa URL yang valid';
    }

    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return '$label harus diawali http:// atau https://';
    }

    return null;
  }
}
