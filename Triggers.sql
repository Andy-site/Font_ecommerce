


-- Trigger for user delete
DELIMITER $$
DROP TRIGGER IF EXISTS trg_log_user_deletion;
CREATE TRIGGER trg_log_user_deletion
BEFORE UPDATE ON users
FOR EACH ROW
BEGIN
    IF OLD.is_deleted = FALSE AND NEW.is_deleted = TRUE THEN
        -- Log deletion
        INSERT INTO user_activity_logs (user_id, action_type, performed_by, reason)
        VALUES (OLD.id, 'DELETE', NEW.deleted_by, NEW.delete_reason);
        
        -- Soft delete related user_roles
        UPDATE user_roles
        SET is_deleted = TRUE
        WHERE user_id = OLD.id;
        
        -- Log each role mapping removed
        INSERT INTO user_activity_logs (user_id, action_type, role_id, performed_by, reason)
        SELECT OLD.id, 'ROLE_MAPPING_REMOVED', ur.role_id, NEW.deleted_by, 'User soft-deleted'
        FROM user_roles ur
        WHERE ur.user_id = OLD.id AND ur.is_deleted = TRUE;
    END IF;
END$$
DELIMITER ;

-- Trigger for role insert
DELIMITER $$
DROP TRIGGER IF EXISTS trg_log_user_role_add;
CREATE TRIGGER trg_log_user_role_add
AFTER INSERT ON user_roles
FOR EACH ROW
BEGIN
    INSERT INTO user_activity_logs (user_id, action_type, role_id, reason)
    VALUES (NEW.user_id, 'ROLE_MAPPING_ADDED', NEW.role_id, 'New user-role mapping');
END$$
DELIMITER ;

-- Trigger for role update
DELIMITER $$
DROP trigger IF EXISTS trg_log_user_role_update;
CREATE TRIGGER trg_log_user_role_update
AFTER UPDATE ON user_roles
FOR EACH ROW
BEGIN
    IF OLD.role_id <> NEW.role_id THEN
        INSERT INTO user_activity_logs (
            user_id, action_type, role_id, reason
        )
        VALUES (
            NEW.user_id, 'Update', NEW.role_id, 'User role updated'
        );
    END IF;
END$$

DELIMITER ;

-- Soft Deletion on fonts
DELIMITER //
DROP TRIGGER IF EXISTS trg_fonts_soft_delete;
CREATE TRIGGER trg_fonts_soft_delete
AFTER UPDATE ON fonts
FOR EACH ROW
BEGIN
    IF OLD.is_deleted = FALSE AND NEW.is_deleted = TRUE THEN
        INSERT INTO font_logs (table_name, record_id, font_id, action, deleted_by)
        VALUES ('fonts', NEW.id, NEW.id, 'soft_delete', 'system');
    END IF;
END;
//
DELIMITER ;


-- Soft Deletion on font_platform_mappings
DELIMITER //
DROP TRIGGER IF EXISTS trg_font_platform_mappings_soft_delete;
CREATE TRIGGER trg_font_platform_mappings_soft_delete
AFTER UPDATE ON font_platform_mappings
FOR EACH ROW
BEGIN
    IF OLD.is_deleted = FALSE AND NEW.is_deleted = TRUE THEN
        INSERT INTO font_logs (table_name, record_id, font_id, platform_id, action, deleted_by)
        VALUES ('font_platform_mappings', NEW.id, NEW.font_id, NEW.platform_id, 'soft_delete', 'system');
    END IF;
END;
//
DELIMITER ;



-- INSERT Trigger on font_platform_mappings
DELIMITER //
DROP TRIGGER IF EXISTS trg_font_platform_mappings_insert;
CREATE TRIGGER trg_font_platform_mappings_insert
AFTER INSERT ON font_platform_mappings
FOR EACH ROW
BEGIN
    INSERT INTO font_logs (table_name, record_id, font_id, platform_id, action, deleted_by)
    VALUES ('font_platform_mappings', NEW.id, NEW.font_id, NEW.platform_id, 'insert', 'system');
