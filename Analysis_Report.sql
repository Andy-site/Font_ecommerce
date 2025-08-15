-- FROM USER TABLE
-- User count
select count(*) from users;

-- Roles per user
select 
	r.name,count(ur.id) from user_roles ur
join roles r on r.id = ur.role_id
group by r.name;

-- Region wise user
select country_code,count(*) from users 
group by country_code;

--  User Registration Trends by Month
SELECT 
    DATE_FORMAT(created_at, '%Y-%m') as month,
    COUNT(*) as new_users
FROM users 
WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
AND is_deleted = FALSE
GROUP BY DATE_FORMAT(created_at, '%Y-%m')
ORDER BY month;



--  Customer Lifetime Value Analysis -- top 20
SELECT 
    u.id,
    u.name,
    u.email,
    u.created_at,
    COUNT(DISTINCT o.id) as total_orders,
    SUM(o.grand_total) as lifetime_value,
    AVG(o.grand_total) as avg_order_value,
    DATEDIFF(CURDATE(), u.created_at) as days_since_registration
FROM users u
JOIN orders o ON u.id = o.user_id
JOIN payments p ON p.order_id = o.id
WHERE u.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
AND u.is_deleted = FALSE
AND p.status_id = 2
GROUP BY u.id, u.name, u.email, u.created_at
HAVING total_orders > 1
ORDER BY lifetime_value DESC
LIMIT 20;


-- User with most order placement
-- Using CTE
with order_count as
	(
	select user_id ,count(*) as total_order
	from orders 
	group by user_id),
max_order_count as(
	select max(total_order) as max_order from order_count)
select 
	u.name,max_order
from order_count 
join max_order_count on max_order_count.max_order = order_count.total_order
join users u on u.id = order_count.user_id;

-- USER WITH most order payment completed
with count_order as
	(select user_id,count(id) as total_order 
	from orders 
	group by user_id),
completed_orders as
	(select o.user_id,count(o.id) as completed_order_count
	from orders o
	join payments p on
	p.order_id = o.id
	where p.status_id =2
	group by o.user_id)
Select 
	u.name,total_order,coalesce(co.completed_order_count,0) as completed_order
from count_order c
left join completed_orders co on
co.user_id= c.user_id
join users u on
u.id = c.user_id
order by co.completed_order_count desc;
    
-- USER WITH most order payment cancelled

with count_order as
	(select user_id,count(id) as total_order 
	from orders 
	group by user_id),
cancelled_orders as
	(select o.user_id,count(o.id) as cancelled_order_count
	from orders o
	join payments p on
	p.order_id = o.id
	where p.status_id =3
	group by o.user_id)
Select 
	u.name,total_order,coalesce(co.cancelled_order_count,0) as cancelled_order
from count_order c
left join cancelled_orders co on
co.user_id= c.user_id
join users u on
u.id = c.user_id
order by co.cancelled_order_count desc;

    
-- USER WITH most order payment pending
with count_order as
	(select user_id,count(id) as total_order 
	from orders 
	group by user_id),
pending_orders as
	(select o.user_id,count(o.id) as pending_order_count
	from orders o
	join payments p on
	p.order_id = o.id
	where p.status_id =1
	group by o.user_id)
Select 
	u.name,total_order,coalesce(co.pending_order_count,0) as pending_order
from count_order c
left join pending_orders co on
co.user_id= c.user_id
join users u on
u.id = c.user_id
order by co.pending_order_count desc;


