<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * GET /api/options.php
 * Header: Authorization: Bearer <token>
 *
 * Data referensi untuk dropdown form: manager, kasir, kategori, produk.
 */
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') {
    respond(false, 'Method tidak didukung', null, 405);
}

$db = db();
require_auth($db);

$managers = fetch_all($db, "SELECT id, name, username FROM users WHERE role = 'manager' ORDER BY name ASC");
$cashiers = fetch_all($db, "SELECT id, name, username FROM users WHERE role = 'kasir' ORDER BY name ASC");
$categories = fetch_all($db, 'SELECT id, name FROM categories ORDER BY name ASC');
$products = fetch_all($db, 'SELECT id, name, sku, price, stock FROM products ORDER BY name ASC');

$normalizeUser = static fn (array $row): array => [
    'id' => (int) $row['id'],
    'name' => $row['name'],
    'username' => $row['username'],
];

respond(true, 'Data referensi berhasil diambil', [
    'managers' => array_map($normalizeUser, $managers),
    'cashiers' => array_map($normalizeUser, $cashiers),
    'categories' => array_map(
        static fn (array $row): array => ['id' => (int) $row['id'], 'name' => $row['name']],
        $categories
    ),
    'products' => array_map(
        static fn (array $row): array => [
            'id' => (int) $row['id'],
            'name' => $row['name'],
            'sku' => $row['sku'],
            'price' => (float) $row['price'],
            'stock' => (int) $row['stock'],
        ],
        $products
    ),
]);
