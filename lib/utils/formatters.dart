/// Helper format angka & tanggal untuk tampilan.
class Formatters {
  const Formatters._();

  /// `125000` -> `Rp125.000`
  static String rupiah(num value) {
    final rounded = value.round().toString();
    final withSeparator = rounded.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp$withSeparator';
  }

  /// `2026-01-05 10:15:00` -> `05/01/2026 10:15`
  static String dateTime(DateTime? value) {
    if (value == null) {
      return '-';
    }

    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');

    return '$day/$month/${value.year} $hour:$minute';
  }
}
