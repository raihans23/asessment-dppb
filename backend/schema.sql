-- =====================================================================
-- TransiStock API - Skema Database + Data Awal
-- Import file ini lewat phpMyAdmin / CLI:
--   mysql -u root -p < schema.sql
--
-- Jika hosting sudah menyediakan database (cPanel/InfinityFree),
-- lewati dua baris CREATE DATABASE + USE di bawah, lalu pilih database
-- tersebut di phpMyAdmin sebelum mengimpor.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS `transistock_api`
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE `transistock_api`;

SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS `api_tokens`;
DROP TABLE IF EXISTS `transaction_details`;
DROP TABLE IF EXISTS `transactions`;
DROP TABLE IF EXISTS `stock_distributions`;
DROP TABLE IF EXISTS `cashier_stocks`;
DROP TABLE IF EXISTS `products`;
DROP TABLE IF EXISTS `categories`;
DROP TABLE IF EXISTS `users`;

SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
-- users
-- ---------------------------------------------------------------------
CREATE TABLE `users` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(100) NOT NULL,
  `username` VARCHAR(50) NOT NULL,
  `email` VARCHAR(100) NOT NULL,
  `password` VARCHAR(255) NOT NULL,
  `role` ENUM('admin','manager','kasir') NOT NULL DEFAULT 'kasir',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_username` (`username`),
  UNIQUE KEY `uq_users_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- api_tokens (access token & refresh token, disimpan dalam bentuk hash)
-- ---------------------------------------------------------------------
CREATE TABLE `api_tokens` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` INT UNSIGNED NOT NULL,
  `token_hash` CHAR(64) NOT NULL,
  `type` ENUM('access','refresh') NOT NULL DEFAULT 'access',
  `expires_at` DATETIME NOT NULL,
  `revoked_at` DATETIME NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_api_tokens_hash` (`token_hash`),
  KEY `idx_api_tokens_user` (`user_id`),
  CONSTRAINT `fk_api_tokens_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- categories
-- ---------------------------------------------------------------------
CREATE TABLE `categories` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(100) NOT NULL,
  `description` VARCHAR(255) NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_categories_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- products
-- ---------------------------------------------------------------------
CREATE TABLE `products` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `category_id` INT UNSIGNED NULL DEFAULT NULL,
  `name` VARCHAR(150) NOT NULL,
  `sku` VARCHAR(50) NOT NULL,
  `description` TEXT NULL,
  `price` DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  `stock` INT NOT NULL DEFAULT 0,
  `min_stock` INT NOT NULL DEFAULT 0,
  `image_url` VARCHAR(255) NULL DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_products_sku` (`sku`),
  KEY `idx_products_name` (`name`),
  KEY `idx_products_category` (`category_id`),
  CONSTRAINT `fk_products_category` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- cashier_stocks (stok produk yang dipegang tiap kasir)
