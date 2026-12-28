<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * Resource: DISTRIBUTIONS (distribusi stok dari manager ke kasir)
 *
 * GET    /api/distributions.php            -> list (page, limit)
 * GET    /api/distributions.php?id=5       -> detail
 * POST   /api/distributions.php            -> tambah distribusi (stok produk berkurang, stok kasir bertambah)
 * PUT    /api/distributions.php?id=5       -> ubah distribusi (stok lama dikembalikan lalu stok baru diterapkan)
 * DELETE /api/distributions.php?id=5       -> hapus distribusi (stok dikembalikan)
 *
 * Semua endpoint wajib header: Authorization: Bearer <token>
 */

$db = db();
require_auth($db);

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

const DISTRIBUTION_SELECT = 'SELECT sd.id, sd.manager_id, sd.cashier_id, sd.product_id, sd.quantity,
                                    sd.note, sd.distribution_date,
                                    m.name AS manager_name, c.name AS cashier_name,
                                    p.name AS product_name, p.sku
                             FROM stock_distributions sd
                             JOIN users m ON m.id = sd.manager_id
                             JOIN users c ON c.id = sd.cashier_id
                             JOIN products p ON p.id = sd.product_id';

/**
 * Normalisasi tipe data distribusi.
 */
function format_distribution(array $row): array
{
    return [
        'id' => (int) $row['id'],
        'manager_id' => (int) $row['manager_id'],
        'cashier_id' => (int) $row['cashier_id'],
        'product_id' => (int) $row['product_id'],
        'quantity' => (int) $row['quantity'],
        'note' => $row['note'] ?? '',
        'distribution_date' => $row['distribution_date'],
        'manager_name' => $row['manager_name'],
        'cashier_name' => $row['cashier_name'],
        'product_name' => $row['product_name'],
        'sku' => $row['sku'],
    ];
}

function find_distribution(mysqli $db, int $id): ?array
{
    $row = fetch_one($db, DISTRIBUTION_SELECT . ' WHERE sd.id = ?', 'i', [$id]);

    return $row === null ? null : format_distribution($row);
}

/**
 * Validasi input distribusi.
 *
 * @return array{manager_id:int,cashier_id:int,product_id:int,quantity:int,note:string}
 */
function distribution_input(array $input): array
{
    $managerId = (int) ($input['manager_id'] ?? 0);
    $cashierId = (int) ($input['cashier_id'] ?? 0);
    $productId = (int) ($input['product_id'] ?? 0);
    $quantity = (int) ($input['quantity'] ?? 0);
    $note = trim((string) ($input['note'] ?? ''));

    if ($managerId < 1 || $cashierId < 1 || $productId < 1) {
        respond(false, 'Manager, kasir, dan produk wajib dipilih', null, 422);
    }

    if ($quantity < 1) {
        respond(false, 'Jumlah stok harus lebih dari 0', null, 422);
    }

    return [
        'manager_id' => $managerId,
        'cashier_id' => $cashierId,
        'product_id' => $productId,
        'quantity' => $quantity,
        'note' => $note,
    ];
}

/**
 * Terapkan distribusi: kurangi stok produk utama, tambah stok kasir.
 */
function apply_distribution(mysqli $db, array $data): void
{
    assert_role($db, $data['manager_id'], 'manager', 'Manager');
    assert_role($db, $data['cashier_id'], 'kasir', 'Kasir');

    $product = fetch_one($db, 'SELECT stock FROM products WHERE id = ? FOR UPDATE', 'i', [$data['product_id']]);

    if ($product === null) {
        throw new RuntimeException('Produk tidak ditemukan');
    }

    if ((int) $product['stock'] < $data['quantity']) {
        throw new RuntimeException('Stok utama tidak mencukupi (tersedia ' . $product['stock'] . ')');
    }

    $stmt = $db->prepare('UPDATE products SET stock = stock - ? WHERE id = ?');
    $stmt->bind_param('ii', $data['quantity'], $data['product_id']);
    $stmt->execute();
    $stmt->close();

    $stmt = $db->prepare(
        'INSERT INTO cashier_stocks (cashier_id, product_id, quantity)
         VALUES (?, ?, ?)
         ON DUPLICATE KEY UPDATE quantity = quantity + VALUES(quantity)'
    );
    $stmt->bind_param('iii', $data['cashier_id'], $data['product_id'], $data['quantity']);
    $stmt->execute();
    $stmt->close();
}

/**
 * Batalkan efek distribusi: kembalikan stok produk utama, kurangi stok kasir.
 */
