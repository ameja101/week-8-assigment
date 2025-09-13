-- ecommerce_schema.sql
-- E-commerce database schema (MySQL / InnoDB, utf8mb4)
-- Save as ecommerce_schema.sql and run: mysql -u <user> -p < ecommerce_schema.sql

-- Safety: drop database if exists (uncomment if you want to reset)
DROP DATABASE IF EXISTS `ecommerce_db`;

CREATE DATABASE `ecommerce_db`
  CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_unicode_ci;

USE `ecommerce_db`;

-- =========================
-- Lookup / ENUM-like tables
-- =========================

CREATE TABLE payment_methods (
  payment_method_id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  method_name VARCHAR(50) NOT NULL UNIQUE,         -- e.g., 'Credit Card', 'PayPal', 'Bank Transfer'
  PRIMARY KEY (payment_method_id)
) ENGINE=InnoDB;

CREATE TABLE order_status (
  order_status_id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  status_name VARCHAR(30) NOT NULL UNIQUE,         -- e.g., 'pending', 'processing', 'shipped', 'delivered', 'cancelled'
  PRIMARY KEY (order_status_id)
) ENGINE=InnoDB;

CREATE TABLE payment_status (
  payment_status_id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  status_name VARCHAR(30) NOT NULL UNIQUE,         -- e.g., 'unpaid', 'paid', 'refunded', 'failed'
  PRIMARY KEY (payment_status_id)
) ENGINE=InnoDB;

-- =========================
-- Core tables
-- =========================

-- Customers (unique email)
CREATE TABLE customers (
  customer_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(255) NOT NULL,
  phone VARCHAR(30),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (customer_id),
  UNIQUE KEY uq_customers_email (email)
) ENGINE=InnoDB;

