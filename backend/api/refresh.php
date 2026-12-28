<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * POST /api/refresh.php
 * Body: { "refresh_token": "<refresh token>" }
 *
 * Menerbitkan access token + refresh token baru (rotasi token).
 * Refresh token lama langsung dicabut.
 */
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
    respond(false, 'Method tidak didukung', null, 405);
}

$db = db();
$input = json_input();
$refreshToken = trim((string) ($input['refresh_token'] ?? ''));

if ($refreshToken === '') {
    respond(false, 'Refresh token wajib diisi', null, 422);
}

$user = find_user_by_token($db, $refreshToken, 'refresh');

if ($user === null) {
    respond(false, 'Refresh token tidak valid atau sudah kedaluwarsa', null, 401, null, 'REFRESH_TOKEN_INVALID');
}

// Cabut refresh token lama (rotasi).
$hash = hash('sha256', $refreshToken);
$stmt = $db->prepare('UPDATE api_tokens SET revoked_at = NOW() WHERE token_hash = ? AND revoked_at IS NULL');
$stmt->bind_param('s', $hash);
$stmt->execute();
$stmt->close();

$access = issue_token($db, (int) $user['id'], 'access', ACCESS_TOKEN_TTL);
$refresh = issue_token($db, (int) $user['id'], 'refresh', REFRESH_TOKEN_TTL);

respond(true, 'Token berhasil diperbarui', [
    'token' => $access['token'],
    'refresh_token' => $refresh['token'],
    'token_type' => 'Bearer',
    'expires_in' => ACCESS_TOKEN_TTL,
    'expires_at' => $access['expires_at'],
    'user' => public_user($user),
]);
