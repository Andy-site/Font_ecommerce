
-- Fill up role table
INSERT  INTO roles  (name) select  'Admin'
where not exists
(select 1 from roles where name = 'Admin');
INSERT  INTO roles  (name) select  'Users'
where not exists
(select 1 from roles where name = 'Users');
INSERT  INTO roles  (name) select  'Designer'
where not exists
(select 1 from roles where name = 'Designer');

-- One admin id
INSERT INTO users (name,email,password_hash,country_code,created_at) 
SELECT
"Admin","Admin@admin.com","AdminPass","NP",NOW()
WHERE NOT EXISTS 
(SELECT 1 from users where name = "Admin");

-- Add role to admin
INSERT INTO user_roles(user_id,role_id)
SELECT
1,1
WHERE NOT EXISTS
(SELECT 1 from user_roles where  role_id =1);


INSERT  INTO font_platforms  (name,price_multiplier) select  'Web',1.3
where not exists
(select 1 from font_platforms where name = 'Web');
INSERT  INTO font_platforms  (name,price_multiplier) select  'Desktop',1.5
where not exists
(select 1 from font_platforms where name = 'Desktop');
INSERT  INTO font_platforms  (name,price_multiplier) select  'Mobile',2
where not exists
(select 1 from font_platforms where name = 'Mobile');


DELIMITER //


DELIMITER //
CREATE PROCEDURE InsertDefaultSubscriptionPlans()
BEGIN
    DECLARE web_id INT;
    DECLARE desktop_id INT;
    DECLARE mobile_id INT;
    
    -- Get platform IDs
    SELECT id INTO web_id FROM font_platforms WHERE name = 'Web' LIMIT 1;
    SELECT id INTO desktop_id FROM font_platforms WHERE name = 'Desktop' LIMIT 1;
    SELECT id INTO mobile_id FROM font_platforms WHERE name = 'Mobile' LIMIT 1;
        
    -- WEB: Basic Plan (3 months)
    INSERT INTO subscription_plans (
        platform_id, name, description, price, duration_days,
        max_views, max_downloads, max_users, commercial_use,
        redistribution_allowed, access_level
    )
    SELECT web_id, 'Web Basic', 'Basic web font access for 3 months', 19.99, 90,
           25000, 0, 1, FALSE, FALSE, 'view'
    WHERE NOT EXISTS (
        SELECT 1 FROM subscription_plans WHERE name = 'Web Basic' AND platform_id = web_id
    );
    
    -- WEB: Standard Plan (1 year)
    INSERT INTO subscription_plans (
        platform_id, name, description, price, duration_days,
        max_views, max_downloads, max_users, commercial_use,
        redistribution_allowed, access_level
    )
    SELECT web_id, 'Web Standard', 'Standard web font license with commercial use', 105.99, 365,
           150000, 0, 5, TRUE, TRUE, 'view'
    WHERE NOT EXISTS (
        SELECT 1 FROM subscription_plans WHERE name = 'Web Standard' AND platform_id = web_id
    );
    
    -- WEB: 10-Year Plan
    INSERT INTO subscription_plans (
        platform_id, name, description, price, duration_days,
        max_views, max_downloads, max_users, commercial_use,
        redistribution_allowed, access_level
    )
    SELECT web_id, 'Web Ultimate (10Y)', 'Premium long-term web font license', 999.00, 3650,
           20000000, 0, 50, TRUE, TRUE, 'view'
    WHERE NOT EXISTS (
        SELECT 1 FROM subscription_plans WHERE name = 'Web Ultimate (10Y)' AND platform_id = web_id
    );
        
    -- DESKTOP: Basic Plan (3 months)
    INSERT INTO subscription_plans (
        platform_id, name, description, price, duration_days,
        max_views, max_downloads, max_users, commercial_use,
        redistribution_allowed, access_level
    )
    SELECT desktop_id, 'Desktop Basic', 'Basic desktop font access for 3 months', 49.99, 90,
           0, 50, 1, FALSE, FALSE, 'download'
    WHERE NOT EXISTS (
        SELECT 1 FROM subscription_plans WHERE name = 'Desktop Basic' AND platform_id = desktop_id
    );
    
    -- DESKTOP: Standard Plan (1 year)
    INSERT INTO subscription_plans (
        platform_id, name, description, price, duration_days,
        max_views, max_downloads, max_users, commercial_use,
        redistribution_allowed, access_level
    )
    SELECT desktop_id, 'Desktop Standard', 'Standard desktop font license with commercial rights', 175.99, 365,
           0, 150, 5, TRUE, FALSE, 'download'
    WHERE NOT EXISTS (
        SELECT 1 FROM subscription_plans WHERE name = 'Desktop Standard' AND platform_id = desktop_id
    );
    
    -- DESKTOP: 10-Year Plan
    INSERT INTO subscription_plans (
        platform_id, name, description, price, duration_days,
        max_views, max_downloads, max_users, commercial_use,
        redistribution_allowed, access_level
    )
    SELECT desktop_id, 'Desktop Ultimate (10Y)', 'Premium desktop license for 10 years', 1999.00, 3650,
           0, 2000, 100, TRUE, TRUE, 'download'
    WHERE NOT EXISTS (
        SELECT 1 FROM subscription_plans WHERE name = 'Desktop Ultimate (10Y)' AND platform_id = desktop_id
    );
    
    -- MOBILE: Basic Plan (3 months)
    INSERT INTO subscription_plans (
        platform_id, name, description, price, duration_days,
        max_views, max_downloads, max_users, commercial_use,
        redistribution_allowed, access_level
    )
    SELECT mobile_id, 'Mobile Basic', 'Basic mobile app font access for 3 months', 29.99, 90,
           30000, 25, 1, FALSE, FALSE, 'both'
    WHERE NOT EXISTS (
        SELECT 1 FROM subscription_plans WHERE name = 'Mobile Basic' AND platform_id = mobile_id
    );
    
    -- MOBILE: Standard Plan (1 month)
    INSERT INTO subscription_plans (
        platform_id, name, description, price, duration_days,
        max_views, max_downloads, max_users, commercial_use,
        redistribution_allowed, access_level
    )
    SELECT mobile_id, 'Mobile Standard', 'Standard mobile font license with commercial use', 124.99, 368,
           75000, 100, 3, TRUE, FALSE, 'both'
    WHERE NOT EXISTS (
        SELECT 1 FROM subscription_plans WHERE name = 'Mobile Standard' AND platform_id = mobile_id
    );
    
    -- MOBILE: 10-Year Plan
    INSERT INTO subscription_plans (
        platform_id, name, description, price, duration_days,
        max_views, max_downloads, max_users, commercial_use,
        redistribution_allowed, access_level
    )
    SELECT mobile_id, 'Mobile Ultimate (10Y)', 'Premium mobile license for 10 years', 1599.00, 3650,
           500000, 2000, 50, TRUE, TRUE, 'both'
    WHERE NOT EXISTS (
        SELECT 1 FROM subscription_plans WHERE name = 'Mobile Ultimate (10Y)' AND platform_id = mobile_id
    );
    