-- users total_order, completed_order,cancelled_order_ratio
CREATE OR REPLACE VIEW user_order_summary AS
WITH total_orders AS (
    SELECT user_id, COUNT(*) AS total_orders
    FROM orders
    GROUP BY user_id
),
completed_orders AS (
    SELECT o.user_id, COUNT(*) AS completed_orders
    FROM orders o
    JOIN payments p ON p.order_id = o.id
    WHERE p.status_id = 2
    GROUP BY o.user_id
),
cancelled_orders AS (
    SELECT o.user_id, COUNT(*) AS cancelled_orders
    FROM orders o
    JOIN payments p ON p.order_id = o.id
    WHERE p.status_id = 3
    GROUP BY o.user_id
),
pending_orders AS (
    SELECT o.user_id, COUNT(*) AS pending_orders
    FROM orders o
    JOIN payments p ON p.order_id = o.id
    WHERE p.status_id = 1
    GROUP BY o.user_id
)
SELECT 
    u.id AS user_id,
    u.name,
    t.total_orders,
    COALESCE(c.completed_orders, 0) AS completed_orders,
    COALESCE(x.cancelled_orders, 0) AS cancelled_orders,
    COALESCE(p.pending_orders, 0) AS pending_orders,
    ROUND(COALESCE(c.completed_orders, 0) / t.total_orders, 2) AS completion_ratio,
    ROUND(COALESCE(x.cancelled_orders, 0) / t.total_orders, 2) AS cancellation_ratio,
    ROUND(COALESCE(p.pending_orders, 0) / t.total_orders, 2) AS pending_ratio
FROM total_orders t
JOIN users u ON u.id = t.user_id
LEFT JOIN completed_orders c ON c.user_id = t.user_id
LEFT JOIN cancelled_orders x ON x.user_id = t.user_id
LEFT JOIN pending_orders p ON p.user_id = t.user_id;

SELECT * FROM user_order_summary ORDER BY cancellation_ratio DESC;
SELECT * FROM user_order_summary ORDER BY completion_ratio DESC;
SELECT * FROM user_order_summary WHERE pending_ratio > 0.2;


-- -- Users without any order placements
select u.name from 
users u
left join orders o on
o.user_id = u.id
where o.user_id is null;

-- USER WITH most fonts orders
with font_count as
	(select o.user_id as user_id,count(oi.id) as total_fonts
	from orders o
	join order_items oi on
	oi.order_id = o.id
	group by o.user_id),
max_fonts as
	(select max(total_fonts) as max_fonts_buy from font_count)
select u.name,m.max_fonts_buy
from max_fonts m
join font_count f on
f.total_fonts = m.max_fonts_buy
join users u on
u.id = f.user_id;

-- Total Revenue by Year
SELECT 
    YEAR(o.created_at) AS year,
    SUM(o.grand_total) AS total_revenue,
    COUNT(*) AS total_orders
FROM orders o
JOIN payments p ON o.id = p.order_id
JOIN payment_statuses ps on ps.id = p.status_id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
  AND ps.name = 'Completed'
GROUP BY YEAR(o.created_at)
ORDER BY total_revenue desc;


-- Total Cancelled order per Year
SELECT 
    YEAR(o.created_at) AS year,
    COUNT(*) AS cancel_orders
FROM orders o
JOIN payments p ON o.id = p.order_id
JOIN payment_statuses pi on pi.id = p.status_id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
  AND pi.name = 'Canceled'
GROUP BY YEAR(o.created_at)
ORDER BY year;

--  Monthly Revenue Trend (Last 12 Months)
SELECT 
    DATE_FORMAT(o.created_at, '%Y-%m') as month,
    SUM(grand_total) as revenue,
    COUNT(*) as orders,
    AVG(grand_total) as avg_order_value
FROM orders o
JOIN payments p ON o.id = p.order_id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 12 MONTH) and p.status_id =2
GROUP BY DATE_FORMAT(o.created_at, '%Y-%m')
ORDER BY month;

--  Top 10 Best-Selling Fonts by Revenue
SELECT 
    f.family,
    f.variant,
    SUM(oi.final_price * oi.quantity) as total_revenue,
    SUM(oi.quantity) as total_sold
FROM order_items oi
JOIN fonts f ON oi.font_id = f.id
JOIN orders o ON oi.order_id = o.id
JOIN payments p ON o.id = p.order_id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR) and p.status_id =2
GROUP BY f.id, f.family, f.variant
ORDER BY total_revenue DESC
LIMIT 10;

--  Platform Performance Analysis
SELECT 
    fp.name as platform,
    COUNT(DISTINCT oi.order_id) as orders,
    SUM(oi.final_price * oi.quantity) as revenue,
    AVG(oi.final_price) as avg_price,
    fp.price_multiplier
FROM font_platforms fp
JOIN order_items oi ON fp.id = oi.platform_id
JOIN orders o ON oi.order_id = o.id
JOIN payments p ON o.id = p.order_id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR) and p.status_id =2
GROUP BY fp.id, fp.name, fp.price_multiplier
ORDER BY revenue DESC;


