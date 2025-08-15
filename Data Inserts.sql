--  map all fonts to all three platforms
DELIMITER //

CREATE PROCEDURE MapAllFontsToAllPlatforms()
BEGIN
    INSERT INTO font_platform_mappings (font_id, platform_id)
    SELECT f.id, p.id
    FROM fonts f
    CROSS JOIN font_platforms p
    WHERE f.is_deleted = FALSE AND p.id NOT IN (
        SELECT platform_id
        FROM font_platform_mappings m
        WHERE m.font_id = f.id AND m.is_deleted = FALSE
    );
END;
//

DELIMITER ;

DELIMITER $$

DROP PROCEDURE IF EXISTS InsertGeneratedOrders $$
CREATE PROCEDURE InsertGeneratedOrders(
    IN p_order_count INT,
    IN p_user_min_id INT,
    IN p_user_max_id INT,
    IN p_font_min_id INT,
    IN p_font_max_id INT
)
BEGIN
    DECLARE v_counter INT DEFAULT 0;
    DECLARE v_user_id INT;
    DECLARE v_user_created_at DATETIME;
    DECLARE v_country_code VARCHAR(3);
    DECLARE v_order_id INT DEFAULT NULL;
    DECLARE v_payment_created DATETIME;
    DECLARE v_order_created DATETIME;
    DECLARE v_item_count INT;
    DECLARE v_font_id INT;
    DECLARE v_base_price DECIMAL(10,2);
    DECLARE v_platform_id INT;
    DECLARE v_multiplier DECIMAL(5,2);
    DECLARE v_discount_id INT DEFAULT NULL;
    DECLARE v_discount_rate DECIMAL(5,2) DEFAULT 0;
    DECLARE v_discount_amount DECIMAL(10,2);
    DECLARE v_subscription_plan_id INT DEFAULT NULL;
    DECLARE v_subscription_price DECIMAL(10,2) DEFAULT 0;
    DECLARE v_final_price DECIMAL(10,2);
    DECLARE v_quantity INT;
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_tax_rate DECIMAL(5,2) DEFAULT 0;
    DECLARE v_tax_total DECIMAL(10,2);
    DECLARE v_grand_total DECIMAL(10,2);
    DECLARE v_i INT;
    DECLARE v_payment_type_id INT;
    DECLARE v_payment_status_id INT;

    DECLARE v_order_item_id INT DEFAULT 0;
    DECLARE v_payment_id INT DEFAULT 0;

    -- Error handler to delete incomplete order on failure
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_order_id IS NOT NULL THEN
            DELETE FROM orders WHERE id = v_order_id;
        END IF;
    END;

    -- Drop and create temp tables
    DROP TEMPORARY TABLE IF EXISTS tmp_order_items;
    DROP TEMPORARY TABLE IF EXISTS tmp_payments;
    DROP TEMPORARY TABLE IF EXISTS tmp_users;
    DROP TEMPORARY TABLE IF EXISTS tmp_fonts;
    DROP TEMPORARY TABLE IF EXISTS tmp_font_platform_mappings;
    DROP TEMPORARY TABLE IF EXISTS tmp_font_platforms;
    DROP TEMPORARY TABLE IF EXISTS tmp_discounts;
    DROP TEMPORARY TABLE IF EXISTS tmp_taxes;
    DROP TEMPORARY TABLE IF EXISTS tmp_payment_types;
    DROP TEMPORARY TABLE IF EXISTS tmp_payment_statuses;
    DROP TEMPORARY TABLE IF EXISTS tmp_subscription_plans;

    CREATE TEMPORARY TABLE tmp_order_items LIKE order_items;
    CREATE TEMPORARY TABLE tmp_payments LIKE payments;

    CREATE TEMPORARY TABLE tmp_users AS
        SELECT id, created_at, country_code FROM users
        WHERE id BETWEEN p_user_min_id AND p_user_max_id;

    CREATE TEMPORARY TABLE tmp_fonts AS
        SELECT id, base_price FROM fonts
        WHERE id BETWEEN p_font_min_id AND p_font_max_id;

    CREATE TEMPORARY TABLE tmp_font_platform_mappings AS
        SELECT font_id, platform_id FROM font_platform_mappings
        WHERE is_deleted = FALSE;

    CREATE TEMPORARY TABLE tmp_font_platforms AS
        SELECT id, price_multiplier FROM font_platforms;

    CREATE TEMPORARY TABLE tmp_discounts AS
        SELECT id, rate FROM discounts
        WHERE is_active = TRUE AND CURDATE() BETWEEN valid_from AND valid_until;

    CREATE TEMPORARY TABLE tmp_taxes AS
        SELECT country_code, rate FROM taxes
        WHERE is_active = TRUE;

    CREATE TEMPORARY TABLE tmp_payment_types AS SELECT id FROM payment_methods;
    CREATE TEMPORARY TABLE tmp_payment_statuses AS SELECT id FROM payment_statuses;

    CREATE TEMPORARY TABLE tmp_subscription_plans AS
        SELECT id, price FROM subscription_plans
        WHERE is_active = TRUE;

    -- Indexing temp tables
    ALTER TABLE tmp_users ADD INDEX (id);
    ALTER TABLE tmp_fonts ADD INDEX (id);
    ALTER TABLE tmp_font_platform_mappings ADD INDEX (font_id, platform_id);
    ALTER TABLE tmp_font_platforms ADD INDEX (id);
    ALTER TABLE tmp_discounts ADD INDEX (id);
    ALTER TABLE tmp_taxes ADD INDEX (country_code);
    ALTER TABLE tmp_subscription_plans ADD INDEX (id);

    SELECT IFNULL(MAX(id), 0) + 1 INTO v_order_item_id FROM order_items;
    SELECT IFNULL(MAX(id), 0) + 1 INTO v_payment_id FROM payments;

    WHILE v_counter < p_order_count DO
        BEGIN
            SET v_order_id = NULL;

            -- Get random user
            SELECT id, created_at, country_code INTO v_user_id, v_user_created_at, v_country_code
            FROM tmp_users
            ORDER BY RAND() LIMIT 1;

            SET v_order_created = DATE_ADD(v_user_created_at, INTERVAL 1 + FLOOR(RAND() * 10) DAY);

            -- Insert order shell
            INSERT INTO orders (user_id, created_at, updated_at, subtotal, tax_total, grand_total)
            VALUES (v_user_id, v_order_created, v_order_created, 0, 0, 0);

            SET v_order_id = LAST_INSERT_ID();
            SET v_subtotal = 0;
            SET v_i = 0;
            SET v_item_count = 1 + FLOOR(RAND() * 3);

            WHILE v_i < v_item_count DO
                -- Random font
                SELECT id, base_price INTO v_font_id, v_base_price
                FROM tmp_fonts
                ORDER BY RAND() LIMIT 1;

                -- Platform
                SELECT platform_id INTO v_platform_id
                FROM tmp_font_platform_mappings
                WHERE font_id = v_font_id
                ORDER BY RAND() LIMIT 1;

                SELECT price_multiplier INTO v_multiplier
                FROM tmp_font_platforms
                WHERE id = v_platform_id;

                -- Discount
                SELECT id, rate INTO v_discount_id, v_discount_rate
                FROM tmp_discounts
                ORDER BY RAND() LIMIT 1;

                IF v_discount_id IS NULL THEN
                    SET v_discount_rate = 0;
                END IF;

                -- Subscription
                SELECT id, price INTO v_subscription_plan_id, v_subscription_price
                FROM tmp_subscription_plans
                ORDER BY RAND() LIMIT 1;

                IF v_subscription_plan_id IS NULL THEN
                    SET v_subscription_price = 0;
                END IF;

                SET v_quantity = 1 + FLOOR(RAND() * 3);
                SET v_discount_amount = ROUND((v_base_price * v_multiplier * v_quantity) * (v_discount_rate / 100), 2);
                SET v_final_price = ROUND((v_base_price * v_multiplier * v_quantity) - v_discount_amount + v_subscription_price, 2);

                -- Safety check
                IF v_font_id IS NOT NULL AND v_platform_id IS NOT NULL AND v_multiplier IS NOT NULL THEN
                    INSERT INTO tmp_order_items (
                        id, order_id, font_id, platform_id, subscription_plan_id, quantity,
                        base_price, platform_multiplier, subscription_price,
                        discount_rate, discount_amount, final_price, created_at
                    ) VALUES (
                        v_order_item_id, v_order_id, v_font_id, v_platform_id, v_subscription_plan_id, v_quantity,
                        v_base_price, v_multiplier, v_subscription_price,
                        v_discount_rate, v_discount_amount, v_final_price, v_order_created
                    );

                    SET v_order_item_id = v_order_item_id + 1;
                    SET v_subtotal = v_subtotal + v_final_price;
                END IF;

                SET v_i = v_i + 1;
            END WHILE;

            -- Tax
            SELECT rate INTO v_tax_rate
            FROM tmp_taxes
            WHERE country_code = v_country_code
            LIMIT 1;

            IF v_tax_rate IS NULL THEN
                SET v_tax_rate = 0;
            END IF;

            SET v_tax_total = ROUND(v_subtotal * (v_tax_rate / 100), 2);
            SET v_grand_total = v_subtotal + v_tax_total;

            UPDATE orders
            SET subtotal = v_subtotal,
                tax_total = v_tax_total,
                grand_total = v_grand_total
            WHERE id = v_order_id;

            -- Payment
            SELECT id INTO v_payment_type_id FROM tmp_payment_types ORDER BY RAND() LIMIT 1;
            SELECT id INTO v_payment_status_id FROM tmp_payment_statuses ORDER BY RAND() LIMIT 1;

            SET v_payment_created = DATE_ADD(v_order_created, INTERVAL 1 HOUR);

            INSERT INTO tmp_payments (
                id, order_id, user_id, payment_type_id, status_id, amount,
                created_at, updated_at
            ) VALUES (
                v_payment_id, v_order_id, v_user_id, v_payment_type_id, v_payment_status_id, v_grand_total,
                v_payment_created, v_payment_created
            );

            SET v_payment_id = v_payment_id + 1;
        END;

        SET v_counter = v_counter + 1;
    END WHILE;

    -- Final bulk insert
    INSERT INTO order_items SELECT * FROM tmp_order_items;
    INSERT INTO payments SELECT * FROM tmp_payments;

    -- Drop temp tables
    DROP TEMPORARY TABLE IF EXISTS tmp_order_items;
    DROP TEMPORARY TABLE IF EXISTS tmp_payments;
    DROP TEMPORARY TABLE IF EXISTS tmp_users;
    DROP TEMPORARY TABLE IF EXISTS tmp_fonts;
    DROP TEMPORARY TABLE IF EXISTS tmp_font_platform_mappings;
    DROP TEMPORARY TABLE IF EXISTS tmp_font_platforms;
    DROP TEMPORARY TABLE IF EXISTS tmp_discounts;
    DROP TEMPORARY TABLE IF EXISTS tmp_taxes;
    DROP TEMPORARY TABLE IF EXISTS tmp_payment_types;
    DROP TEMPORARY TABLE IF EXISTS tmp_payment_statuses;
    DROP TEMPORARY TABLE IF EXISTS tmp_subscription_plans;
END$$

DELIMITER ;

call MapAllFontsToAllPlatforms();

CALL InsertGeneratedOrders(2000,40000,45000,1,7500);
CALL InsertGeneratedOrders(2000,45000,50000,1,7500);
CALL InsertGeneratedOrders(2000,50000,65000,1,7500);
CALL InsertGeneratedOrders(2000,55000,56000,1,7500);
CALL InsertGeneratedOrders(2000,76000,77000,1,7500);
CALL InsertGeneratedOrders(2000,77000,78000,1,7500);
CALL InsertGeneratedOrders(2000,78000,79000,1,7500);
CALL InsertGeneratedOrders(2000,29000,30000,1,7500);


select count(*) from users;

select * from receipts;
select * from payment_status_log;


