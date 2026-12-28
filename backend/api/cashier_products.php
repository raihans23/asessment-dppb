<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * GET /api/cashier_products.php?cashier_id=3
 * Header: Authorization: Bearer <token>
 *
 * Data untuk halaman kasir (POS): daftar kasir + stok produk milik kasir terpilih.
 */
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') {
    respond(false, 'Method tidak didukung', null, 405);
}

$db = db();
require_auth($db);

$cashiers = fetch_all($db, "SELECT id, name, username FROM users WHERE role = 'kasir' ORDER BY name ASC");

$cashierId = query_int('cashier_id') ?? 0;
$products = [];

if ($cashierId > 0) {
    $rows = fetch_all(
        $db,
        'SELECT p.id, p.name, p.sku, p.price, p.min_stock, p.image_url, cs.quantity AS stock
         FROM cashier_stocks cs
         JOIN products p ON cs.product_id = p.id
         WHERE cs.cashier_id = ? AND cs.quantity > 0
         ORDER BY p.name ASC',
        'i',
        [$cashierId]
    );

    $products = array_map(
        static fn (array $row): array => [
            'id' => (int) $row['id'],
            'name' => $row['name'],
            'sku' => $row['sku'],
            'price' => (float) $row['price'],
            'min_stock' => (int) $row['min_stock'],
            'image_url' => $row['image_url'],
            'stock' => (int) $row['stock'],
        ],
        $rows
    );
}

respond(true, 'Data kasir dan stok berhasil diambil', [
    'cashiers' => array_map(
        static fn (array $row): array => [
            'id' => (int) $row['id'],
            'name' => $row['name'],
            'username' => $row['username'],
        ],
        $cashiers
    ),
    'products' => $products,
]);
