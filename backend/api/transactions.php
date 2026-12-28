<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * Resource: TRANSACTIONS (transaksi penjualan kasir)
 *
 * GET    /api/transactions.php          -> list (page, limit) beserta detail item
 * GET    /api/transactions.php?id=5     -> detail satu transaksi
 * POST   /api/transactions.php          -> buat transaksi (stok kasir berkurang)
 * PUT    /api/transactions.php?id=5     -> ubah pembayaran & catatan (PATCH juga diterima)
 * DELETE /api/transactions.php?id=5     -> hapus transaksi (stok kasir dikembalikan)
 *
 * Semua endpoint wajib header: Authorization: Bearer <token>
 */

$db = db();
require_auth($db);

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

const TRANSACTION_SELECT = 'SELECT t.id, t.cashier_id, u.name AS cashier_name, t.total, t.payment,
                                   t.change_amount, t.note, t.transaction_date
                            FROM transactions t
                            JOIN users u ON u.id = t.cashier_id';

/**
 * Normalisasi tipe data transaksi.
 */
function format_transaction(array $row, array $details): array
{
    return [
        'id' => (int) $row['id'],
        'cashier_id' => (int) $row['cashier_id'],
        'cashier_name' => $row['cashier_name'],
        'total' => (float) $row['total'],
        'payment' => (float) $row['payment'],
        'change_amount' => (float) $row['change_amount'],
        'note' => $row['note'] ?? '',
        'transaction_date' => $row['transaction_date'],
        'items' => $details,
    ];
}

/**
 * Ambil detail item untuk sekumpulan id transaksi.
 *
 * @param int[] $ids
 * @return array<int, array<int, array<string, mixed>>>
 */
function transaction_details(mysqli $db, array $ids): array
{
    if ($ids === []) {
        return [];
    }

    $placeholders = implode(',', array_fill(0, count($ids), '?'));
    $types = str_repeat('i', count($ids));

    $rows = fetch_all(
        $db,
        "SELECT td.transaction_id, td.product_id, p.name AS product_name, p.sku,
                td.quantity, td.price, td.subtotal
         FROM transaction_details td
         JOIN products p ON p.id = td.product_id
         WHERE td.transaction_id IN ($placeholders)
         ORDER BY td.id ASC",
        $types,
        $ids
    );

    $grouped = [];

    foreach ($rows as $row) {
        $grouped[(int) $row['transaction_id']][] = [
            'product_id' => (int) $row['product_id'],
            'product_name' => $row['product_name'],
            'sku' => $row['sku'],
            'quantity' => (int) $row['quantity'],
            'price' => (float) $row['price'],
            'subtotal' => (float) $row['subtotal'],
        ];
    }

    return $grouped;
}

/**
 * Cari satu transaksi lengkap dengan detail item.
 */
function find_transaction(mysqli $db, int $id): ?array
{
    $row = fetch_one($db, TRANSACTION_SELECT . ' WHERE t.id = ?', 'i', [$id]);

    if ($row === null) {
        return null;
    }

    $details = transaction_details($db, [$id]);

    return format_transaction($row, $details[$id] ?? []);
}