--  Subscription Plan Performance
SELECT 
    sp.name as plan_name,
    fp.name as platform,
    COUNT(us.id) as total_subscriptions,
    SUM(sp.price) as total_revenue,
    AVG(DATEDIFF(us.end_date, us.start_date)) as avg_duration_days,
    COUNT(CASE WHEN us.is_active = TRUE THEN 1 END) as active_subscriptions
FROM subscription_plans sp
JOIN font_platforms fp ON sp.platform_id = fp.id
LEFT JOIN user_subscriptions us ON sp.id = us.subscription_plan_id
WHERE us.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
GROUP BY sp.id, sp.name, fp.name
ORDER BY total_revenue DESC;


--  Geographic Revenue Distribution
SELECT 
    u.country_code,
    count(u.id) as customers,
    COUNT(DISTINCT u.id) as unique_customers,
    COUNT(o.id) as total_orders,
    SUM(o.grand_total) as total_revenue,
    AVG(o.grand_total) as avg_order_value
FROM users u
JOIN orders o ON u.id = o.user_id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
AND u.country_code IS NOT NULL
GROUP BY u.country_code
ORDER BY total_revenue DESC;

-- Payment Method usage
SELECT 
    pm.name as payment_method,
    COUNT(p.id) as transaction_count,
    SUM(p.amount) as total_amount,
    AVG(p.amount) as avg_transaction_amount
FROM payment_methods pm
JOIN payments p ON pm.id = p.payment_type_id
WHERE p.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
AND p.is_deleted = FALSE
GROUP BY pm.id, pm.name
ORDER BY transaction_count DESC;

--  Seasonal Sales Analysis
SELECT 
    QUARTER(o.created_at) as quarter,
    YEAR(o.created_at) as year,
    COUNT(*) as orders,
    SUM(o.grand_total) as revenue,
    AVG(o.grand_total) as avg_order_value
FROM orders o
join payments p on p.order_id =o.id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR) and p.status_id = 2
GROUP BY YEAR(o.created_at), QUARTER(o.created_at)
ORDER BY year, quarter;

--  Font Category Performance
SELECT 
    f.category,
    COUNT(DISTINCT f.id) as unique_fonts,
    SUM(oi.quantity) as total_sales,
    SUM(oi.final_price * oi.quantity) as total_revenue,
    AVG(f.base_price) as avg_base_price
FROM fonts f
JOIN order_items oi ON f.id = oi.font_id
JOIN orders o ON oi.order_id = o.id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR) 
GROUP BY f.category
ORDER BY total_revenue DESC;




-- Tax Collection Summary by Country
SELECT 
    t.country_code,
    t.name as tax_name,
    t.rate as tax_rate,
    COUNT(o.id) as orders_count,
    SUM(o.tax_total) as total_tax_collected,
    SUM(o.grand_total) as total_revenue_including_tax
FROM taxes t
JOIN users u ON t.country_code = u.country_code
JOIN orders o ON u.id = o.user_id
JOIN payments p ON p.order_id =o.id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
AND p.status_id = 2
GROUP BY t.country_code, t.name, t.rate
ORDER BY total_tax_collected DESC;

--  User Activity and Engagement Metrics
SELECT 
    YEAR(o.created_at) as year,
    COUNT(DISTINCT o.user_id) as active_users,
    COUNT(o.id) as total_orders,
    ROUND(COUNT(o.id) / COUNT(DISTINCT o.user_id), 2) as orders_per_active_user,
    SUM(o.grand_total) / COUNT(DISTINCT o.user_id) as revenue_per_active_user
FROM orders o
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
GROUP BY YEAR(o.created_at)
ORDER BY year;

--  Payment Success Rate Analysis
SELECT 
    ps.name as payment_status,
    pm.name as payment_method,
    COUNT(p.id) as transaction_count,
    SUM(p.amount) as total_amount,
    ROUND((COUNT(p.id) / (SELECT COUNT(*) FROM payments WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR))) * 100, 2) as percentage
FROM payments p
JOIN payment_statuses ps ON p.status_id = ps.id
JOIN payment_methods pm ON p.payment_type_id = pm.id
WHERE p.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
AND p.is_deleted = FALSE
GROUP BY ps.name, pm.name
ORDER BY transaction_count DESC;

