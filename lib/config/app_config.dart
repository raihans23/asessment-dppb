/// Konfigurasi aplikasi: base URL API, nama, dan versi.
///
/// Base URL TIDAK di-hardcode ke hosting tertentu. Nilainya dibaca dari
/// `--dart-define` / `--dart-define-from-file` (lihat README bagian
/// "Konfigurasi Base URL"). File `env.json` yang berisi URL asli
/// di-ignore oleh Git sehingga tidak ikut ke repositori publik.
class AppConfig {
  const AppConfig._();

  static const String appName = 'TransiStock';
  static const String appVersion = '1.0.0';

  /// Base URL REST API, mis. `https://domain-kamu.com/api`.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://transistock-api.example.com/api',
  );

  /// `true` jika base URL sudah diisi lewat konfigurasi (bukan placeholder).
  static bool get isConfigured => !baseUrl.contains('example.com');

  /// Batas waktu request HTTP.
  static const Duration requestTimeout = Duration(seconds: 20);

  /// Jumlah item per halaman untuk list berpaginasi.
  static const int pageSize = 10;

  /// Jumlah item per halaman untuk grid katalog.
  static const int gridPageSize = 20;
}