try {
    // ---------------------------------------------------------------
    // GET: list atau detail
    // ---------------------------------------------------------------
    if ($method === 'GET') {
        $id = query_int('id');

        if ($id !== null) {
            $transaction = find_transaction($db, $id);

            if ($transaction === null) {
                respond(false, 'Transaksi tidak ditemukan', null, 404);
            }

            respond(true, 'Detail transaksi berhasil diambil', $transaction);
        }

        [$page, $limit, $offset] = pagination();

        $total = count_rows($db, 'SELECT COUNT(*) FROM transactions');

        $rows = fetch_all(
            $db,
            TRANSACTION_SELECT . ' ORDER BY t.transaction_date DESC, t.id DESC LIMIT ? OFFSET ?',
            'ii',
            [$limit, $offset]
        );

        $ids = array_map(static fn (array $row): int => (int) $row['id'], $rows);
        $details = transaction_details($db, $ids);

        $transactions = array_map(
            static fn (array $row): array => format_transaction($row, $details[(int) $row['id']] ?? []),
            $rows
        );

        respond(
            true,
            'Riwayat transaksi berhasil diambil',
            $transactions,
            200,
            pagination_meta($page, $limit, $total)
        );
    }

    // ---------------------------------------------------------------
    // POST: buat transaksi baru
    // ---------------------------------------------------------------
    if ($method === 'POST') {
        $input = json_input();

        $cashierId = (int) ($input['cashier_id'] ?? 0);
        $payment = (float) ($input['payment'] ?? 0);
        $note = trim((string) ($input['note'] ?? ''));
        $items = $input['items'] ?? [];

        if ($cashierId < 1 || $payment <= 0 || !is_array($items) || $items === []) {
            respond(false, 'Data transaksi tidak lengkap', null, 422);
        }

        $db->begin_transaction();

        try {
            assert_role($db, $cashierId, 'kasir', 'Akun kasir');

            $total = 0.0;
            $validatedItems = [];

            foreach ($items as $item) {
                $productId = (int) ($item['product_id'] ?? 0);
                $quantity = (int) ($item['quantity'] ?? 0);

                if ($productId < 1 || $quantity < 1) {
                    throw new RuntimeException('Produk atau jumlah tidak valid');
                }

                $product = fetch_one(
                    $db,
                    'SELECT cs.quantity AS cashier_stock, p.name, p.price
                     FROM cashier_stocks cs
                     JOIN products p ON p.id = cs.product_id
                     WHERE cs.cashier_id = ? AND cs.product_id = ?
                     FOR UPDATE',
                    'ii',
                    [$cashierId, $productId]
                );

                if ($product === null) {
                    throw new RuntimeException('Produk tidak tersedia di stok kasir');
                }

                if ((int) $product['cashier_stock'] < $quantity) {
                    throw new RuntimeException('Stok ' . $product['name'] . ' tidak mencukupi');
                }

                $price = (float) $product['price'];
                $subtotal = $price * $quantity;
                $total += $subtotal;

                $validatedItems[] = [
                    'product_id' => $productId,
                    'quantity' => $quantity,
                    'price' => $price,
                    'subtotal' => $subtotal,
                ];
            }

            if ($payment < $total) {
                throw new RuntimeException('Uang pembayaran tidak mencukupi');
            }

            $change = $payment - $total;

            $stmt = $db->prepare(
                'INSERT INTO transactions (cashier_id, total, payment, change_amount, note)
                 VALUES (?, ?, ?, ?, ?)'
            );
            $stmt->bind_param('iddds', $cashierId, $total, $payment, $change, $note);
            $stmt->execute();
            $transactionId = (int) $db->insert_id;
            $stmt->close();

            foreach ($validatedItems as $item) {
                $stmt = $db->prepare(
                    'INSERT INTO transaction_details (transaction_id, product_id, quantity, price, subtotal)
                     VALUES (?, ?, ?, ?, ?)'
                );
                $stmt->bind_param('iiidd', $transactionId, $item['product_id'], $item['quantity'], $item['price'], $item['subtotal']);
                $stmt->execute();
                $stmt->close();

                $stmt = $db->prepare(
                    'UPDATE cashier_stocks
                     SET quantity = quantity - ?
                     WHERE cashier_id = ? AND product_id = ? AND quantity >= ?'
                );
                $stmt->bind_param('iiii', $item['quantity'], $cashierId, $item['product_id'], $item['quantity']);
                $stmt->execute();

                if ($stmt->affected_rows !== 1) {
                    $stmt->close();
                    throw new RuntimeException('Gagal memperbarui stok kasir');
                }

                $stmt->close();
            }

            $db->commit();
        } catch (RuntimeException $e) {
            $db->rollback();
            respond(false, $e->getMessage(), null, 422);
        }

        respond(true, 'Transaksi berhasil disimpan', find_transaction($db, $transactionId), 201);
    }

    // ---------------------------------------------------------------
    // PUT / PATCH: ubah pembayaran & catatan transaksi
    // ---------------------------------------------------------------
    if ($method === 'PUT' || $method === 'PATCH') {
        $id = query_int('id');

        if ($id === null || $id < 1) {
            respond(false, 'ID transaksi tidak valid', null, 400);
        }

        $current = find_transaction($db, $id);

        if ($current === null) {
            respond(false, 'Transaksi tidak ditemukan', null, 404);
        }

        $input = json_input();
        $payment = isset($input['payment']) ? (float) $input['payment'] : $current['payment'];
        $note = array_key_exists('note', $input) ? trim((string) $input['note']) : $current['note'];

        if ($payment < $current['total']) {
            respond(false, 'Uang pembayaran tidak boleh kurang dari total transaksi', null, 422);
        }

        $change = $payment - $current['total'];

        $stmt = $db->prepare(
            'UPDATE transactions SET payment = ?, change_amount = ?, note = ? WHERE id = ?'
        );
        $stmt->bind_param('ddsi', $payment, $change, $note, $id);
        $stmt->execute();
        $stmt->close();

        respond(true, 'Transaksi berhasil diperbarui', find_transaction($db, $id));
    }

    // ---------------------------------------------------------------
    // DELETE: hapus transaksi & kembalikan stok kasir
    // ---------------------------------------------------------------
    if ($method === 'DELETE') {
        $id = query_int('id');

        if ($id === null || $id < 1) {
            respond(false, 'ID transaksi tidak valid', null, 400);
        }

        $current = find_transaction($db, $id);

        if ($current === null) {
            respond(false, 'Transaksi tidak ditemukan', null, 404);
        }

        $db->begin_transaction();

        try {
            foreach ($current['items'] as $item) {
                $stmt = $db->prepare(
                    'INSERT INTO cashier_stocks (cashier_id, product_id, quantity)
                     VALUES (?, ?, ?)
                     ON DUPLICATE KEY UPDATE quantity = quantity + VALUES(quantity)'
                );
                $stmt->bind_param('iii', $current['cashier_id'], $item['product_id'], $item['quantity']);
                $stmt->execute();
                $stmt->close();
            }

            $stmt = $db->prepare('DELETE FROM transaction_details WHERE transaction_id = ?');
            $stmt->bind_param('i', $id);
            $stmt->execute();
            $stmt->close();

            $stmt = $db->prepare('DELETE FROM transactions WHERE id = ?');
            $stmt->bind_param('i', $id);
            $stmt->execute();
            $stmt->close();

            $db->commit();
        } catch (mysqli_sql_exception $e) {
            $db->rollback();
            respond(false, 'Gagal menghapus transaksi', null, 500);
        }

        respond(true, 'Transaksi berhasil dihapus');
    }

    respond(false, 'Method tidak didukung', null, 405);
} catch (mysqli_sql_exception $e) {
    respond(false, 'Terjadi kesalahan database', null, 500);
}
