<?php

/**
 * Konfigurasi backend TransiStock API.
 *
 * Salin file ini menjadi config.php lalu sesuaikan dengan kredensial
 * database di hosting kamu. File config.php TIDAK ikut di-commit ke Git
 * (lihat .gitignore) agar kredensial tidak bocor ke repositori publik.
 *
 * Nilai di bawah bisa juga diisi lewat environment variable hosting
 * (mis. Railway / Render / cPanel "Environment Variables").
 */

return [
    'host' => getenv('DB_HOST') ?: 'localhost',
    'port' => (int) (getenv('DB_PORT') ?: 3306),
    'username' => getenv('DB_USERNAME') ?: 'root',
    'password' => getenv('DB_PASSWORD') ?: '',
    'database' => getenv('DB_DATABASE') ?: 'transistock_api',
];