--  Repeat Customer Analysis
SELECT 
    'First-time buyers' as customer_type,
    COUNT(*) as count,
    SUM(grand_total) as revenue,
    AVG(grand_total) as avg_order_value
FROM orders o1
WHERE o1.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
AND NOT EXISTS (
    SELECT 1 FROM orders o2 
    WHERE o2.user_id = o1.user_id 
    AND o2.created_at < o1.created_at
)
UNION ALL
SELECT 
    'Repeat customers' as customer_type,
    COUNT(*) as count,
    SUM(grand_total) as revenue,
    AVG(grand_total) as avg_order_value
FROM orders o1
WHERE o1.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
AND EXISTS (
    SELECT 1 FROM orders o2 
    WHERE o2.user_id = o1.user_id 
    AND o2.created_at < o1.created_at
);

--  Font Pricing Analysis
SELECT 
    CASE 
        WHEN f.base_price < 70 THEN 'Budget (< $70)'
        WHEN f.base_price BETWEEN 70 AND 110 THEN 'Mid-range ($70-1100)'
        WHEN f.base_price BETWEEN 110 AND 140 THEN 'Premium ($110-140)'
        ELSE 'Luxury (> $140)'
    END as price_range,
    COUNT(DISTINCT f.id) as font_count,
    SUM(oi.quantity) as total_sales,
    SUM(oi.final_price * oi.quantity) as total_revenue,
    AVG(f.base_price) as avg_base_price
FROM fonts f
JOIN order_items oi ON f.id = oi.font_id
JOIN orders o ON oi.order_id = o.id
JOIN payments p on p.order_id = o.id
WHERE p.status_id =2
GROUP BY 
    CASE 
        WHEN f.base_price < 70 THEN 'Budget (< $70)'
        WHEN f.base_price BETWEEN 70 AND 110 THEN 'Mid-range ($70-1100)'
        WHEN f.base_price BETWEEN 110 AND 140 THEN 'Premium ($110-140)'
        ELSE 'Luxury (> $140)'
    END
ORDER BY avg_base_price;

--  Subscription Renewal Rate
SELECT 
    sp.name as plan_name,
    COUNT(*) as total_subscriptions
FROM subscription_plans sp
JOIN user_subscriptions us ON sp.id = us.subscription_plan_id
WHERE us.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
GROUP BY sp.id, sp.name, sp.duration_days;

--  Daily Average Orders (Last 90 Days)
SELECT 
    DATE(created_at) as order_date,
    COUNT(*) as daily_orders,
    SUM(grand_total) as daily_revenue,
    AVG(grand_total) as avg_order_value
FROM orders
WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 90 DAY)
GROUP BY DATE(created_at)
ORDER BY order_date DESC;

--  Font Popularity by variant
SELECT 
    f.variant,
    COUNT(DISTINCT f.id) as unique_fonts,
    SUM(oi.quantity) as total_downloads,
    SUM(oi.final_price * oi.quantity) as revenue,
    AVG(f.base_price) as avg_price
FROM fonts f
JOIN order_items oi ON f.id = oi.font_id
JOIN orders o ON oi.order_id = o.id
JOIN payments p on p.order_id = o.id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR) and p.status_id =2
GROUP BY f.variant
ORDER BY total_downloads DESC
LIMIT 15;

--  Top 20 Customers by Order Frequency
SELECT 
    u.name,
    u.email,
    u.country_code,
    COUNT(o.id) as order_count,
    SUM(o.grand_total) as total_spent,
    AVG(o.grand_total) as avg_order_value,
    MIN(o.created_at) as first_order,
    MAX(o.created_at) as last_order
FROM users u
JOIN orders o ON u.id = o.user_id
JOIN payments p ON p.order_id = o.id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR) AND p.status_id =2
GROUP BY u.id, u.name, u.email, u.country_code
HAVING order_count >= 5
ORDER BY order_count DESC, total_spent DESC
LIMIT 20;

-- Revenue Impact of Platform Multipliers
SELECT 
    fp.name as platform,
    fp.price_multiplier,
    COUNT(oi.id) as items_sold,
    SUM(oi.base_price * oi.quantity) as base_revenue,
    SUM(oi.final_price * oi.quantity) as actual_revenue,
    SUM(oi.final_price * oi.quantity) - SUM(oi.base_price * oi.quantity) as multiplier_impact
