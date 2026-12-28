<?php

declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

/**
 * Resource: PRODUCTS
 *
 * GET    /api/products.php                 -> list (search, category_id, page, limit)
 * GET    /api/products.php?id=5            -> detail satu produk
 * POST   /api/products.php                 -> tambah produk
 * PUT    /api/products.php?id=5            -> ubah produk (PATCH juga diterima)
 * DELETE /api/products.php?id=5            -> hapus produk
 *
 * Semua endpoint wajib header: Authorization: Bearer <token>
 */

$db = db();
require_auth($db);

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

const PRODUCT_SELECT = 'SELECT p.id, p.category_id, c.name AS category_name, p.name, p.sku,
                               p.description, p.price, p.stock, p.min_stock, p.image_url,
                               p.created_at, p.updated_at
                        FROM products p
                        LEFT JOIN categories c ON c.id = p.category_id';

/**
 * Normalisasi tipe data produk sebelum dikirim ke klien.
 */
function format_product(array $row): array
{
    return [
        'id' => (int) $row['id'],
        'category_id' => $row['category_id'] === null ? null : (int) $row['category_id'],
        'category_name' => $row['category_name'],
        'name' => $row['name'],
        'sku' => $row['sku'],
        'description' => $row['description'] ?? '',
        'price' => (float) $row['price'],
        'stock' => (int) $row['stock'],
        'min_stock' => (int) $row['min_stock'],
        'image_url' => $row['image_url'],
        'created_at' => $row['created_at'],
        'updated_at' => $row['updated_at'],
    ];
}

/**
 * Ambil & validasi input produk. Menghentikan request dengan 422 jika tidak valid.
 *
 * @return array{category_id:?int,name:string,sku:string,description:string,price:float,stock:int,min_stock:int,image_url:?string}
 */
function product_input(array $input): array
{
    $name = trim((string) ($input['name'] ?? ''));
    $sku = trim((string) ($input['sku'] ?? ''));
    $description = trim((string) ($input['description'] ?? ''));
    $price = $input['price'] ?? null;
    $stock = $input['stock'] ?? null;
    $minStock = $input['min_stock'] ?? 0;
    $imageUrl = trim((string) ($input['image_url'] ?? ''));
    $categoryId = $input['category_id'] ?? null;

    if ($name === '' || $sku === '') {
        respond(false, 'Nama dan SKU produk wajib diisi', null, 422);
    }

    if (!is_numeric($price) || !is_numeric($stock) || !is_numeric($minStock)) {
        respond(false, 'Harga, stok, dan batas minimum harus berupa angka', null, 422);
    }

    if ((float) $price < 0 || (int) $stock < 0 || (int) $minStock < 0) {
        respond(false, 'Harga, stok, dan batas minimum tidak boleh negatif', null, 422);
    }

    if ($categoryId === '' || $categoryId === null) {
        $categoryId = null;
    } else {
        $categoryId = filter_var($categoryId, FILTER_VALIDATE_INT);

        if ($categoryId === false || $categoryId < 1) {
            respond(false, 'Kategori tidak valid', null, 422);
        }
    }

    if ($imageUrl !== '' && filter_var($imageUrl, FILTER_VALIDATE_URL) === false) {
        respond(false, 'URL gambar tidak valid', null, 422);
    }

    return [
        'category_id' => $categoryId,
        'name' => $name,
        'sku' => $sku,
        'description' => $description,
        'price' => (float) $price,
        'stock' => (int) $stock,
        'min_stock' => (int) $minStock,
        'image_url' => $imageUrl === '' ? null : $imageUrl,
    ];
}

/**
 * Cari satu produk (dengan nama kategori).
 */
function find_product(mysqli $db, int $id): ?array
{
    $row = fetch_one($db, PRODUCT_SELECT . ' WHERE p.id = ?', 'i', [$id]);

    return $row === null ? null : format_product($row);
}

