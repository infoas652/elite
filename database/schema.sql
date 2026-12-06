CREATE DATABASE IF NOT EXISTS elite_fabrics
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE elite_fabrics;

-- Fabric types (e.g. برادي الشتر, قماش كنب, etc.)
CREATE TABLE fabrics (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    name_ar VARCHAR(100) NOT NULL,
    description TEXT,
    description_ar TEXT,
    category ENUM('neutral','warm','cold') NOT NULL DEFAULT 'neutral',
    image_url VARCHAR(500),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Individual colors within a fabric
CREATE TABLE fabric_colors (
    id INT AUTO_INCREMENT PRIMARY KEY,
    fabric_id INT NOT NULL,
    name_ar VARCHAR(100) NOT NULL,
    code VARCHAR(10) NOT NULL,
    hex_color VARCHAR(7) DEFAULT '#CCCCCC',
    image_url VARCHAR(500),
    stock_meters DECIMAL(10,2) DEFAULT 0,
    min_order_meters DECIMAL(10,2) DEFAULT 1,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (fabric_id) REFERENCES fabrics(id) ON DELETE CASCADE,
    INDEX idx_fabric_code (fabric_id, code)
) ENGINE=InnoDB;

-- Customers
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    address TEXT NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_phone (phone)
) ENGINE=InnoDB;

-- Orders
CREATE TABLE orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    status ENUM('pending','accepted','cutting','delivering','delivered') DEFAULT 'pending',
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id),
    INDEX idx_user_status (user_id, status)
) ENGINE=InnoDB;

-- Order line items
CREATE TABLE order_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    fabric_color_id INT NOT NULL,
    meters DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
    FOREIGN KEY (fabric_color_id) REFERENCES fabric_colors(id)
) ENGINE=InnoDB;

-- Home banners (managed from admin panel)
CREATE TABLE banners (
    id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(200),
    image_url VARCHAR(500) NOT NULL,
    link_url VARCHAR(500),
    sort_order INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Push notification tokens
CREATE TABLE fcm_tokens (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    token VARCHAR(500) NOT NULL,
    device_type ENUM('android','ios') DEFAULT 'android',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE KEY unique_token (token),
    INDEX idx_user (user_id)
) ENGINE=InnoDB;

-- Notifications sent from admin
CREATE TABLE notifications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    body TEXT NOT NULL,
    target ENUM('all','user') DEFAULT 'all',
    target_user_id INT,
    sent_count INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (target_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Admin/employee users with role-based permissions
CREATE TABLE admins (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    name VARCHAR(100) NOT NULL,
    role ENUM('admin','employee') DEFAULT 'employee',
    permissions JSON,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Permissions JSON example:
-- Admin: null (has all permissions)
-- Employee: ["orders","inventory"] (only orders and inventory access)
-- Available permissions: dashboard, orders, fabrics, inventory, banners, customers, notifications, employees

-- Seed: sample fabric
INSERT INTO fabrics (name, name_ar, description_ar, category) VALUES
('Shutter Blinds', 'برادي الشتر', 'أناقة وخصوصية في كل تفصيلة', 'neutral');

-- Seed: sample colors
INSERT INTO fabric_colors (fabric_id, name_ar, code, hex_color, stock_meters) VALUES
(1, 'بيج فاتح',   '101', '#D4C5A9', 150),
(1, 'بيج رملي',   '102', '#C2B280', 200),
(1, 'كاكي',       '103', '#C3B091', 100),
(1, 'رمادي فاتح', '104', '#A9A9A9', 180),
(1, 'رمادي غامق', '105', '#696969', 120),
(1, 'أسود مطفي',  '106', '#2C2C2C', 250),
(1, 'أوف وايت',   '107', '#FAF0E6', 300),
(1, 'كريمي',      '108', '#FFFDD0', 175);