FROM font_platforms fp
JOIN order_items oi ON fp.id = oi.platform_id
JOIN orders o ON oi.order_id = o.id
JOIN payments p ON p.order_id =o.id
WHERE o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR) and p.status_id = 2
GROUP BY fp.id, fp.name, fp.price_multiplier
ORDER BY multiplier_impact DESC;

--  Order Size Distribution Analysis
SELECT 
    CASE 
        WHEN order_total BETWEEN 100 AND 400 THEN '$100-400'
        WHEN order_total BETWEEN 401 AND 800 THEN '$401-800'
        WHEN order_total BETWEEN 801 AND 1200 THEN '$801-1200'
        WHEN order_total BETWEEN 1201 AND 1600 THEN '$1201-1600'
        ELSE '$1600+'
    END as order_size_range,
    COUNT(*) as order_count,
    SUM(order_total) as total_revenue,
    AVG(order_total) as avg_order_value
FROM (
    SELECT grand_total as order_total
    FROM orders o
    join payments p on p.order_id=o.id
    WHERE p.status_id =2
) as order_data
GROUP BY 
    CASE 
        WHEN order_total BETWEEN 100 AND 400 THEN '$100-400'
        WHEN order_total BETWEEN 401 AND 800 THEN '$401-800'
        WHEN order_total BETWEEN 801 AND 1200 THEN '$801-1200'
        WHEN order_total BETWEEN 1201 AND 1600 THEN '$1201-1600'
        ELSE '$1600+'
    END
ORDER BY avg_order_value;

--  Font Variant Performance
SELECT 
    f.variant,
    COUNT(DISTINCT f.id) as font_count,
    SUM(oi.quantity) as total_sales,
    SUM(oi.final_price * oi.quantity) as revenue,
    AVG(f.base_price) as avg_base_price,
    ROUND(SUM(oi.final_price * oi.quantity) / SUM(oi.quantity), 2) as avg_selling_price
FROM fonts f
JOIN order_items oi ON f.id = oi.font_id
JOIN orders o ON oi.order_id = o.id
join payments p on p.order_id = o.id
WHERE p.status_id =2
GROUP BY f.variant
HAVING total_sales > 10
ORDER BY revenue DESC;

--  Peak Shopping Hours Analysis
SELECT 
    HOUR(created_at) as hour_of_day,
    COUNT(*) as order_count,
    SUM(grand_total) as total_revenue,
    AVG(grand_total) as avg_order_value
FROM orders
WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 1 YEAR)
GROUP BY HOUR(created_at)
ORDER BY order_count desc;

--  Font Family Popularity
SELECT 
    f.family,
    COUNT(DISTINCT f.id) as variant_count,
    SUM(oi.quantity) as total_sales,
    SUM(oi.final_price * oi.quantity) as total_revenue,
    AVG(f.base_price) as avg_family_price
FROM fonts f
JOIN order_items oi ON f.id = oi.font_id
JOIN orders o ON oi.order_id = o.id
GROUP BY f.family
HAVING variant_count > 1
ORDER BY total_revenue DESC
LIMIT 20;

--  Subscription Plan Utilization Analysis
SELECT 
    sp.name as plan_name,
    sp.max_downloads,
    sp.max_views,
    COUNT(us.id) as subscribers,
    AVG(sp.price) as avg_price,
    sp.duration_days,
    CASE sp.access_level
        WHEN 'view' THEN 'View Only'
        WHEN 'download' THEN 'Download Only'
        WHEN 'both' THEN 'View & Download'
    END as access_type
FROM subscription_plans sp
LEFT JOIN user_subscriptions us ON sp.id = us.subscription_plan_id
WHERE sp.is_active = TRUE
AND (us.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR) OR us.created_at IS NULL)
GROUP BY sp.id, sp.name, sp.max_downloads, sp.max_views, sp.price, sp.duration_days, sp.access_level
ORDER BY subscribers DESC;