try {
    // ---------------------------------------------------------------
    // GET: list (dengan search + pagination) atau detail (?id=)
    // ---------------------------------------------------------------
    if ($method === 'GET') {
        $id = query_int('id');

        if ($id !== null) {
            $product = find_product($db, $id);

            if ($product === null) {
                respond(false, 'Produk tidak ditemukan', null, 404);
            }

            respond(true, 'Detail produk berhasil diambil', $product);
        }

        $search = trim((string) ($_GET['search'] ?? ''));
        $categoryId = query_int('category_id');

        [$page, $limit, $offset] = pagination();

        $where = [];
        $types = '';
        $params = [];

        if ($search !== '') {
            $where[] = '(p.name LIKE ? OR p.sku LIKE ?)';
            $types .= 'ss';
            $params[] = '%' . $search . '%';
            $params[] = '%' . $search . '%';
        }

        if ($categoryId !== null) {
            $where[] = 'p.category_id = ?';
            $types .= 'i';
            $params[] = $categoryId;
        }

        $whereSql = $where === [] ? '' : ' WHERE ' . implode(' AND ', $where);

        $total = count_rows(
            $db,
            'SELECT COUNT(*) FROM products p' . $whereSql,
            $types,
            $params
        );

        $rows = fetch_all(
            $db,
            PRODUCT_SELECT . $whereSql . ' ORDER BY p.id DESC LIMIT ? OFFSET ?',
            $types . 'ii',
            [...$params, $limit, $offset]
        );

        respond(
            true,
            'Data produk berhasil diambil',
            array_map('format_product', $rows),
            200,
            pagination_meta($page, $limit, $total)
        );
    }

    // ---------------------------------------------------------------
    // POST: tambah produk
    // ---------------------------------------------------------------
    if ($method === 'POST') {
        $data = product_input(json_input());

        $stmt = $db->prepare(
            'INSERT INTO products (category_id, name, sku, description, price, stock, min_stock, image_url)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $stmt->bind_param(
            'isssdiis',
            $data['category_id'],
            $data['name'],
            $data['sku'],
            $data['description'],
            $data['price'],
            $data['stock'],
            $data['min_stock'],
            $data['image_url']
        );
        $stmt->execute();
        $newId = (int) $db->insert_id;
        $stmt->close();

        respond(true, 'Produk berhasil ditambahkan', find_product($db, $newId), 201);
    }

    // ---------------------------------------------------------------
    // PUT / PATCH: ubah produk
    // ---------------------------------------------------------------
    if ($method === 'PUT' || $method === 'PATCH') {
        $id = query_int('id');

        if ($id === null || $id < 1) {
            respond(false, 'ID produk tidak valid', null, 400);
        }

        if (find_product($db, $id) === null) {
            respond(false, 'Produk tidak ditemukan', null, 404);
        }

        $data = product_input(json_input());

        $stmt = $db->prepare(
            'UPDATE products
             SET category_id = ?, name = ?, sku = ?, description = ?, price = ?, stock = ?, min_stock = ?, image_url = ?
             WHERE id = ?'
        );
        $stmt->bind_param(
            'isssdiisi',
            $data['category_id'],
            $data['name'],
            $data['sku'],
            $data['description'],
            $data['price'],
            $data['stock'],
            $data['min_stock'],
            $data['image_url'],
            $id
        );
        $stmt->execute();
        $stmt->close();

        respond(true, 'Produk berhasil diperbarui', find_product($db, $id));
    }

    // ---------------------------------------------------------------
    // DELETE: hapus produk
    // ---------------------------------------------------------------
    if ($method === 'DELETE') {
        $id = query_int('id');

        if ($id === null || $id < 1) {
            respond(false, 'ID produk tidak valid', null, 400);
        }

        if (find_product($db, $id) === null) {
            respond(false, 'Produk tidak ditemukan', null, 404);
        }

        $stmt = $db->prepare('DELETE FROM products WHERE id = ?');
        $stmt->bind_param('i', $id);

        try {
            $stmt->execute();
        } catch (mysqli_sql_exception $e) {
            if ($e->getCode() === 1451) {
                respond(
                    false,
                    'Produk tidak dapat dihapus karena sudah dipakai pada transaksi atau distribusi',
                    null,
                    409
                );
            }

            throw $e;
        }

        $stmt->close();

        respond(true, 'Produk berhasil dihapus');
    }

    respond(false, 'Method tidak didukung', null, 405);
} catch (mysqli_sql_exception $e) {
    if ($e->getCode() === 1062) {
        respond(false, 'SKU sudah digunakan produk lain', null, 409);
    }

    if ($e->getCode() === 1452) {
        respond(false, 'Kategori tidak ditemukan', null, 422);
    }

    respond(false, 'Terjadi kesalahan database', null, 500);
}