-- One-to-One example: customer_profiles
CREATE TABLE customer_profiles (
  customer_id BIGINT UNSIGNED NOT NULL,            -- PK and FK to customers (one-to-one)
  dob DATE,
  gender ENUM('male','female','other') DEFAULT NULL,
  newsletter_opt_in BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (customer_id),
  CONSTRAINT fk_customer_profiles_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Addresses: customers may have multiple addresses (One-to-Many)
CREATE TABLE addresses (
  address_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id BIGINT UNSIGNED NOT NULL,
  label VARCHAR(50), -- e.g., 'Home', 'Work'
  street VARCHAR(255) NOT NULL,
  city VARCHAR(100) NOT NULL,
  state VARCHAR(100),
  postal_code VARCHAR(30),
  country VARCHAR(100) NOT NULL,
  is_default BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (address_id),
  INDEX idx_addresses_customer (customer_id),
  CONSTRAINT fk_addresses_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Suppliers (One-to-Many: supplier -> products)
CREATE TABLE suppliers (
  supplier_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(200) NOT NULL,
  contact_email VARCHAR(255),
  phone VARCHAR(30),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (supplier_id)
) ENGINE=InnoDB;

-- Products
CREATE TABLE products (
  product_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sku VARCHAR(64) NOT NULL,                        -- stock keeping unit, unique
  name VARCHAR(255) NOT NULL,
  description TEXT,
  price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
  supplier_id INT UNSIGNED,
  stock_quantity INT NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (product_id),
  UNIQUE KEY uq_products_sku (sku),
  INDEX idx_products_supplier (supplier_id),
  CONSTRAINT fk_products_supplier
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Categories (many-to-many with products)
CREATE TABLE categories (
  category_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(150) NOT NULL,
  slug VARCHAR(150) NOT NULL,
  parent_category_id INT UNSIGNED DEFAULT NULL,
  PRIMARY KEY (category_id),
  UNIQUE KEY uq_categories_slug (slug),
  CONSTRAINT fk_categories_parent
    FOREIGN KEY (parent_category_id) REFERENCES categories(category_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Many-to-Many junction table product_categories
CREATE TABLE product_categories (
  product_id BIGINT UNSIGNED NOT NULL,
  category_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (product_id, category_id),
  INDEX idx_pc_category (category_id),
  CONSTRAINT fk_pc_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_pc_category
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;


-- Product images (One-to-Many: product -> images)
CREATE TABLE product_images (
  image_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  product_id BIGINT UNSIGNED NOT NULL,
  url VARCHAR(1000) NOT NULL,
  is_primary BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order INT NOT NULL DEFAULT 0,
  PRIMARY KEY (image_id),
  INDEX idx_images_product (product_id),
  CONSTRAINT fk_images_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Reviews: customer reviews for products (One-to-Many)
CREATE TABLE reviews (
  review_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  product_id BIGINT UNSIGNED NOT NULL,
  customer_id BIGINT UNSIGNED NOT NULL,
  rating TINYINT UNSIGNED NOT NULL CHECK (rating BETWEEN 1 AND 5),
  review_text TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (review_id),
  INDEX idx_reviews_product (product_id),
  INDEX idx_reviews_customer (customer_id),
  CONSTRAINT fk_reviews_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_reviews_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Orders (One-to-Many: customer -> orders)
CREATE TABLE orders (
  order_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id BIGINT UNSIGNED NOT NULL,
  shipping_address_id BIGINT UNSIGNED,                 -- reference to addresses table (one-to-one relation for this order)
  billing_address_id BIGINT UNSIGNED,
  order_status_id TINYINT UNSIGNED NOT NULL DEFAULT 1,
  payment_status_id TINYINT UNSIGNED NOT NULL DEFAULT 1,
  payment_method_id TINYINT UNSIGNED,
  total_amount DECIMAL(12,2) NOT NULL CHECK (total_amount >= 0),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (order_id),
  INDEX idx_orders_customer (customer_id),
  INDEX idx_orders_status (order_status_id),
  CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_shipping_address
    FOREIGN KEY (shipping_address_id) REFERENCES addresses(address_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_billing_address
    FOREIGN KEY (billing_address_id) REFERENCES addresses(address_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_order_status
    FOREIGN KEY (order_status_id) REFERENCES order_status(order_status_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_payment_status
    FOREIGN KEY (payment_status_id) REFERENCES payment_status(payment_status_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_payment_method
    FOREIGN KEY (payment_method_id) REFERENCES payment_methods(payment_method_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Order items (Many-to-One: order -> order_items; Many-to-One: product -> order_items)
CREATE TABLE order_items (
  order_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
  quantity INT UNSIGNED NOT NULL CHECK (quantity > 0),
  line_total DECIMAL(12,2) NOT NULL GENERATED ALWAYS AS (unit_price * quantity) VIRTUAL,
  PRIMARY KEY (order_id, product_id),
  INDEX idx_oi_product (product_id),
  CONSTRAINT fk_oi_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_oi_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Payments (One-to-One or One-to-Many depending on system; here, an order can have multiple payment attempts)
CREATE TABLE payments (
  payment_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_id BIGINT UNSIGNED NOT NULL,
  amount DECIMAL(12,2) NOT NULL CHECK (amount >= 0),
  payment_method_id TINYINT UNSIGNED,
  payment_status_id TINYINT UNSIGNED NOT NULL,
  transaction_reference VARCHAR(255),
  paid_at TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (payment_id),
  INDEX idx_payments_order (order_id),
  CONSTRAINT fk_payments_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_payments_method
    FOREIGN KEY (payment_method_id) REFERENCES payment_methods(payment_method_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT fk_payments_status
    FOREIGN KEY (payment_status_id) REFERENCES payment_status(payment_status_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Coupons (optional)
CREATE TABLE coupons (
  coupon_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  code VARCHAR(64) NOT NULL,
  description VARCHAR(255),
  discount_pct TINYINT UNSIGNED CHECK (discount_pct BETWEEN 0 AND 100),
  active BOOLEAN NOT NULL DEFAULT TRUE,
  starts_at DATE,
  ends_at DATE,
  PRIMARY KEY (coupon_id),
  UNIQUE KEY uq_coupons_code (code)
) ENGINE=InnoDB;

-- Order coupons (Many-to-Many style: order can have many coupons, coupon used in many orders)
CREATE TABLE order_coupons (
  order_id BIGINT UNSIGNED NOT NULL,
  coupon_id INT UNSIGNED NOT NULL,
  applied_amount DECIMAL(12,2) NOT NULL CHECK (applied_amount >= 0),
  PRIMARY KEY (order_id, coupon_id),
  CONSTRAINT fk_oc_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_oc_coupon
    FOREIGN KEY (coupon_id) REFERENCES coupons(coupon_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- =========================
-- Useful Indexes / Views / Sample constraints
-- =========================

-- Example view: product stock summary (optional)
CREATE OR REPLACE VIEW vw_product_stock AS
SELECT p.product_id, p.sku, p.name, p.stock_quantity, p.price, s.name AS supplier_name
FROM products p
LEFT JOIN suppliers s ON p.supplier_id = s.supplier_id;

-- =========================
-- Seed essential lookup rows (optional, helpful for testing)
-- =========================

INSERT INTO payment_methods (method_name) VALUES ('Credit Card'), ('PayPal'), ('Bank Transfer');
INSERT INTO order_status (status_name) VALUES ('pending'), ('processing'), ('shipped'), ('delivered'), ('cancelled');
INSERT INTO payment_status (status_name) VALUES ('unpaid'), ('paid'), ('refunded'), ('failed');

-- End of schema
-- ecommerce_schema.sql
-- E-commerce database schema (MySQL / InnoDB, utf8mb4)
-- Save as ecommerce_schema.sql and run: mysql -u <user> -p < ecommerce_schema.sql

-- Safety: drop database if exists (uncomment if you want to reset)
DROP DATABASE IF EXISTS `ecommerce_db`;

CREATE DATABASE `ecommerce_db`
  CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_unicode_ci;

USE `ecommerce_db`;

-- =========================
-- Lookup / ENUM-like tables
-- =========================

CREATE TABLE payment_methods (
  payment_method_id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  method_name VARCHAR(50) NOT NULL UNIQUE,         -- e.g., 'Credit Card', 'PayPal', 'Bank Transfer'
  PRIMARY KEY (payment_method_id)
) ENGINE=InnoDB;

CREATE TABLE order_status (
  order_status_id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  status_name VARCHAR(30) NOT NULL UNIQUE,         -- e.g., 'pending', 'processing', 'shipped', 'delivered', 'cancelled'
  PRIMARY KEY (order_status_id)
) ENGINE=InnoDB;

CREATE TABLE payment_status (
  payment_status_id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  status_name VARCHAR(30) NOT NULL UNIQUE,         -- e.g., 'unpaid', 'paid', 'refunded', 'failed'
  PRIMARY KEY (payment_status_id)
) ENGINE=InnoDB;

-- =========================
-- Core tables
-- =========================

-- Customers (unique email)
CREATE TABLE customers (
  customer_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(255) NOT NULL,
  phone VARCHAR(30),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (customer_id),
  UNIQUE KEY uq_customers_email (email)
) ENGINE=InnoDB;

-- One-to-One example: customer_profiles
CREATE TABLE customer_profiles (
  customer_id BIGINT UNSIGNED NOT NULL,            -- PK and FK to customers (one-to-one)
  dob DATE,
  gender ENUM('male','female','other') DEFAULT NULL,
  newsletter_opt_in BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (customer_id),
  CONSTRAINT fk_customer_profiles_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Addresses: customers may have multiple addresses (One-to-Many)
CREATE TABLE addresses (
  address_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id BIGINT UNSIGNED NOT NULL,
  label VARCHAR(50), -- e.g., 'Home', 'Work'
  street VARCHAR(255) NOT NULL,
  city VARCHAR(100) NOT NULL,
  state VARCHAR(100),
  postal_code VARCHAR(30),
  country VARCHAR(100) NOT NULL,
  is_default BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (address_id),
  INDEX idx_addresses_customer (customer_id),
  CONSTRAINT fk_addresses_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Suppliers (One-to-Many: supplier -> products)
CREATE TABLE suppliers (
  supplier_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(200) NOT NULL,
  contact_email VARCHAR(255),
  phone VARCHAR(30),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (supplier_id)
) ENGINE=InnoDB;

-- Products
CREATE TABLE products (
  product_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sku VARCHAR(64) NOT NULL,                        -- stock keeping unit, unique
  name VARCHAR(255) NOT NULL,
  description TEXT,
  price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
  supplier_id INT UNSIGNED,
  stock_quantity INT NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (product_id),
  UNIQUE KEY uq_products_sku (sku),
  INDEX idx_products_supplier (supplier_id),
  CONSTRAINT fk_products_supplier
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Categories (many-to-many with products)
CREATE TABLE categories (
  category_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(150) NOT NULL,
  slug VARCHAR(150) NOT NULL,
  parent_category_id INT UNSIGNED DEFAULT NULL,
  PRIMARY KEY (category_id),
  UNIQUE KEY uq_categories_slug (slug),
  CONSTRAINT fk_categories_parent
    FOREIGN KEY (parent_category_id) REFERENCES categories(category_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Many-to-Many junction table product_categories
CREATE TABLE product_categories (
  product_id BIGINT UNSIGNED NOT NULL,
  category_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (product_id, category_id),
  INDEX idx_pc_category (category_id),
  CONSTRAINT fk_pc_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_pc_category
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;


-- Product images (One-to-Many: product -> images)
CREATE TABLE product_images (
  image_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  product_id BIGINT UNSIGNED NOT NULL,
  url VARCHAR(1000) NOT NULL,
  is_primary BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order INT NOT NULL DEFAULT 0,
  PRIMARY KEY (image_id),
  INDEX idx_images_product (product_id),
  CONSTRAINT fk_images_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Reviews: customer reviews for products (One-to-Many)
CREATE TABLE reviews (
  review_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  product_id BIGINT UNSIGNED NOT NULL,
  customer_id BIGINT UNSIGNED NOT NULL,
  rating TINYINT UNSIGNED NOT NULL CHECK (rating BETWEEN 1 AND 5),
  review_text TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (review_id),
  INDEX idx_reviews_product (product_id),
  INDEX idx_reviews_customer (customer_id),
  CONSTRAINT fk_reviews_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_reviews_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Orders (One-to-Many: customer -> orders)
CREATE TABLE orders (
  order_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id BIGINT UNSIGNED NOT NULL,
  shipping_address_id BIGINT UNSIGNED,                 -- reference to addresses table (one-to-one relation for this order)
  billing_address_id BIGINT UNSIGNED,
  order_status_id TINYINT UNSIGNED NOT NULL DEFAULT 1,
  payment_status_id TINYINT UNSIGNED NOT NULL DEFAULT 1,
  payment_method_id TINYINT UNSIGNED,
  total_amount DECIMAL(12,2) NOT NULL CHECK (total_amount >= 0),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (order_id),
  INDEX idx_orders_customer (customer_id),
  INDEX idx_orders_status (order_status_id),
  CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_shipping_address
    FOREIGN KEY (shipping_address_id) REFERENCES addresses(address_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_billing_address
    FOREIGN KEY (billing_address_id) REFERENCES addresses(address_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_order_status
    FOREIGN KEY (order_status_id) REFERENCES order_status(order_status_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_payment_status
    FOREIGN KEY (payment_status_id) REFERENCES payment_status(payment_status_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  CONSTRAINT fk_orders_payment_method
    FOREIGN KEY (payment_method_id) REFERENCES payment_methods(payment_method_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Order items (Many-to-One: order -> order_items; Many-to-One: product -> order_items)
CREATE TABLE order_items (
  order_id BIGINT UNSIGNED NOT NULL,
  product_id BIGINT UNSIGNED NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
  quantity INT UNSIGNED NOT NULL CHECK (quantity > 0),
  line_total DECIMAL(12,2) NOT NULL GENERATED ALWAYS AS (unit_price * quantity) VIRTUAL,
  PRIMARY KEY (order_id, product_id),
  INDEX idx_oi_product (product_id),
  CONSTRAINT fk_oi_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_oi_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Payments (One-to-One or One-to-Many depending on system; here, an order can have multiple payment attempts)
CREATE TABLE payments (
  payment_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_id BIGINT UNSIGNED NOT NULL,
  amount DECIMAL(12,2) NOT NULL CHECK (amount >= 0),
  payment_method_id TINYINT UNSIGNED,
  payment_status_id TINYINT UNSIGNED NOT NULL,
  transaction_reference VARCHAR(255),
  paid_at TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (payment_id),
  INDEX idx_payments_order (order_id),
  CONSTRAINT fk_payments_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_payments_method
    FOREIGN KEY (payment_method_id) REFERENCES payment_methods(payment_method_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  CONSTRAINT fk_payments_status
    FOREIGN KEY (payment_status_id) REFERENCES payment_status(payment_status_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Coupons (optional)
CREATE TABLE coupons (
  coupon_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  code VARCHAR(64) NOT NULL,
  description VARCHAR(255),
  discount_pct TINYINT UNSIGNED CHECK (discount_pct BETWEEN 0 AND 100),
  active BOOLEAN NOT NULL DEFAULT TRUE,
  starts_at DATE,
  ends_at DATE,
  PRIMARY KEY (coupon_id),
  UNIQUE KEY uq_coupons_code (code)
) ENGINE=InnoDB;

-- Order coupons (Many-to-Many style: order can have many coupons, coupon used in many orders)
CREATE TABLE order_coupons (
  order_id BIGINT UNSIGNED NOT NULL,
  coupon_id INT UNSIGNED NOT NULL,
  applied_amount DECIMAL(12,2) NOT NULL CHECK (applied_amount >= 0),
  PRIMARY KEY (order_id, coupon_id),
  CONSTRAINT fk_oc_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_oc_coupon
    FOREIGN KEY (coupon_id) REFERENCES coupons(coupon_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- =========================
-- Useful Indexes / Views / Sample constraints
-- =========================

-- Example view: product stock summary (optional)
CREATE OR REPLACE VIEW vw_product_stock AS
SELECT p.product_id, p.sku, p.name, p.stock_quantity, p.price, s.name AS supplier_name
FROM products p
LEFT JOIN suppliers s ON p.supplier_id = s.supplier_id;

-- =========================
-- Seed essential lookup rows (optional, helpful for testing)
-- =========================

INSERT INTO payment_methods (method_name) VALUES ('Credit Card'), ('PayPal'), ('Bank Transfer');
INSERT INTO order_status (status_name) VALUES ('pending'), ('processing'), ('shipped'), ('delivered'), ('cancelled');
INSERT INTO payment_status (status_name) VALUES ('unpaid'), ('paid'), ('refunded'), ('failed');

-- End of schema
