-- ROLE table
CREATE TABLE IF NOT EXISTS roles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

-- User table
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    country_code VARCHAR(3),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    is_deleted BOOLEAN DEFAULT FALSE,
    deleted_at TIMESTAMP NULL DEFAULT NULL,
    deleted_by INT NULL,
    delete_reason TEXT DEFAULT NULL,
    CONSTRAINT fk_users_deleted_by FOREIGN KEY (deleted_by) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_users_email (email),
    INDEX idx_users_active (is_deleted)
);

-- USer and role mapping
CREATE TABLE IF NOT EXISTS user_roles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    role_id INT NOT NULL,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (role_id) REFERENCES roles(id),
    UNIQUE (user_id, role_id)
);


CREATE TABLE IF NOT EXISTS user_activity_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    action_type ENUM('DELETE', 'ROLE_MAPPING_REMOVED', 'ROLE_MAPPING_ADDED','Update') NOT NULL,
    role_id INT NULL,
    performed_by INT NULL,
    reason TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (performed_by) REFERENCES users(id),
    FOREIGN KEY (role_id) REFERENCES roles(id)
);


-- FONTS table
CREATE TABLE IF NOT EXISTS fonts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    family VARCHAR(255),
    variant VARCHAR(255),
    url TEXT,
    category VARCHAR(255),
    subsets VARCHAR(255),
    last_modified DATE,
	base_price DECIMAL(10,2) DEFAULT 0.00,
    is_deleted BOOLEAN DEFAULT FALSE,
    deleted_at DATETIME DEFAULT NULL,
    INDEX Idx_base_price (base_price),
    INDEX idx_family(family),
    INDEX idx_variant (variant)
);

-- Fonts Platforms table
CREATE TABLE IF NOT EXISTS font_platforms (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) UNIQUE,
	price_multiplier DECIMAL(5,2) DEFAULT 1.0,
    INDEX idx_name (name)
);


--  Mapping table to relate fonts to platforms 
CREATE TABLE IF NOT EXISTS font_platform_mappings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    font_id INT,
    platform_id INT,
    is_deleted BOOLEAN DEFAULT FALSE,
    deleted_at DATETIME DEFAULT NULL,
    CONSTRAINT fk_fpm_font_id_fonts_id FOREIGN KEY (font_id) REFERENCES fonts(id),
    CONSTRAINT fk_fpm_platform_id_font_platforms_id FOREIGN KEY (platform_id) REFERENCES font_platforms(id),
	INDEX idx_font_id (font_id),
    INDEX idx_platform_id (platform_id)
);

-- Log table for fonts
CREATE TABLE IF NOT EXISTS font_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    table_name VARCHAR(50),        
    record_id INT,                 
    font_id INT DEFAULT NULL,      
    platform_id INT DEFAULT NULL,  
    action VARCHAR(20),            
    deleted_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    deleted_by VARCHAR(100)     
);


-- Subscription Plans table
CREATE TABLE IF NOT EXISTS subscription_plans (
    id INT AUTO_INCREMENT PRIMARY KEY,
    platform_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL,
    duration_days INT NOT NULL,
    max_downloads INT DEFAULT 0,
    max_views INT DEFAULT 0,
    max_users INT DEFAULT 1,
    commercial_use BOOLEAN DEFAULT TRUE,
    redistribution_allowed BOOLEAN DEFAULT FALSE,
    access_level ENUM('view', 'download', 'both') DEFAULT 'view',
    is_active BOOLEAN DEFAULT TRUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_subscription_plans_platform_id_dont_platforms_id FOREIGN KEY (platform_id) REFERENCES font_platforms(id) ON DELETE CASCADE,
    INDEX idx_platform_id (platform_id),
    INDEX idx_is_active (is_active),
    INDEX idx_price (price)
);

-- User subscription logs
CREATE TABLE IF NOT EXISTS subscription_plan_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    subscription_plan_id INT,
    action ENUM('insert', 'update', 'delete') NOT NULL,
    old_values TEXT NULL,
    new_values TEXT NULL,
    changed_by VARCHAR(100) DEFAULT 'system',
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_subscription_plan_id (subscription_plan_id),
    INDEX idx_action (action),
    FOREIGN KEY (subscription_plan_id) REFERENCES subscription_plans(id) ON DELETE CASCADE
);



-- Discounts table
CREATE TABLE IF NOT EXISTS discounts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    rate DECIMAL(10,2) NOT NULL CHECK (rate BETWEEN 0 AND 100),
    valid_from DATE NOT NULL,
    valid_until DATE NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_valid_dates (valid_from, valid_until),
    INDEX idx_is_active (is_active)
);

-- Taxes table

CREATE TABLE IF NOT EXISTS taxes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    rate DECIMAL(5,2) NOT NULL CHECK (rate BETWEEN 0 AND 100),
    country_code VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
	valid_from DATE NOT NULL,
    valid_until DATE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_country (country),
    INDEX idx_is_active (is_active),
    INDEX idx_valid_dates (valid_from, valid_until)
);



-- Discount and tax logs
CREATE TABLE IF NOT EXISTS discount_tax_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    table_name ENUM('discounts', 'taxes') NOT NULL,
    record_id INT NOT NULL,
    action ENUM('insert', 'update', 'delete') NOT NULL,
    old_values TEXT,
    new_values TEXT,
    changed_by VARCHAR(100) DEFAULT 'system',
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_table_name (table_name),
    INDEX idx_record_action (record_id, action)
);



