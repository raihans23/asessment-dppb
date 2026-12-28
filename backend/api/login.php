<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * POST /api/login.php
 * Body: { "username": "kasir", "password": "kasir123" }
 * "username" boleh diisi username atau email.
 *
 * Respons sukses (200):
 * {
 *   "success": true,
 *   "message": "Login berhasil",
 *   "data": {
 *     "token": "<access token>",
 *     "refresh_token": "<refresh token>",
 *     "token_type": "Bearer",
 *     "expires_in": 3600,
 *     "user": { "id": 3, "name": "...", "username": "...", "email": "...", "role": "kasir" }
 *   }
 * }
 */
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
    respond(false, 'Method tidak didukung', null, 405);
}

$db = db();
$input = json_input();

$identifier = trim((string) ($input['username'] ?? $input['email'] ?? ''));
$password = (string) ($input['password'] ?? '');

if ($identifier === '' || $password === '') {
    respond(false, 'Username/email dan password wajib diisi', null, 422);
}

$user = fetch_one(
    $db,
    'SELECT id, name, username, email, password, role
     FROM users
     WHERE username = ? OR email = ?
     LIMIT 1',
    'ss',
    [$identifier, $identifier]
);

if ($user === null || !password_verify($password, $user['password'])) {
    respond(false, 'Username/email atau password salah', null, 401, null, 'INVALID_CREDENTIALS');
}

$access = issue_token($db, (int) $user['id'], 'access', ACCESS_TOKEN_TTL);
$refresh = issue_token($db, (int) $user['id'], 'refresh', REFRESH_TOKEN_TTL);

respond(true, 'Login berhasil', [
    'token' => $access['token'],
    'refresh_token' => $refresh['token'],
    'token_type' => 'Bearer',
    'expires_in' => ACCESS_TOKEN_TTL,
    'expires_at' => $access['expires_at'],
    'user' => public_user($user),
]);