-- Weekend vs Weekday Sales Analysis
SELECT 
    CASE 
        WHEN DAYOFWEEK(created_at) IN (1, 7) THEN 'Weekend'
        ELSE 'Weekday'
    END as day_type,
    COUNT(*) as order_count,
    SUM(grand_total) as total_revenue,
    AVG(grand_total) as avg_order_value,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM orders WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 1 YEAR)) * 100, 2) as percentage_of_orders
FROM orders
WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 1 YEAR)
GROUP BY 
    CASE 
        WHEN DAYOFWEEK(created_at) IN (1, 7) THEN 'Weekend'
        ELSE 'Weekday'
    END;

--  User Purchase Patterns by Registration Age
SELECT 
    CASE 
        WHEN DATEDIFF(CURDATE(), u.created_at) <= 30 THEN 'New Users (0-30 days)'
        WHEN DATEDIFF(CURDATE(), u.created_at) <= 90 THEN 'Recent Users (31-90 days)'
        WHEN DATEDIFF(CURDATE(), u.created_at) <= 365 THEN 'Established Users (3-12 months)'
        ELSE 'Veteran Users (1+ years)'
    END as user_age_category,
    COUNT(DISTINCT u.id) as user_count,
    COUNT(o.id) as total_orders,
    SUM(o.grand_total) as total_revenue,
    ROUND(COUNT(o.id) / COUNT(DISTINCT u.id), 2) as orders_per_user,
    ROUND(SUM(o.grand_total) / COUNT(DISTINCT u.id), 2) as revenue_per_user
FROM users u
LEFT JOIN orders o ON u.id = o.user_id AND o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
JOIN payments p on p.order_id =o.id
WHERE p.status_id=2
GROUP BY 
    CASE 
        WHEN DATEDIFF(CURDATE(), u.created_at) <= 30 THEN 'New Users (0-30 days)'
        WHEN DATEDIFF(CURDATE(), u.created_at) <= 90 THEN 'Recent Users (31-90 days)'
        WHEN DATEDIFF(CURDATE(), u.created_at) <= 365 THEN 'Established Users (3-12 months)'
        ELSE 'Veteran Users (1+ years)'
    END
ORDER BY revenue_per_user DESC;

--  Inactive User Reactivation Potential
SELECT 
    CASE 
        WHEN DATEDIFF(CURDATE(), last_order) BETWEEN 90 AND 180 THEN 'Recently Inactive (3-6 months)'
        WHEN DATEDIFF(CURDATE(), last_order) BETWEEN 181 AND 365 THEN 'Moderately Inactive (6-12 months)'
        WHEN DATEDIFF(CURDATE(), last_order) > 365 THEN 'Highly Inactive (1+ years)'
    END as inactivity_level,
    COUNT(*) as user_count,
    SUM(total_spent) as total_historical_value,
    AVG(total_spent) as avg_historical_value,
    AVG(order_count) as avg_historical_orders
FROM (
    SELECT 
        u.id,
        u.name,
        u.email,
        MAX(o.created_at) as last_order,
        COUNT(o.id) as order_count,
        SUM(o.grand_total) as total_spent
    FROM users u
    JOIN orders o ON u.id = o.user_id
    WHERE u.is_deleted = FALSE
    AND o.created_at >= DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
    GROUP BY u.id, u.name, u.email
    HAVING last_order < DATE_SUB(CURDATE(), INTERVAL 90 DAY)
) inactive_users
GROUP BY 
    CASE 
        WHEN DATEDIFF(CURDATE(), last_order) BETWEEN 90 AND 180 THEN 'Recently Inactive (3-6 months)'
        WHEN DATEDIFF(CURDATE(), last_order) BETWEEN 181 AND 365 THEN 'Moderately Inactive (6-12 months)'
        WHEN DATEDIFF(CURDATE(), last_order) > 365 THEN 'Highly Inactive (1+ years)'
    END
ORDER BY avg_historical_value DESC;

-- Rank user by lifetime value
SELECT 
    u.id,
    u.name,
    u.email,
    u.created_at,
    COUNT(DISTINCT o.id) AS total_orders,
    SUM(o.grand_total) AS lifetime_value,
    AVG(o.grand_total) AS avg_order_value,
    RANK() OVER (ORDER BY SUM(o.grand_total) DESC) AS value_rank
