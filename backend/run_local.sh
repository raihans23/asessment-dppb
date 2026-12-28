#!/usr/bin/env bash
# =====================================================================
# Jalankan TransiStock API secara lokal TANPA Apache (PHP built-in server)
# URL API: http://localhost:8000/api
# Hentikan dengan Ctrl+C.
#
# Prasyarat: PHP 8+ ada di PATH dan database `transistock_api` sudah
# diimport (mysql -u root < schema.sql) serta config/config.php sudah ada.
# =====================================================================
cd "$(dirname "$0")" || exit 1
php -S localhost:8000 -t .