END;
//
DELIMITER ;



-- UPDATE Trigger on font_platform_mappings
DELIMITER //
DROP TRIGGER IF EXISTS trg_font_platform_mappings_update;
CREATE TRIGGER trg_font_platform_mappings_update
AFTER UPDATE ON font_platform_mappings
FOR EACH ROW
BEGIN
    IF NOT (OLD.is_deleted = FALSE AND NEW.is_deleted = TRUE) THEN
        INSERT INTO font_logs (table_name, record_id, font_id, platform_id, action, deleted_by)
        VALUES ('font_platform_mappings', NEW.id, NEW.font_id, NEW.platform_id, 'update', 'system');
    END IF;
END;
//
DELIMITER ;

DELIMITER //

CREATE TRIGGER trg_subscription_insert
AFTER INSERT ON subscription_plans
FOR EACH ROW
BEGIN
    INSERT INTO subscription_plan_logs (
        subscription_id, action, new_values
    ) VALUES (
        NEW.id, 'insert',
        CONCAT('name=', NEW.name, ';price=', NEW.price, ';duration_days=', NEW.duration_days)
    );
END;
//

DELIMITER ;
DELIMITER //

CREATE TRIGGER trg_subscription_update
AFTER UPDATE ON subscription_plans
FOR EACH ROW
BEGIN
    INSERT INTO subscription_plan_logs (
        subscription_id, action, old_values, new_values
    ) VALUES (
        NEW.id, 'update',
        CONCAT('name=', OLD.name, ';price=', OLD.price, ';duration_days=', OLD.duration_days),
        CONCAT('name=', NEW.name, ';price=', NEW.price, ';duration_days=', NEW.duration_days)
    );
END;
//

DELIMITER ;
DELIMITER //

CREATE TRIGGER trg_subscription_delete
AFTER DELETE ON subscription_plans
FOR EACH ROW
BEGIN
    INSERT INTO subscription_plan_logs (
        subscription_id, action, old_values
    ) VALUES (
        OLD.id, 'delete',
        CONCAT('name=', OLD.name, ';price=', OLD.price, ';duration_days=', OLD.duration_days)
    );
END;
//

DELIMITER ;

-- INSERT on subscription_plans
DELIMITER //
DROP TRIGGER IF EXISTS trg_subscription_plans_after_insert;
CREATE TRIGGER trg_subscription_plans_after_insert
AFTER INSERT ON subscription_plans
FOR EACH ROW
BEGIN
    INSERT INTO subscription_plan_logs (
        subscription_plan_id,
        action,
        new_values,
        changed_by
    ) VALUES (
        NEW.id,
        'insert',
        CONCAT(
            'name=', NEW.name,
            ';price=', NEW.price,
            ';duration_days=', NEW.duration_days,
            ';max_downloads=', NEW.max_downloads,
            ';max_views=', NEW.max_views,
            ';max_users=', NEW.max_users,
            ';commercial_use=', NEW.commercial_use,
            ';redistribution_allowed=', NEW.redistribution_allowed,
            ';access_level=', NEW.access_level,
            ';is_active=', NEW.is_active
        ),
        'system'
    );
END;
//

DELIMITER ;

-- UPDATE on subscription_plans
DELIMITER //
DROP TRIGGER IF EXISTS trg_subscription_plans_after_update;
CREATE TRIGGER trg_subscription_plans_after_update
AFTER UPDATE ON subscription_plans
FOR EACH ROW
BEGIN
    INSERT INTO subscription_plan_logs (
        subscription_plan_id,
        action,
        old_values,
        new_values,
        changed_by
    ) VALUES (
        NEW.id,
        'update',
        CONCAT(
            'name=', OLD.name,
            ';price=', OLD.price,
            ';duration_days=', OLD.duration_days,
            ';max_downloads=', OLD.max_downloads,
            ';max_views=', OLD.max_views,
            ';max_users=', OLD.max_users,
            ';commercial_use=', OLD.commercial_use,
            ';redistribution_allowed=', OLD.redistribution_allowed,
            ';access_level=', OLD.access_level,
            ';is_active=', OLD.is_active
        ),
        CONCAT(
            'name=', NEW.name,
            ';price=', NEW.price,
            ';duration_days=', NEW.duration_days,
            ';max_downloads=', NEW.max_downloads,
            ';max_views=', NEW.max_views,
            ';max_users=', NEW.max_users,
            ';commercial_use=', NEW.commercial_use,
            ';redistribution_allowed=', NEW.redistribution_allowed,
            ';access_level=', NEW.access_level,
            ';is_active=', NEW.is_active
        ),
        'system'
    );
