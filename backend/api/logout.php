<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * POST /api/logout.php
 * Header: Authorization: Bearer <access token>
 * Body (opsional): { "refresh_token": "<refresh token>" }
 *
 * Mencabut access token yang dipakai dan refresh token (jika dikirim).
 */
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
    respond(false, 'Method tidak didukung', null, 405);
}

$db = db();
$input = json_input();

$accessToken = bearer_token();

if ($accessToken !== null) {
    $hash = hash('sha256', $accessToken);
    $stmt = $db->prepare('UPDATE api_tokens SET revoked_at = NOW() WHERE token_hash = ? AND revoked_at IS NULL');
    $stmt->bind_param('s', $hash);
    $stmt->execute();
    $stmt->close();
}

$refreshToken = trim((string) ($input['refresh_token'] ?? ''));

if ($refreshToken !== '') {
    $hash = hash('sha256', $refreshToken);
    $stmt = $db->prepare('UPDATE api_tokens SET revoked_at = NOW() WHERE token_hash = ? AND revoked_at IS NULL');
    $stmt->bind_param('s', $hash);
    $stmt->execute();
    $stmt->close();
}

respond(true, 'Logout berhasil');