function revert_distribution(mysqli $db, array $dist): void
{
    $stmt = $db->prepare('UPDATE products SET stock = stock + ? WHERE id = ?');
    $stmt->bind_param('ii', $dist['quantity'], $dist['product_id']);
    $stmt->execute();
    $stmt->close();

    $row = fetch_one(
        $db,
        'SELECT quantity FROM cashier_stocks WHERE cashier_id = ? AND product_id = ? FOR UPDATE',
        'ii',
        [$dist['cashier_id'], $dist['product_id']]
    );

    if ($row === null || (int) $row['quantity'] < $dist['quantity']) {
        throw new RuntimeException('Stok kasir tidak mencukupi untuk membatalkan distribusi ini');
    }

    $stmt = $db->prepare(
        'UPDATE cashier_stocks SET quantity = quantity - ? WHERE cashier_id = ? AND product_id = ?'
    );
    $stmt->bind_param('iii', $dist['quantity'], $dist['cashier_id'], $dist['product_id']);
    $stmt->execute();
    $stmt->close();
}

try {
    // ---------------------------------------------------------------
    // GET: list atau detail
    // ---------------------------------------------------------------
    if ($method === 'GET') {
        $id = query_int('id');

        if ($id !== null) {
            $distribution = find_distribution($db, $id);

            if ($distribution === null) {
                respond(false, 'Distribusi tidak ditemukan', null, 404);
            }

            respond(true, 'Detail distribusi berhasil diambil', $distribution);
        }

        [$page, $limit, $offset] = pagination();

        $total = count_rows($db, 'SELECT COUNT(*) FROM stock_distributions');

        $rows = fetch_all(
            $db,
            DISTRIBUTION_SELECT . ' ORDER BY sd.distribution_date DESC, sd.id DESC LIMIT ? OFFSET ?',
            'ii',
            [$limit, $offset]
        );

        respond(
            true,
            'Data distribusi berhasil diambil',
            array_map('format_distribution', $rows),
            200,
            pagination_meta($page, $limit, $total)
        );
    }

    // ---------------------------------------------------------------
    // POST: tambah distribusi
    // ---------------------------------------------------------------
    if ($method === 'POST') {
        $data = distribution_input(json_input());

        $db->begin_transaction();

        try {
            apply_distribution($db, $data);

            $stmt = $db->prepare(
                'INSERT INTO stock_distributions (manager_id, cashier_id, product_id, quantity, note)
                 VALUES (?, ?, ?, ?, ?)'
            );
            $stmt->bind_param('iiiis', $data['manager_id'], $data['cashier_id'], $data['product_id'], $data['quantity'], $data['note']);
            $stmt->execute();
            $newId = (int) $db->insert_id;
            $stmt->close();

            $db->commit();
        } catch (RuntimeException $e) {
            $db->rollback();
            respond(false, $e->getMessage(), null, 422);
        }

        respond(true, 'Distribusi stok berhasil disimpan', find_distribution($db, $newId), 201);
    }

    // ---------------------------------------------------------------
    // PUT / PATCH: ubah distribusi
    // ---------------------------------------------------------------
    if ($method === 'PUT' || $method === 'PATCH') {
        $id = query_int('id');

        if ($id === null || $id < 1) {
            respond(false, 'ID distribusi tidak valid', null, 400);
        }

        $current = find_distribution($db, $id);

        if ($current === null) {
            respond(false, 'Distribusi tidak ditemukan', null, 404);
        }

        $data = distribution_input(json_input());

        $db->begin_transaction();

        try {
            revert_distribution($db, $current);
            apply_distribution($db, $data);

            $stmt = $db->prepare(
                'UPDATE stock_distributions
                 SET manager_id = ?, cashier_id = ?, product_id = ?, quantity = ?, note = ?
                 WHERE id = ?'
            );
            $stmt->bind_param('iiiisi', $data['manager_id'], $data['cashier_id'], $data['product_id'], $data['quantity'], $data['note'], $id);
            $stmt->execute();
            $stmt->close();

            $db->commit();
        } catch (RuntimeException $e) {
            $db->rollback();
            respond(false, $e->getMessage(), null, 422);
        }

        respond(true, 'Distribusi stok berhasil diperbarui', find_distribution($db, $id));
    }

    // ---------------------------------------------------------------
    // DELETE: hapus distribusi
    // ---------------------------------------------------------------
    if ($method === 'DELETE') {
        $id = query_int('id');

        if ($id === null || $id < 1) {
            respond(false, 'ID distribusi tidak valid', null, 400);
        }

        $current = find_distribution($db, $id);

        if ($current === null) {
            respond(false, 'Distribusi tidak ditemukan', null, 404);
        }

        $db->begin_transaction();

        try {
            revert_distribution($db, $current);

            $stmt = $db->prepare('DELETE FROM stock_distributions WHERE id = ?');
            $stmt->bind_param('i', $id);
            $stmt->execute();
            $stmt->close();

            $db->commit();
        } catch (RuntimeException $e) {
            $db->rollback();
            respond(false, $e->getMessage(), null, 422);
        }

        respond(true, 'Distribusi stok berhasil dihapus');
    }

    respond(false, 'Method tidak didukung', null, 405);
} catch (mysqli_sql_exception $e) {
    respond(false, 'Terjadi kesalahan database', null, 500);
}