END;
//

DELIMITER ;

-- DELETE on subscription_plans
DELIMITER //
DROP TRIGGER IF EXISTS trg_subscription_plans_after_delete;
CREATE TRIGGER trg_subscription_plans_after_delete
AFTER DELETE ON subscription_plans
FOR EACH ROW
BEGIN
    INSERT INTO subscription_plan_logs (
        subscription_plan_id,
        action,
        old_values,
        changed_by
    ) VALUES (
        OLD.id,
        'delete',
        CONCAT(
            'name=', OLD.name,
            ';price=', OLD.price,
            ';duration_days=', OLD.duration_days,
            ';max_downloads=', OLD.max_downloads,
            ';max_views=', OLD.max_views,
            ';max_users=', OLD.max_users,
            ';commercial_use=', OLD.commercial_use,
            ';redistribution_allowed=', OLD.redistribution_allowed,
            ';access_level=', OLD.access_level,
            ';is_active=', OLD.is_active
        ),
        'system'
    );
END;
//
DELIMITER ;

-- Insert of discount
DELIMITER //
Drop trigger if exists trg_discounts_after_insert;
CREATE TRIGGER trg_discounts_after_insert
AFTER INSERT ON discounts
FOR EACH ROW
BEGIN
    INSERT INTO discount_tax_logs (
        table_name, record_id, action, new_values
    ) VALUES (
        'discounts', NEW.id, 'insert',
        CONCAT(
            'name=', NEW.name, ';rate=', NEW.rate, 
            ';valid_from=', NEW.valid_from, ';valid_until=', NEW.valid_until,
            ';is_active=', NEW.is_active
        )
    );
END;
//

DELIMITER ;

-- UPDATE Discount
DELIMITER //
Drop trigger if exists trg_discounts_after_update;
CREATE TRIGGER trg_discounts_after_update
AFTER UPDATE ON discounts
FOR EACH ROW
BEGIN
    INSERT INTO discount_tax_logs (
        table_name, record_id, action, old_values, new_values
    ) VALUES (
        'discounts', NEW.id, 'update',
        CONCAT(
            'name=', OLD.name, ';rate=', OLD.rate, 
            ';valid_from=', OLD.valid_from, ';valid_until=', OLD.valid_until,
            ';is_active=', OLD.is_active
        ),
        CONCAT(
            'name=', NEW.name, ';rate=', NEW.rate, 
            ';valid_from=', NEW.valid_from, ';valid_until=', NEW.valid_until,
            ';is_active=', NEW.is_active
        )
    );
END;
//
DELIMITER ;

--  DELETE Discount
DELIMITER //
DROP TRIGGER IF EXISTS trg_discounts_after_delete;
CREATE TRIGGER trg_discounts_after_delete
AFTER DELETE ON discounts
FOR EACH ROW
BEGIN
    INSERT INTO discount_tax_logs (
        table_name, record_id, action, old_values
    ) VALUES (
        'discounts', OLD.id, 'delete',
        CONCAT(
            'name=', OLD.name, ';rate=', OLD.rate, 
            ';valid_from=', OLD.valid_from, ';valid_until=', OLD.valid_until,
            ';is_active=', OLD.is_active
        )
    );
END;
//

DELIMITER ;