FROM users u
JOIN orders o ON u.id = o.user_id
JOIN payments p ON p.order_id = o.id
WHERE p.status_id = 2 AND u.is_deleted = FALSE
GROUP BY u.id, u.name, u.email, u.created_at
limit 50;

 -- Cumulative Revenue Over Time
 SELECT 
    DATE_FORMAT(o.created_at, '%Y-%m') AS month,
    SUM(o.grand_total) AS monthly_revenue,
    SUM(SUM(o.grand_total)) OVER (ORDER BY DATE_FORMAT(o.created_at, '%Y-%m')) AS cumulative_revenue
FROM orders o
JOIN payments p ON o.id = p.order_id
WHERE p.status_id = 2
GROUP BY DATE_FORMAT(o.created_at, '%Y-%m')
ORDER BY month;


-- 2 year user registration
SELECT 
    DATE_FORMAT(created_at, '%Y-%m') AS month,
    COUNT(*) AS new_users,
    SUM(COUNT(*)) OVER (ORDER BY DATE_FORMAT(created_at, '%Y-%m')) AS cumulative_users
FROM users
WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 2 YEAR)
AND is_deleted = FALSE
GROUP BY DATE_FORMAT(created_at, '%Y-%m')
ORDER BY month;


-- User Order Completion Ratio with RANK
SELECT 
    u.id,
    u.name,
    COUNT(DISTINCT o.id) AS total_orders,
    SUM(CASE WHEN p.status_id = 2 THEN 1 ELSE 0 END) AS completed_orders,
    ROUND(1.0 * SUM(CASE WHEN p.status_id = 2 THEN 1 ELSE 0 END) / COUNT(DISTINCT o.id), 2) AS completion_ratio,
    RANK() OVER (ORDER BY ROUND(1.0 * SUM(CASE WHEN p.status_id = 2 THEN 1 ELSE 0 END) / COUNT(DISTINCT o.id), 2) DESC) AS completion_rank
FROM users u
JOIN orders o ON o.user_id = u.id
JOIN payments p ON p.order_id = o.id
GROUP BY u.id, u.name
order by completed_orders
limit 100;

-- Most Ordered Fonts by User with DENSE_RANK
SELECT 
    u.name,
    COUNT(oi.id) AS total_fonts,
    DENSE_RANK() OVER (ORDER BY COUNT(oi.id) DESC) AS font_rank
FROM users u
JOIN orders o ON o.user_id = u.id
JOIN order_items oi ON oi.order_id = o.id
GROUP BY u.id, u.name;

-- Yearly Revenue with Comparison to Previous Year
SELECT 
    YEAR(o.created_at) AS year,
    SUM(o.grand_total) AS total_revenue,
    LAG(SUM(o.grand_total)) OVER (ORDER BY YEAR(o.created_at)) AS last_year_revenue,
    SUM(o.grand_total) - LAG(SUM(o.grand_total)) OVER (ORDER BY YEAR(o.created_at)) AS revenue_growth
FROM orders o
JOIN payments p ON o.id = p.order_id
WHERE p.status_id = 2
GROUP BY YEAR(o.created_at)
ORDER BY year;

-- User Order Statistics with Percent Rank
SELECT 
    u.name,
    COUNT(o.id) AS total_orders,
    PERCENT_RANK() OVER (ORDER BY COUNT(o.id)) AS order_percentile
FROM users u
JOIN orders o ON o.user_id = u.id
GROUP BY u.id, u.name
ORDER BY order_percentile DESC;

-- Users with High Pending Order Ratio
SELECT 
    u.name,
    COUNT(o.id) AS total_orders,
    SUM(CASE WHEN p.status_id = 1 THEN 1 ELSE 0 END) AS pending_orders,
    ROUND(SUM(CASE WHEN p.status_id = 1 THEN 1 ELSE 0 END) / COUNT(o.id), 2) AS pending_ratio,
    NTILE(4) OVER (ORDER BY ROUND(SUM(CASE WHEN p.status_id = 1 THEN 1 ELSE 0 END) / COUNT(o.id), 2) DESC) AS quartile
FROM users u
JOIN orders o ON u.id = o.user_id
JOIN payments p ON p.order_id = o.id
GROUP BY u.id, u.name
HAVING pending_ratio > 0.2
order by pending_orders;