-- ---------------------------------------------------------------------
CREATE TABLE `cashier_stocks` (
  `cashier_id` INT UNSIGNED NOT NULL,
  `product_id` INT UNSIGNED NOT NULL,
  `quantity` INT NOT NULL DEFAULT 0,
  PRIMARY KEY (`cashier_id`, `product_id`),
  CONSTRAINT `fk_cashier_stocks_user` FOREIGN KEY (`cashier_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_cashier_stocks_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- stock_distributions
-- ---------------------------------------------------------------------
CREATE TABLE `stock_distributions` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `manager_id` INT UNSIGNED NOT NULL,
  `cashier_id` INT UNSIGNED NOT NULL,
  `product_id` INT UNSIGNED NOT NULL,
  `quantity` INT NOT NULL,
  `note` VARCHAR(255) NULL DEFAULT NULL,
  `distribution_date` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_distributions_manager` (`manager_id`),
  KEY `idx_distributions_cashier` (`cashier_id`),
  KEY `idx_distributions_product` (`product_id`),
  CONSTRAINT `fk_distributions_manager` FOREIGN KEY (`manager_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_distributions_cashier` FOREIGN KEY (`cashier_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_distributions_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- transactions
-- ---------------------------------------------------------------------
CREATE TABLE `transactions` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `cashier_id` INT UNSIGNED NOT NULL,
  `total` DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  `payment` DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  `change_amount` DECIMAL(14,2) NOT NULL DEFAULT 0.00,
  `note` VARCHAR(255) NULL DEFAULT NULL,
  `transaction_date` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_transactions_cashier` (`cashier_id`),
  CONSTRAINT `fk_transactions_cashier` FOREIGN KEY (`cashier_id`) REFERENCES `users` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- transaction_details
-- ---------------------------------------------------------------------
CREATE TABLE `transaction_details` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `transaction_id` INT UNSIGNED NOT NULL,
  `product_id` INT UNSIGNED NOT NULL,
  `quantity` INT NOT NULL,
  `price` DECIMAL(14,2) NOT NULL,
  `subtotal` DECIMAL(14,2) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_details_transaction` (`transaction_id`),
  KEY `idx_details_product` (`product_id`),
  CONSTRAINT `fk_details_transaction` FOREIGN KEY (`transaction_id`) REFERENCES `transactions` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_details_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================================
-- DATA AWAL
-- Password semua akun: admin123 / manager123 / kasir123 (hash bcrypt)
-- =====================================================================

INSERT INTO `users` (`id`, `name`, `username`, `email`, `password`, `role`) VALUES
(1, 'Administrator', 'admin', 'admin@transistock.test', '$2y$10$TmpyegZZWjVK/OPwvtO16.b32btCDFEHbCXfpfu/uHb/kI5r3Eupe', 'admin'),
(2, 'Manager Toko', 'manager', 'manager@transistock.test', '$2y$10$hskLunw1xD2ujqCkfByMtO.Yj/KxA51aKX12SFe0yTaG1SNQcVTiO', 'manager'),
(3, 'Kasir Toko', 'kasir', 'kasir@transistock.test', '$2y$10$MogXCcK3Ybq3nxw.qld.pO6Qav7Yufp4nU6nEJM3LcNJC7.oULioy', 'kasir'),
(4, 'Kasir Shift Malam', 'kasir2', 'kasir2@transistock.test', '$2y$10$MogXCcK3Ybq3nxw.qld.pO6Qav7Yufp4nU6nEJM3LcNJC7.oULioy', 'kasir');

INSERT INTO `categories` (`id`, `name`, `description`) VALUES
(1, 'Pakaian', 'Kaos, kemeja, celana, jaket, dan sweater'),
(2, 'Elektronik', 'Aksesoris gadget dan perlengkapan elektronik'),
(3, 'Aksesoris', 'Topi, tas, dompet, kacamata, dan jam tangan'),
(4, 'Peralatan', 'Peralatan rumah tangga dan kebutuhan harian'),
(5, 'Sepatu', 'Sneakers, sandal, sepatu running, dan sepatu formal');

INSERT INTO `products` (`id`, `category_id`, `name`, `sku`, `description`, `price`, `stock`, `min_stock`, `image_url`) VALUES
(1, 1, 'Kaos Polos Cotton Combed 30s', 'PKL-001', 'Kaos polos bahan cotton combed 30s, nyaman dipakai harian.', 65000, 40, 10, 'https://picsum.photos/seed/ts-p01/600/400'),
(2, 1, 'Kemeja Flanel Lengan Panjang', 'PKL-002', 'Kemeja flanel motif kotak dengan bahan tebal.', 185000, 24, 5, 'https://picsum.photos/seed/ts-p02/600/400'),
(3, 1, 'Celana Chino Slim Fit', 'PKL-003', 'Celana chino potongan slim fit berbagai warna.', 215000, 18, 5, 'https://picsum.photos/seed/ts-p03/600/400'),
(4, 1, 'Jaket Bomber Kanvas', 'PKL-004', 'Jaket bomber bahan kanvas dengan lapisan dalam.', 275000, 12, 4, 'https://picsum.photos/seed/ts-p04/600/400'),
(5, 1, 'Sweater Rajut Crewneck', 'PKL-005', 'Sweater rajut lembut untuk cuaca dingin.', 195000, 3, 5, 'https://picsum.photos/seed/ts-p05/600/400'),
(6, 2, 'Power Bank 10.000 mAh', 'ELK-001', 'Power bank cepat isi dengan dua port USB.', 145000, 30, 8, 'https://picsum.photos/seed/ts-p06/600/400'),
(7, 2, 'Charger Fast Charging 33W', 'ELK-002', 'Charger adaptor 33W dengan perlindungan arus lebih.', 95000, 45, 10, 'https://picsum.photos/seed/ts-p07/600/400'),
(8, 2, 'Mouse Wireless Silent', 'ELK-003', 'Mouse nirkabel senyap dengan sensor optik 1600 DPI.', 89000, 26, 6, 'https://picsum.photos/seed/ts-p08/600/400'),
(9, 2, 'Keyboard Mechanical TKL', 'ELK-004', 'Keyboard mekanikal tenkeyless dengan switch biru.', 425000, 9, 3, 'https://picsum.photos/seed/ts-p09/600/400'),
(10, 2, 'Speaker Bluetooth Mini', 'ELK-005', 'Speaker portabel dengan baterai tahan 8 jam.', 165000, 4, 6, 'https://picsum.photos/seed/ts-p10/600/400'),
(11, 2, 'Kabel Data USB-C 1m', 'ELK-006', 'Kabel data dan pengisian cepat USB-C 1 meter.', 35000, 80, 20, 'https://picsum.photos/seed/ts-p11/600/400'),
(12, 3, 'Topi Baseball Polos', 'AKS-001', 'Topi baseball polos dengan pengait belakang.', 55000, 35, 10, 'https://picsum.photos/seed/ts-p12/600/400'),
(13, 3, 'Tas Ransel Kanvas', 'AKS-002', 'Ransel kanvas dengan kompartemen laptop 14 inci.', 210000, 14, 5, 'https://picsum.photos/seed/ts-p13/600/400'),
(14, 3, 'Dompet Kulit Sintetis', 'AKS-003', 'Dompet lipat dengan banyak slot kartu.', 120000, 22, 6, 'https://picsum.photos/seed/ts-p14/600/400'),
(15, 3, 'Kacamata Hitam UV400', 'AKS-004', 'Kacamata hitam dengan perlindungan sinar UV400.', 135000, 16, 5, 'https://picsum.photos/seed/ts-p15/600/400'),
(16, 3, 'Jam Tangan Analog', 'AKS-005', 'Jam tangan analog dengan tali kulit sintetis.', 320000, 7, 3, 'https://picsum.photos/seed/ts-p16/600/400'),
(17, 4, 'Botol Minum Tumbler 500ml', 'PRL-001', 'Tumbler stainless 500 ml tahan panas dan dingin.', 75000, 42, 12, 'https://picsum.photos/seed/ts-p17/600/400'),
(18, 4, 'Payung Lipat Anti Angin', 'PRL-002', 'Payung lipat rangka fiber anti angin.', 68000, 28, 8, 'https://picsum.photos/seed/ts-p18/600/400'),
(19, 4, 'Lampu Meja LED', 'PRL-003', 'Lampu meja LED dengan tiga tingkat kecerahan.', 125000, 11, 4, 'https://picsum.photos/seed/ts-p19/600/400'),
(20, 4, 'Rak Serbaguna 3 Tingkat', 'PRL-004', 'Rak plastik serbaguna tiga tingkat.', 175000, 2, 4, 'https://picsum.photos/seed/ts-p20/600/400'),
(21, 5, 'Sepatu Sneakers Putih', 'SPT-001', 'Sneakers putih dengan sol karet anti selip.', 385000, 15, 4, 'https://picsum.photos/seed/ts-p21/600/400'),
(22, 5, 'Sandal Slides EVA', 'SPT-002', 'Sandal slides bahan EVA ringan dan empuk.', 79000, 50, 15, 'https://picsum.photos/seed/ts-p22/600/400'),
(23, 5, 'Sepatu Running Mesh', 'SPT-003', 'Sepatu lari bahan mesh dengan bantalan empuk.', 450000, 10, 3, 'https://picsum.photos/seed/ts-p23/600/400'),
(24, 5, 'Sepatu Kulit Formal', 'SPT-004', 'Sepatu formal kulit sintetis untuk kerja.', 525000, 6, 2, 'https://picsum.photos/seed/ts-p24/600/400');

INSERT INTO `cashier_stocks` (`cashier_id`, `product_id`, `quantity`) VALUES
(3, 1, 5),
(3, 6, 4),
(3, 12, 3),
(3, 17, 4),
(3, 21, 2),
(4, 2, 3),
(4, 7, 5),
(4, 13, 2);

INSERT INTO `stock_distributions` (`id`, `manager_id`, `cashier_id`, `product_id`, `quantity`, `note`, `distribution_date`) VALUES
(1, 2, 3, 1, 5, 'Stok awal shift pagi', NOW() - INTERVAL 4 DAY),
(2, 2, 3, 6, 4, 'Stok awal shift pagi', NOW() - INTERVAL 4 DAY),
(3, 2, 4, 2, 3, 'Stok awal shift malam', NOW() - INTERVAL 3 DAY),
(4, 2, 3, 12, 3, 'Restock aksesoris', NOW() - INTERVAL 2 DAY),
(5, 2, 3, 17, 4, 'Restock peralatan', NOW() - INTERVAL 2 DAY),
(6, 2, 4, 7, 5, 'Restock elektronik', NOW() - INTERVAL 1 DAY),
(7, 2, 3, 21, 2, 'Titipan sepatu', NOW() - INTERVAL 1 DAY),
(8, 2, 4, 13, 2, 'Titipan tas', NOW() - INTERVAL 6 HOUR);

INSERT INTO `transactions` (`id`, `cashier_id`, `total`, `payment`, `change_amount`, `note`, `transaction_date`) VALUES
(1, 3, 275000.00, 300000.00, 25000.00, 'Transaksi contoh', NOW() - INTERVAL 2 DAY),
(2, 4, 185000.00, 200000.00, 15000.00, 'Transaksi contoh', NOW() - INTERVAL 1 DAY);

INSERT INTO `transaction_details` (`transaction_id`, `product_id`, `quantity`, `price`, `subtotal`) VALUES
(1, 1, 2, 65000.00, 130000.00),
(1, 6, 1, 145000.00, 145000.00),
(2, 2, 1, 185000.00, 185000.00);