-- Tax insert trigger
DELIMITER //
DROP TRIGGER IF EXISTS trg_taxes_after_insert;
CREATE TRIGGER trg_taxes_after_insert
AFTER INSERT ON taxes
FOR EACH ROW
BEGIN
    INSERT INTO discount_tax_logs (
        table_name, record_id, action, new_values
    ) VALUES (
        'taxes', NEW.id, 'insert',
        CONCAT(
            'name=', NEW.name, ';rate=', NEW.rate,
            ';country=', NEW.country, ';is_active=', NEW.is_active
        )
    );
END;
//

DELIMITER ;

-- Update tax trigger
DELIMITER //
DROP TRIGGER IF EXISTS trg_taxes_after_update;
CREATE TRIGGER trg_taxes_after_update
AFTER UPDATE ON taxes
FOR EACH ROW
BEGIN
    INSERT INTO discount_tax_logs (
        table_name, record_id, action, old_values, new_values
    ) VALUES (
        'taxes', NEW.id, 'update',
        CONCAT(
            'name=', OLD.name, ';rate=', OLD.rate,
            ';country=', OLD.country, ';is_active=', OLD.is_active
        ),
        CONCAT(
            'name=', NEW.name, ';rate=', NEW.rate,
            ';country=', NEW.country, ';is_active=', NEW.is_active
        )
    );
END;
//

DELIMITER ;

-- Delete tax
DELIMITER //
DROP TRIGGER IF EXISTS trg_taxes_after_delete;
CREATE TRIGGER trg_taxes_after_delete
AFTER DELETE ON taxes
FOR EACH ROW
BEGIN
    INSERT INTO discount_tax_logs (
        table_name, record_id, action, old_values
    ) VALUES (
        'taxes', OLD.id, 'delete',
        CONCAT(
            'name=', OLD.name, ';rate=', OLD.rate,
            ';country=', OLD.country, ';is_active=', OLD.is_active
        )
    );
END;
//

DELIMITER ;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_log_payment_status_insert;
CREATE TRIGGER trg_log_payment_status_insert
AFTER INSERT ON payments
FOR EACH ROW
BEGIN
    INSERT INTO payment_status_log (
        order_id,
        payment_id,
        status_id,
        amount,
        changed_by,
        note
    )
    VALUES (
        NEW.order_id,
        NEW.id,
        NEW.status_id,
        NEW.amount,
        NEW.updated_by,  -- Optional: use this to track who performed the insert
        CONCAT('Initial status set to ID ', NEW.status_id)
    );
END$$

DELIMITER ;

DELIMITER $$
DROP TRIGGER IF EXISTS trg_log_payment_status_change;
CREATE TRIGGER trg_log_payment_status_change
AFTER UPDATE ON payments
FOR EACH ROW
BEGIN
    -- Check if the status_id has changed
    IF OLD.status_id != NEW.status_id THEN
        INSERT INTO payment_status_log (
            order_id,
            payment_id,
            status_id,
            amount,
            changed_by,
            note
        )
        VALUES (
            NEW.order_id,
            NEW.id,
            NEW.status_id,
            NEW.amount,
            NEW.updated_by,  -- Optional: reuse this column if you pass the user ID in it
            CONCAT('Status changed from ID ', OLD.status_id, ' to ', NEW.status_id)
        );
    END IF;
END$$

DELIMITER ;

DELIMITER $$
DROP TRIGGER IF EXISTS tr_after_payment_insert_receipt;

CREATE TRIGGER tr_after_payment_insert_receipt 
AFTER INSERT ON payments
FOR EACH ROW
BEGIN
    DECLARE v_completed INT;

    -- Get the ID for 'completed' status
    SELECT id 
      INTO v_completed 
      FROM payment_statuses 
     WHERE name = 'completed' 
     LIMIT 1;

    IF NEW.status_id = v_completed THEN
        INSERT INTO receipts (payment_id, receipt_url, issued_at, updated_at)
        VALUES (
            NEW.id,
            CONCAT('https://example.com/receipt/', NEW.id),
            NEW.created_at,
            NEW.updated_at
        );
    END IF;
END$$

DELIMITER ;