-- Orders table
CREATE TABLE IF NOT EXISTS orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    subtotal DECIMAL(10,2),
    tax_total DECIMAL(10,2) DEFAULT 0,
    grand_total DECIMAL(10,2) NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_orders_user_id_Users_id FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_user_id (user_id),
    INDEX idx_created_at (created_at),
	INDEX Idx_grand_total (grand_total)
);



-- PAYMENT TYPES
CREATE TABLE IF NOT EXISTS payment_statuses (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) UNIQUE,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_payment_statuses_name (name)
);



CREATE TABLE IF NOT EXISTS payment_methods (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) UNIQUE, 
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);


CREATE TABLE IF NOT EXISTS payments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT,
    user_id INT,
    payment_type_id INT,
    status_id INT,
    amount DECIMAL(10,2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    is_deleted BOOLEAN DEFAULT FALSE,
    deleted_at TIMESTAMP NULL,
    deleted_by INT,
	updated_by INT NULL,
    CONSTRAINT fk_payments_order_id_orders_id FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE SET NULL,
    CONSTRAINT fk_payments_user_id_users_id FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    CONSTRAINT fk_payments_payment_type_id_payment_types_id FOREIGN KEY (payment_type_id) REFERENCES payment_methods(id) ON DELETE SET NULL,
    CONSTRAINT fk_payments_status_id_payment_status_types_id FOREIGN KEY (status_id) REFERENCES payment_statuses(id),
    CONSTRAINT fk_payments_deleted_by_users_id FOREIGN KEY (deleted_by) REFERENCES users(id) ON DELETE SET NULL,
	CONSTRAINT fk_payments_updated_by_users_id FOREIGN KEY (updated_by) REFERENCES users(id) ON DELETE SET NULL,
    INDEX idx_payments_order_id (order_id)
);



--  PAYMENT STATUS LOG
CREATE TABLE IF NOT EXISTS payment_status_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT,
    payment_id INT,
    status_id INT,
    amount DECIMAL(10,2),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    changed_by INT,
    note TEXT,
    CONSTRAINT fk_payment_status_log_order_id_orders_id FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE SET NULL,
    CONSTRAINT fk_payment_status_log_payment_id_payments_id FOREIGN KEY (payment_id) REFERENCES payments(id) ON DELETE SET NULL,
    CONSTRAINT fk_payment_status_log_status_id_payment_status_id FOREIGN KEY (status_id) REFERENCES payment_statuses(id),
    CONSTRAINT fk_payment_status_log_changed_by_users_id FOREIGN KEY (changed_by) REFERENCES users(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS order_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    font_id INT,
    platform_id INT,
    subscription_plan_id INT DEFAULT NULL,
    quantity INT DEFAULT 1,
    base_price DECIMAL(10,2) NOT NULL,
    platform_multiplier DECIMAL(5,2) DEFAULT 1.0,
    subscription_price DECIMAL(10,2),
    discount_rate DECIMAL(10,2) DEFAULT 0,   
    discount_amount DECIMAL(10,2) DEFAULT 0,
    final_price DECIMAL(10,2) NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_order_items_order_id_orders_id FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
    CONSTRAINT fk_order_items_font_id_fonts_id FOREIGN KEY (font_id) REFERENCES fonts(id) ON DELETE SET NULL,
    CONSTRAINT fk_order_items_platform_id_font_platforms_id FOREIGN KEY (platform_id) REFERENCES font_platforms(id) ON DELETE SET NULL,
    CONSTRAINT fk_order_items_spi_subscription_plans_id FOREIGN KEY (subscription_plan_id) REFERENCES subscription_plans(id) ON DELETE SET NULL,
    INDEX idx_order_id (order_id),
    INDEX idx_font_id (font_id),
    INDEX idx_platform_id (platform_id),
    INDEX idx_subscription_plan (subscription_plan_id),
	INDEX  Idx_quantity (quantity),
    INDEX Idx_base_price(base_price),
    INDEX Idx_final_price(final_price)
);


-- User Subscriptions table
CREATE TABLE IF NOT EXISTS user_subscriptions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    subscription_plan_id INT NOT NULL,
    order_id INT,       
    order_item_id INT NOT NULL, 
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_user_subscriptions_user_id FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_user_subscriptions_plan_id FOREIGN KEY (subscription_plan_id) REFERENCES subscription_plans(id) ON DELETE CASCADE,
    CONSTRAINT fk_user_subscriptions_order_id FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE SET NULL,
    CONSTRAINT fk_user_subscriptions_order_item_id FOREIGN KEY (order_item_id) REFERENCES order_items(id) ON DELETE CASCADE,
    INDEX idx_user_id (user_id),
    INDEX idx_subscription_plan_id (subscription_plan_id),
    INDEX idx_order_item_id (order_item_id),
    INDEX idx_is_active (is_active),
    INDEX idx_end_date (end_date)
);

CREATE TABLE IF NOT EXISTS user_subscription_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_subscription_id INT NOT NULL,
    user_id INT NOT NULL,
    action ENUM('CREATED', 'UPDATED', 'DEACTIVATED', 'EXPIRED') NOT NULL,
    subscription_plan_id INT,
    order_id INT,
    order_item_id INT,
    start_date DATE,
    end_date DATE,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    changed_by INT DEFAULT NULL,
    note TEXT,
    CONSTRAINT fk_log_subscription_id FOREIGN KEY (user_subscription_id) REFERENCES user_subscriptions(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (changed_by) REFERENCES users(id) ON DELETE SET NULL
);


-- RECEIPTS
CREATE TABLE IF NOT EXISTS receipts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    payment_id INT,
    receipt_url TEXT,
    issued_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT FK_receipts_payment_id FOREIGN KEY (payment_id) REFERENCES payments(id) ON DELETE SET NULL
);
