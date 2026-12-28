@echo off
REM =====================================================================
REM Jalankan TransiStock API secara lokal TANPA Apache (PHP built-in server)
REM URL API: http://localhost:8000/api
REM Hentikan dengan Ctrl+C.
REM
REM Prasyarat: PHP 8+ ada di PATH dan database `transistock_api` sudah
REM diimport (mysql -u root < schema.sql) serta config\config.php sudah ada.
REM =====================================================================
cd /d "%~dp0"
php -S localhost:8000 -t .