DELIMITER $$
DROP TRIGGER IF EXISTS tr_after_payment_update_receipt;
CREATE TRIGGER tr_after_payment_update_receipt 
AFTER UPDATE ON payments
FOR EACH ROW
BEGIN
    DECLARE v_completed INT;

    -- Get the ID for 'completed' status
    SELECT id 
      INTO v_completed 
      FROM payment_statuses 
     WHERE name = 'completed' 
     LIMIT 1;

    IF NEW.status_id = v_completed 
       AND OLD.status_id <> NEW.status_id THEN
       IF NOT EXISTS (SELECT 1 FROM receipts WHERE payment_id = NEW.id) THEN
            INSERT INTO receipts (payment_id, receipt_url, issued_at, updated_at)
            VALUES (
                NEW.id,
                CONCAT('https://example.com/receipt/', NEW.id),
                NEW.updated_at,
                NEW.updated_at
            );
       END IF;
    END IF;
END$$

DELIMITER ;


DELIMITER $$
DROP TRIGGER IF EXISTS trg_check_receipt_payment_status;
CREATE TRIGGER trg_check_receipt_payment_status
BEFORE INSERT ON receipts
FOR EACH ROW
BEGIN
    DECLARE v_status_name VARCHAR(50);

    SELECT pst.name INTO v_status_name
    FROM payments p
    JOIN payment_statuses pst ON p.status_id = pst.id
    WHERE p.id = NEW.payment_id;

    
    IF v_status_name != 'Completed' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Receipt can only be created if the payment status is Completed';
    END IF;
END$$

DELIMITER ;


DELIMITER $$
DROP trigger if exists trg_prevent_payment_status_downgrade;
CREATE TRIGGER trg_prevent_payment_status_downgrade
BEFORE UPDATE ON payments
FOR EACH ROW
BEGIN
    -- Prevent changing from Completed to Failed
    IF OLD.status_id = 2 AND NEW.status_id = 3 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot change payment status from Completed to Failed';
    END IF;
    
      IF OLD.status_id = 3 AND NEW.status_id <> 3 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot change status after payment is Canceled';
    END IF;
    IF OLD.status_id = 2 AND NEW.status_id =1 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot change status after completed to pending';
    END IF;
END$$

DELIMITER ;

DELIMITER $$
DROP TRIGGER IF EXISTS trg_user_subscription_after_insert;
CREATE TRIGGER trg_user_subscription_after_insert
AFTER INSERT ON user_subscriptions
FOR EACH ROW
BEGIN
  INSERT INTO user_subscription_logs (
      user_subscription_id, user_id, action, subscription_plan_id,
      order_id, order_item_id, start_date, end_date, changed_by, note
  )
  VALUES (
      NEW.id, NEW.user_id, 'CREATED', NEW.subscription_plan_id,
      NEW.order_id, NEW.order_item_id, NEW.start_date, NEW.end_date, NULL, 'Subscription created'
  );
END$$
DELIMITER ;

DELIMITER $$
DROP TRIGGER IF EXISTS trg_user_subscription_after_update;
CREATE TRIGGER trg_user_subscription_after_update
AFTER UPDATE ON user_subscriptions
FOR EACH ROW
BEGIN
  DECLARE v_action VARCHAR(20);

  IF NEW.is_active = FALSE AND OLD.is_active = TRUE THEN
    SET v_action = 'DEACTIVATED';
  ELSEIF NEW.end_date < CURDATE() THEN
    SET v_action = 'EXPIRED';
  ELSE
    SET v_action = 'UPDATED';
  END IF;

  INSERT INTO user_subscription_logs (
      user_subscription_id, user_id, action, subscription_plan_id,
      order_id, order_item_id, start_date, end_date, changed_by, note
  )
  VALUES (
      NEW.id, NEW.user_id, v_action, NEW.subscription_plan_id,
      NEW.order_id, NEW.order_item_id, NEW.start_date, NEW.end_date, NULL, 'Subscription updated'
  );
END$$
DELIMITER ;


