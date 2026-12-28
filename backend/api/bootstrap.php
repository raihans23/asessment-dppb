<?php

declare(strict_types=1);

/**
 * Bootstrap bersama untuk semua endpoint TransiStock API.
 *
 * Isi:
 * - Header CORS + JSON
 * - Koneksi database (mysqli) dari config/config.php
 * - Helper response / input JSON
 * - Helper autentikasi token (Bearer) + refresh token
 */

date_default_timezone_set('Asia/Jakarta');

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Content-Type: application/json; charset=UTF-8');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

/** Masa berlaku access token (detik). */
const ACCESS_TOKEN_TTL = 3600;
/** Masa berlaku refresh token (detik) = 30 hari. */
const REFRESH_TOKEN_TTL = 2592000;

/**
 * Kirim respons JSON lalu hentikan eksekusi.
 */
function respond(
    bool $success,
    string $message,
    mixed $data = null,
    int $status = 200,
    ?array $meta = null,
    ?string $code = null
): never {
    http_response_code($status);

    $payload = [
        'success' => $success,
        'message' => $message,
        'data' => $data,
    ];

    if ($meta !== null) {
        $payload['meta'] = $meta;
    }

    if ($code !== null) {
        $payload['code'] = $code;
    }

    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

/**
 * Koneksi database tunggal (singleton) dari config/config.php.
 */
function db(): mysqli
{
    static $connection = null;

    if ($connection instanceof mysqli) {
        return $connection;
    }

    $configFile = __DIR__ . '/../config/config.php';

    if (!is_file($configFile)) {
        respond(
            false,
            'File backend/config/config.php belum ada. Salin dari config.example.php lalu isi kredensial database.',
            null,
            500
        );
    }

    $config = require $configFile;

    mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);

    try {
        $connection = new mysqli(
            (string) $config['host'],
            (string) $config['username'],
            (string) $config['password'],
            (string) $config['database'],
            (int) ($config['port'] ?? 3306)
        );
    } catch (mysqli_sql_exception $e) {
        respond(false, 'Koneksi database gagal', null, 500);
    }

    $connection->set_charset('utf8mb4');

    return $connection;
}

/**
 * Body request JSON sebagai array.
 */
function json_input(): array
{
    $raw = file_get_contents('php://input');
    $data = json_decode($raw === false ? '' : $raw, true);

    return is_array($data) ? $data : [];
}

/**
 * Ambil parameter query sebagai integer (null jika kosong/tidak valid).
 */
function query_int(string $key): ?int
{
    if (!isset($_GET[$key]) || $_GET[$key] === '') {
        return null;
    }

    return filter_var($_GET[$key], FILTER_VALIDATE_INT) === false
        ? null
        : (int) $_GET[$key];
}

/**
 * Ambil parameter paginasi (page, limit) dengan batas aman.
 *
 * @return array{0:int,1:int,2:int} [page, limit, offset]
 */
function pagination(): array
{
    $page = query_int('page') ?? 1;
    $limit = query_int('limit') ?? 10;

    $page = max(1, $page);
    $limit = max(1, min(50, $limit));

    return [$page, $limit, ($page - 1) * $limit];
}

/**
 * Meta paginasi untuk respons list.
 */
function pagination_meta(int $page, int $limit, int $total): array
{
    return [
        'page' => $page,
        'limit' => $limit,
        'total' => $total,
        'total_pages' => $total === 0 ? 0 : (int) ceil($total / $limit),
    ];
}

/**
 * Token Bearer dari header Authorization.
 */
function bearer_token(): ?string
{
    $header = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';

    if ($header === '' && function_exists('getallheaders')) {
        foreach (getallheaders() as $name => $value) {
            if (strcasecmp($name, 'Authorization') === 0) {
                $header = $value;
                break;
            }
        }
    }

    if (preg_match('/Bearer\s+(\S+)/i', $header, $match) === 1) {
        return $match[1];
    }

    return null;
}

/**
 * Buat token baru (access / refresh) dan simpan hash-nya ke database.
 *
 * @return array{token:string,expires_at:string}
 */