END //
DELIMITER ;


-- Discount Data
INSERT INTO discounts (name, rate, valid_from, valid_until)
SELECT t.name, t.rate, t.valid_from, t.valid_until
FROM (
    SELECT 'New User Discount' AS name, 10.00 AS rate,
           DATE_SUB(CURDATE(), INTERVAL 5 YEAR) AS valid_from,
           DATE_ADD(CURDATE(),INTERVAL 1 YEAR) AS valid_until
    UNION
    SELECT 'Holiday Sale', 20.00,
           DATE_SUB(CURDATE(), INTERVAL 5 YEAR),
           DATE_ADD(CURDATE(),INTERVAL 1 YEAR)
    UNION
    SELECT 'Black Friday Special', 50.00,
           DATE_SUB(CURDATE(), INTERVAL 5 YEAR),
           DATE_ADD(CURDATE(),INTERVAL 1 YEAR)
) AS t
LEFT JOIN discounts d ON d.name = t.name
WHERE d.id IS NULL;


-- Tax data
INSERT INTO taxes (name, rate, country,valid_from, valid_until)
SELECT 
    CONCAT('Standard Tax - ', u.country_code),
    ROUND(10 + (RAND() * 10), 2), 
    u.country_code,
    DATE_SUB(CURDATE(), INTERVAL 5 YEAR),
	DATE_ADD(CURDATE(),INTERVAL 1 YEAR)
FROM (
    SELECT DISTINCT country_code FROM users WHERE country_code IS NOT NULL
) AS u
WHERE NOT EXISTS (
    SELECT 1 FROM taxes WHERE country = u.country_code
);



INSERT INTO payment_statuses (name, description)
SELECT t.name, t.description
FROM (
    SELECT 'Pending' AS name, 'Awaiting payment confirmation' AS description
    UNION
    SELECT 'Completed', 'Payment completed successfully'
    UNION
    SELECT 'Canceled', 'Payment was canceled by user or system'
) AS t
LEFT JOIN payment_statuses ps ON ps.name = t.name
WHERE ps.id IS NULL;

INSERT INTO payment_methods (name, description)
SELECT t.name, t.description
FROM (
    SELECT 'Credit Card' AS name, 'Paid via credit/debit card' AS description
    UNION
    SELECT 'PayPal', 'Paid via PayPal account'
    UNION
    SELECT 'Bank Transfer', 'Manual bank transfer'
    UNION
    SELECT 'Esewa', 'Paid using Esewa wallet'
) AS t
LEFT JOIN payment_methods pm ON pm.name = t.name
WHERE pm.id IS NULL;




Call InsertDefaultSubscriptionPlans();