DELIMITER $$

CREATE TRIGGER tr_after_payment_completed_subscriptions
AFTER UPDATE ON payments
FOR EACH ROW
BEGIN
    DECLARE v_completed_id INT;

    -- Get ID for 'completed' status
    SELECT id INTO v_completed_id
    FROM payment_statuses
    WHERE name = 'completed'
    LIMIT 1;

    -- Proceed only if status changed to 'completed'
    IF NEW.status_id = v_completed_id AND OLD.status_id <> v_completed_id THEN
        -- Insert subscriptions for all order_items in the order with valid subscription plans
        INSERT INTO user_subscriptions (
            user_id, subscription_plan_id, order_id, order_item_id,
            start_date, end_date, is_active, created_at, updated_at
        )
        SELECT
            NEW.user_id,
            oi.subscription_plan_id,
            oi.order_id,
            oi.id AS order_item_id,
            DATE(NEW.updated_at) AS start_date,
            DATE_ADD(DATE(NEW.updated_at), INTERVAL sp.duration_days DAY) AS end_date,
            TRUE AS is_active,
            NOW(), NOW()
        FROM order_items oi
        JOIN subscription_plans sp ON sp.id = oi.subscription_plan_id
        LEFT JOIN user_subscriptions us ON us.order_item_id = oi.id AND us.user_id = NEW.user_id
        WHERE
            oi.order_id = NEW.order_id
            AND oi.subscription_plan_id IS NOT NULL
            AND us.id IS NULL;  -- Avoid duplicates
    END IF;
END$$

DELIMITER ;

DELIMITER $$

CREATE TRIGGER tr_after_payment_insert_subscriptions
AFTER INSERT ON payments
FOR EACH ROW
BEGIN
    DECLARE v_completed_id INT;

    -- Get ID for 'completed' status
    SELECT id INTO v_completed_id
    FROM payment_statuses
    WHERE name = 'completed'
    LIMIT 1;

    IF NEW.status_id = v_completed_id THEN
        INSERT INTO user_subscriptions (
            user_id, subscription_plan_id, order_id, order_item_id,
            start_date, end_date, is_active, created_at, updated_at
        )
        SELECT
            NEW.user_id,
            oi.subscription_plan_id,
            oi.order_id,
            oi.id AS order_item_id,
            DATE(NEW.created_at) AS start_date,
            DATE_ADD(DATE(NEW.created_at), INTERVAL sp.duration_days DAY) AS end_date,
            TRUE AS is_active,
            NOW(), NOW()
        FROM order_items oi
        JOIN subscription_plans sp ON sp.id = oi.subscription_plan_id
        LEFT JOIN user_subscriptions us ON us.order_item_id = oi.id AND us.user_id = NEW.user_id
        WHERE
            oi.order_id = NEW.order_id
            AND oi.subscription_plan_id IS NOT NULL
            AND us.id IS NULL;
    END IF;
END$$

DELIMITER ;



DELIMITER $$
DROP TRIGGER IF EXISTS trg_payments_before_insert;
CREATE TRIGGER trg_payments_before_insert
BEFORE INSERT ON payments
FOR EACH ROW
BEGIN
    IF NEW.status_id = 2 AND NEW.payment_type_id IS NULL THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Payment type must be provided when status is Completed';
    END IF;

    -- Optional: force NULL if status is not completed
    IF NEW.status_id != 2 THEN
        SET NEW.payment_type_id = NULL;
    END IF;
END$$

DELIMITER ;

DELIMITER $$
DROP TRIGGER IF EXISTS trg_payments_before_update;
CREATE TRIGGER trg_payments_before_update
BEFORE UPDATE ON payments
FOR EACH ROW
BEGIN
    IF NEW.status_id = 2 AND NEW.payment_type_id IS NULL THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Payment type must be provided when status is Completed';
    END IF;

    -- Optional: clear type if marking status as not completed
    IF NEW.status_id != 2 THEN
        SET NEW.payment_type_id = NULL;
    END IF;
END$$

DELIMITER ;

