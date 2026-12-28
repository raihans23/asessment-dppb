<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * GET /api/stats.php
 * Header: Authorization: Bearer <token>
 *
 * Ringkasan untuk dashboard: jumlah produk, stok, produk menipis,
 * total transaksi & penjualan, total distribusi.
 */
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') {
    respond(false, 'Method tidak didukung', null, 405);
}

$db = db();
require_auth($db);

$productSummary = fetch_one(
    $db,
    'SELECT COUNT(*) AS total_products, COALESCE(SUM(stock), 0) AS total_stock,
            SUM(CASE WHEN stock <= min_stock THEN 1 ELSE 0 END) AS low_stock_count
     FROM products'
) ?? [];

$transactionSummary = fetch_one(
    $db,
    'SELECT COUNT(*) AS total_transactions, COALESCE(SUM(total), 0) AS total_sales FROM transactions'
) ?? [];

$distributionSummary = fetch_one(
    $db,
    'SELECT COUNT(*) AS total_distributions, COALESCE(SUM(quantity), 0) AS total_distributed
     FROM stock_distributions'
) ?? [];

$lowStockProducts = fetch_all(
    $db,
    'SELECT id, name, sku, stock, min_stock
     FROM products
     WHERE stock <= min_stock
     ORDER BY stock ASC
     LIMIT 5'
);

$recentTransactions = fetch_all(
    $db,
    'SELECT t.id, t.total, t.transaction_date, u.name AS cashier_name
     FROM transactions t
     JOIN users u ON u.id = t.cashier_id
     ORDER BY t.transaction_date DESC, t.id DESC
     LIMIT 5'
);

respond(true, 'Ringkasan dashboard berhasil diambil', [
    'total_products' => (int) ($productSummary['total_products'] ?? 0),
    'total_stock' => (int) ($productSummary['total_stock'] ?? 0),
    'low_stock_count' => (int) ($productSummary['low_stock_count'] ?? 0),
    'total_transactions' => (int) ($transactionSummary['total_transactions'] ?? 0),
    'total_sales' => (float) ($transactionSummary['total_sales'] ?? 0),
    'total_distributions' => (int) ($distributionSummary['total_distributions'] ?? 0),
    'total_distributed' => (int) ($distributionSummary['total_distributed'] ?? 0),
    'low_stock_products' => array_map(
        static fn (array $row): array => [
            'id' => (int) $row['id'],
            'name' => $row['name'],
            'sku' => $row['sku'],
            'stock' => (int) $row['stock'],
            'min_stock' => (int) $row['min_stock'],
        ],
        $lowStockProducts
    ),
    'recent_transactions' => array_map(
        static fn (array $row): array => [
            'id' => (int) $row['id'],
            'total' => (float) $row['total'],
            'transaction_date' => $row['transaction_date'],
            'cashier_name' => $row['cashier_name'],
        ],
        $recentTransactions
    ),
]);
