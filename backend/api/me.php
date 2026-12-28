<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * GET /api/me.php
 * Header: Authorization: Bearer <access token>
 *
 * Mengembalikan profil user pemilik token (dipakai untuk auto-login).
 */
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') {
    respond(false, 'Method tidak didukung', null, 405);
}

$db = db();
$user = require_auth($db);

respond(true, 'Profil pengguna berhasil diambil', public_user($user));