function issue_token(mysqli $db, int $userId, string $type, int $ttl): array
{
    $token = bin2hex(random_bytes(32));
    $hash = hash('sha256', $token);
    $expiresAt = date('Y-m-d H:i:s', time() + $ttl);

    $stmt = $db->prepare(
        'INSERT INTO api_tokens (user_id, token_hash, type, expires_at) VALUES (?, ?, ?, ?)'
    );
    $stmt->bind_param('isss', $userId, $hash, $type, $expiresAt);
    $stmt->execute();
    $stmt->close();

    return ['token' => $token, 'expires_at' => $expiresAt];
}

/**
 * Cari user berdasarkan token yang masih aktif.
 */
function find_user_by_token(mysqli $db, string $token, string $type): ?array
{
    $hash = hash('sha256', $token);

    $stmt = $db->prepare(
        'SELECT u.id, u.name, u.username, u.email, u.role, t.id AS token_id, t.expires_at
         FROM api_tokens t
         JOIN users u ON u.id = t.user_id
         WHERE t.token_hash = ?
           AND t.type = ?
           AND t.revoked_at IS NULL
           AND t.expires_at > NOW()
         LIMIT 1'
    );
    $stmt->bind_param('ss', $hash, $type);
    $stmt->execute();

    $row = $stmt->get_result()->fetch_assoc();
    $stmt->close();

    return $row ?: null;
}

/**
 * Wajib login. Mengembalikan data user pemilik access token.
 */
function require_auth(mysqli $db): array
{
    $token = bearer_token();

    if ($token === null) {
        respond(false, 'Token tidak ditemukan. Silakan login terlebih dahulu.', null, 401, null, 'UNAUTHORIZED');
    }

    $user = find_user_by_token($db, $token, 'access');

    if ($user === null) {
        respond(false, 'Token tidak valid atau sudah kedaluwarsa.', null, 401, null, 'TOKEN_EXPIRED');
    }

    return $user;
}

/**
 * Format user agar aman dikirim ke klien (tanpa password).
 */
function public_user(array $user): array
{
    return [
        'id' => (int) $user['id'],
        'name' => $user['name'],
        'username' => $user['username'],
        'email' => $user['email'],
        'role' => $user['role'],
    ];
}

/**
 * Bind parameter ke statement dengan aman (bind_param butuh referensi).
 */
function bind_params(mysqli_stmt $stmt, string $types, array $params): void
{
    if ($types === '') {
        return;
    }

    $references = [];

    foreach ($params as $index => $value) {
        $references[$index] = &$params[$index];
    }

    $stmt->bind_param($types, ...$references);
}

/**
 * Pastikan user dengan id tertentu punya role yang diminta.
 */
function assert_role(mysqli $db, int $userId, string $role, string $label): void
{
    $row = fetch_one($db, 'SELECT id FROM users WHERE id = ? AND role = ?', 'is', [$userId, $role]);

    if ($row === null) {
        throw new RuntimeException($label . ' tidak ditemukan');
    }
}

/**
 * Nomor halaman & total data untuk query list.
 */
function count_rows(mysqli $db, string $sql, string $types = '', array $params = []): int
{
    $stmt = $db->prepare($sql);
    bind_params($stmt, $types, $params);

    $stmt->execute();
    $total = (int) ($stmt->get_result()->fetch_row()[0] ?? 0);
    $stmt->close();

    return $total;
}

/**
 * Jalankan query SELECT dan kembalikan semua baris.
 */
function fetch_all(mysqli $db, string $sql, string $types = '', array $params = []): array
{
    $stmt = $db->prepare($sql);
    bind_params($stmt, $types, $params);

    $stmt->execute();
    $rows = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
    $stmt->close();

    return $rows;
}

/**
 * Jalankan query SELECT dan kembalikan satu baris (atau null).
 */
function fetch_one(mysqli $db, string $sql, string $types = '', array $params = []): ?array
{
    $rows = fetch_all($db, $sql, $types, $params);

    return $rows[0] ?? null;
}
