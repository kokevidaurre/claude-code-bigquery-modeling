-- Synthetic E-commerce Data Generator
-- Creates realistic staging data for data modeling exercises
--
-- Usage:
-- 1. Replace YOUR_PROJECT.YOUR_DATASET with your actual project/dataset
-- 2. Run this script in BigQuery console or via bq CLI
-- 3. Data will be created in staging tables prefixed with stg_

-- =============================================================================
-- CONFIGURATION
-- =============================================================================
-- Adjust these values to control data volume

-- Number of records to generate:
-- Customers: 1,000
-- Products: 500
-- Orders: 50,000 (avg 3 items each = ~150,000 line items)
-- Date range: Last 2 years


-- =============================================================================
-- STEP 1: Create Customers
-- =============================================================================

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_customers` AS
WITH
-- Generate base customer IDs
customer_ids AS (
  SELECT
    CONCAT('CUST-', LPAD(CAST(num AS STRING), 6, '0')) AS customer_id,
    num
  FROM UNNEST(GENERATE_ARRAY(1, 1000)) AS num
),

-- Random first names
first_names AS (
  SELECT name, ROW_NUMBER() OVER() AS idx FROM UNNEST([
    'James', 'Mary', 'John', 'Patricia', 'Robert', 'Jennifer', 'Michael', 'Linda',
    'William', 'Elizabeth', 'David', 'Barbara', 'Richard', 'Susan', 'Joseph', 'Jessica',
    'Thomas', 'Sarah', 'Christopher', 'Karen', 'Daniel', 'Nancy', 'Matthew', 'Lisa',
    'Anthony', 'Betty', 'Mark', 'Margaret', 'Donald', 'Sandra', 'Steven', 'Ashley',
    'Paul', 'Kimberly', 'Andrew', 'Emily', 'Joshua', 'Donna', 'Kenneth', 'Michelle'
  ]) AS name
),

-- Random last names
last_names AS (
  SELECT name, ROW_NUMBER() OVER() AS idx FROM UNNEST([
    'Smith', 'Johnson', 'Williams', 'Brown', 'Jones', 'Garcia', 'Miller', 'Davis',
    'Rodriguez', 'Martinez', 'Hernandez', 'Lopez', 'Gonzalez', 'Wilson', 'Anderson',
    'Thomas', 'Taylor', 'Moore', 'Jackson', 'Martin', 'Lee', 'Perez', 'Thompson',
    'White', 'Harris', 'Sanchez', 'Clark', 'Ramirez', 'Lewis', 'Robinson', 'Walker'
  ]) AS name
),

-- Cities with states
cities AS (
  SELECT city, state, ROW_NUMBER() OVER() AS idx FROM (
    SELECT 'New York' AS city, 'NY' AS state UNION ALL
    SELECT 'Los Angeles', 'CA' UNION ALL
    SELECT 'Chicago', 'IL' UNION ALL
    SELECT 'Houston', 'TX' UNION ALL
    SELECT 'Phoenix', 'AZ' UNION ALL
    SELECT 'Philadelphia', 'PA' UNION ALL
    SELECT 'San Antonio', 'TX' UNION ALL
    SELECT 'San Diego', 'CA' UNION ALL
    SELECT 'Dallas', 'TX' UNION ALL
    SELECT 'San Jose', 'CA' UNION ALL
    SELECT 'Austin', 'TX' UNION ALL
    SELECT 'Jacksonville', 'FL' UNION ALL
    SELECT 'Fort Worth', 'TX' UNION ALL
    SELECT 'Columbus', 'OH' UNION ALL
    SELECT 'Charlotte', 'NC' UNION ALL
    SELECT 'Seattle', 'WA' UNION ALL
    SELECT 'Denver', 'CO' UNION ALL
    SELECT 'Boston', 'MA' UNION ALL
    SELECT 'Portland', 'OR' UNION ALL
    SELECT 'Atlanta', 'GA'
  )
)

SELECT
  c.customer_id,
  fn.name AS first_name,
  ln.name AS last_name,
  LOWER(CONCAT(fn.name, '.', ln.name, MOD(c.num, 100), '@email.com')) AS email,
  CONCAT('555-', LPAD(CAST(MOD(c.num * 7, 10000) AS STRING), 4, '0')) AS phone,
  CONCAT(CAST(MOD(c.num * 123, 9999) + 1 AS STRING), ' ', ln.name, ' Street') AS address_line1,
  ct.city,
  ct.state,
  LPAD(CAST(MOD(c.num * 31, 90000) + 10000 AS STRING), 5, '0') AS postal_code,
  'USA' AS country,
  CASE MOD(c.num, 10)
    WHEN 0 THEN 'Premium'
    WHEN 1 THEN 'Premium'
    WHEN 2 THEN 'Standard'
    WHEN 3 THEN 'Standard'
    WHEN 4 THEN 'Standard'
    WHEN 5 THEN 'Standard'
    WHEN 6 THEN 'New'
    WHEN 7 THEN 'New'
    WHEN 8 THEN 'New'
    ELSE 'Inactive'
  END AS customer_segment,
  CASE MOD(c.num, 5)
    WHEN 0 THEN 'Organic'
    WHEN 1 THEN 'Paid Search'
    WHEN 2 THEN 'Social Media'
    WHEN 3 THEN 'Referral'
    ELSE 'Email'
  END AS acquisition_channel,
  DATE_SUB(CURRENT_DATE(), INTERVAL CAST(MOD(c.num * 17, 730) AS INT64) DAY) AS signup_date,
  CURRENT_TIMESTAMP() AS created_at

FROM customer_ids c
CROSS JOIN first_names fn ON MOD(c.num, 40) + 1 = fn.idx
CROSS JOIN last_names ln ON MOD(c.num * 7, 31) + 1 = ln.idx
CROSS JOIN cities ct ON MOD(c.num * 3, 20) + 1 = ct.idx;


-- =============================================================================
-- STEP 2: Create Products
-- =============================================================================

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_products` AS
WITH
product_data AS (
  SELECT * FROM UNNEST([
    -- Electronics
    STRUCT('iPhone 15 Pro' AS name, 'Electronics' AS cat1, 'Phones' AS cat2, 'Smartphones' AS cat3, 'Apple' AS brand, 899.00 AS cost, 1199.00 AS price),
    STRUCT('iPhone 15', 'Electronics', 'Phones', 'Smartphones', 'Apple', 699.00, 999.00),
    STRUCT('Samsung Galaxy S24', 'Electronics', 'Phones', 'Smartphones', 'Samsung', 650.00, 899.00),
    STRUCT('Google Pixel 8', 'Electronics', 'Phones', 'Smartphones', 'Google', 549.00, 699.00),
    STRUCT('MacBook Air M3', 'Electronics', 'Computers', 'Laptops', 'Apple', 999.00, 1299.00),
    STRUCT('MacBook Pro 14"', 'Electronics', 'Computers', 'Laptops', 'Apple', 1599.00, 1999.00),
    STRUCT('Dell XPS 15', 'Electronics', 'Computers', 'Laptops', 'Dell', 1199.00, 1499.00),
    STRUCT('HP Spectre x360', 'Electronics', 'Computers', 'Laptops', 'HP', 899.00, 1199.00),
    STRUCT('iPad Pro 12.9"', 'Electronics', 'Tablets', 'Tablets', 'Apple', 899.00, 1099.00),
    STRUCT('iPad Air', 'Electronics', 'Tablets', 'Tablets', 'Apple', 499.00, 599.00),
    STRUCT('Samsung Galaxy Tab S9', 'Electronics', 'Tablets', 'Tablets', 'Samsung', 649.00, 849.00),
    STRUCT('AirPods Pro', 'Electronics', 'Audio', 'Earbuds', 'Apple', 179.00, 249.00),
    STRUCT('AirPods Max', 'Electronics', 'Audio', 'Headphones', 'Apple', 399.00, 549.00),
    STRUCT('Sony WH-1000XM5', 'Electronics', 'Audio', 'Headphones', 'Sony', 299.00, 399.00),
    STRUCT('Apple Watch Series 9', 'Electronics', 'Wearables', 'Smartwatches', 'Apple', 299.00, 399.00),
    STRUCT('Apple Watch Ultra 2', 'Electronics', 'Wearables', 'Smartwatches', 'Apple', 649.00, 799.00),

    -- Apparel
    STRUCT('Basic T-Shirt', 'Apparel', 'Tops', 'T-Shirts', 'Generic', 8.00, 19.99),
    STRUCT('Premium T-Shirt', 'Apparel', 'Tops', 'T-Shirts', 'Premium Brand', 15.00, 34.99),
    STRUCT('Slim Fit Jeans', 'Apparel', 'Bottoms', 'Jeans', 'Generic', 25.00, 59.99),
    STRUCT('Premium Denim Jeans', 'Apparel', 'Bottoms', 'Jeans', 'Premium Brand', 55.00, 129.99),
    STRUCT('Casual Hoodie', 'Apparel', 'Outerwear', 'Hoodies', 'Generic', 22.00, 49.99),
    STRUCT('Winter Jacket', 'Apparel', 'Outerwear', 'Jackets', 'Generic', 65.00, 149.99),
    STRUCT('Running Shoes', 'Apparel', 'Footwear', 'Athletic', 'Nike', 65.00, 129.99),
    STRUCT('Casual Sneakers', 'Apparel', 'Footwear', 'Casual', 'Generic', 35.00, 79.99),
    STRUCT('Formal Dress Shoes', 'Apparel', 'Footwear', 'Formal', 'Premium Brand', 89.00, 199.99),

    -- Home
    STRUCT('Coffee Maker', 'Home', 'Kitchen', 'Appliances', 'KitchenAid', 89.00, 149.99),
    STRUCT('Blender', 'Home', 'Kitchen', 'Appliances', 'Vitamix', 299.00, 449.99),
    STRUCT('Air Fryer', 'Home', 'Kitchen', 'Appliances', 'Ninja', 79.00, 129.99),
    STRUCT('Cookware Set', 'Home', 'Kitchen', 'Cookware', 'All-Clad', 299.00, 499.99),
    STRUCT('Knife Set', 'Home', 'Kitchen', 'Utensils', 'Wusthof', 199.00, 349.99),
    STRUCT('Bed Sheet Set', 'Home', 'Bedroom', 'Bedding', 'Generic', 35.00, 79.99),
    STRUCT('Memory Foam Pillow', 'Home', 'Bedroom', 'Bedding', 'Casper', 45.00, 89.99),
    STRUCT('Desk Lamp', 'Home', 'Office', 'Lighting', 'Generic', 25.00, 59.99),
    STRUCT('Office Chair', 'Home', 'Office', 'Furniture', 'Herman Miller', 699.00, 1199.99),

    -- Sports
    STRUCT('Yoga Mat', 'Sports', 'Fitness', 'Yoga', 'Lululemon', 35.00, 78.00),
    STRUCT('Resistance Bands Set', 'Sports', 'Fitness', 'Equipment', 'Generic', 15.00, 34.99),
    STRUCT('Dumbbell Set', 'Sports', 'Fitness', 'Weights', 'Bowflex', 199.00, 349.99),
    STRUCT('Basketball', 'Sports', 'Team Sports', 'Balls', 'Spalding', 19.00, 39.99),
    STRUCT('Soccer Ball', 'Sports', 'Team Sports', 'Balls', 'Adidas', 25.00, 49.99),
    STRUCT('Tennis Racket', 'Sports', 'Racquet Sports', 'Equipment', 'Wilson', 89.00, 179.99)
  ])
),

numbered AS (
  SELECT *, ROW_NUMBER() OVER() AS idx FROM product_data
)

SELECT
  CONCAT('SKU-', LPAD(CAST(idx AS STRING), 4, '0')) AS product_id,
  name AS product_name,
  CONCAT('Description for ', name) AS description,
  brand,
  cat1 AS category_l1,
  cat2 AS category_l2,
  cat3 AS category_l3,
  cost AS unit_cost,
  price AS standard_price,
  CASE
    WHEN price < 50 THEN 'Budget'
    WHEN price < 200 THEN 'Mid-Range'
    WHEN price < 1000 THEN 'Premium'
    ELSE 'Luxury'
  END AS price_tier,
  TRUE AS is_active,
  CURRENT_TIMESTAMP() AS created_at
FROM numbered;


-- =============================================================================
-- STEP 3: Create Orders and Order Items
-- =============================================================================

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_orders` AS
WITH
-- Generate order IDs
order_ids AS (
  SELECT
    CONCAT('ORD-', LPAD(CAST(num AS STRING), 8, '0')) AS order_id,
    num,
    -- Random customer (weighted toward active customers)
    CONCAT('CUST-', LPAD(CAST(MOD(num * 7, 900) + 1 AS STRING), 6, '0')) AS customer_id,
    -- Random date in last 2 years
    DATE_SUB(CURRENT_DATE(), INTERVAL CAST(MOD(num * 13, 730) AS INT64) DAY) AS order_date,
    -- Order time
    TIME(MOD(num * 3, 24), MOD(num * 7, 60), MOD(num * 11, 60)) AS order_time
  FROM UNNEST(GENERATE_ARRAY(1, 50000)) AS num
)

SELECT
  order_id,
  customer_id,
  order_date,
  TIMESTAMP(DATETIME(order_date, order_time)) AS order_timestamp,
  CASE MOD(num, 20)
    WHEN 0 THEN 'PENDING'
    WHEN 1 THEN 'PROCESSING'
    WHEN 2 THEN 'CANCELLED'
    WHEN 3 THEN 'REFUNDED'
    ELSE 'COMPLETED'
  END AS order_status,
  CASE MOD(num, 5)
    WHEN 0 THEN 'ONLINE_WEB'
    WHEN 1 THEN 'ONLINE_APP'
    WHEN 2 THEN 'STORE'
    WHEN 3 THEN 'PHONE'
    ELSE 'MARKETPLACE'
  END AS channel,
  CURRENT_TIMESTAMP() AS created_at
FROM order_ids;


-- Generate order items
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_order_items` AS
WITH
-- Get orders
orders AS (
  SELECT order_id, CAST(SUBSTR(order_id, 5) AS INT64) AS order_num
  FROM `YOUR_PROJECT.YOUR_DATASET.stg_orders`
),

-- Number of items per order (1-5, weighted toward 2-3)
items_per_order AS (
  SELECT
    order_id,
    order_num,
    CASE MOD(order_num, 10)
      WHEN 0 THEN 1
      WHEN 1 THEN 1
      WHEN 2 THEN 2
      WHEN 3 THEN 2
      WHEN 4 THEN 2
      WHEN 5 THEN 3
      WHEN 6 THEN 3
      WHEN 7 THEN 3
      WHEN 8 THEN 4
      ELSE 5
    END AS num_items
  FROM orders
),

-- Expand to item rows
expanded AS (
  SELECT
    o.order_id,
    o.order_num,
    item_num AS line_number
  FROM items_per_order o
  CROSS JOIN UNNEST(GENERATE_ARRAY(1, o.num_items)) AS item_num
),

-- Get product count for random selection
product_count AS (
  SELECT COUNT(*) AS cnt FROM `YOUR_PROJECT.YOUR_DATASET.stg_products`
)

SELECT
  e.order_id,
  e.line_number,
  p.product_id,
  -- Random quantity (1-3, weighted toward 1)
  CASE MOD(e.order_num * e.line_number, 10)
    WHEN 0 THEN 2
    WHEN 1 THEN 3
    ELSE 1
  END AS quantity,
  p.standard_price AS unit_price,
  -- Random discount (0-20%)
  ROUND(p.standard_price * MOD(e.order_num, 21) / 100, 2) AS discount_amount,
  CURRENT_TIMESTAMP() AS created_at

FROM expanded e
CROSS JOIN product_count pc
JOIN `YOUR_PROJECT.YOUR_DATASET.stg_products` p
  ON p.product_id = CONCAT('SKU-', LPAD(CAST(MOD(e.order_num * e.line_number * 7, pc.cnt) + 1 AS STRING), 4, '0'));


-- Add calculated line_total
UPDATE `YOUR_PROJECT.YOUR_DATASET.stg_order_items`
SET discount_amount = ROUND(unit_price * quantity * RAND() * 0.15, 2)
WHERE TRUE;


-- =============================================================================
-- STEP 4: Verify Generated Data
-- =============================================================================

SELECT 'stg_customers' AS table_name, COUNT(*) AS row_count FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers`
UNION ALL SELECT 'stg_products', COUNT(*) FROM `YOUR_PROJECT.YOUR_DATASET.stg_products`
UNION ALL SELECT 'stg_orders', COUNT(*) FROM `YOUR_PROJECT.YOUR_DATASET.stg_orders`
UNION ALL SELECT 'stg_order_items', COUNT(*) FROM `YOUR_PROJECT.YOUR_DATASET.stg_order_items`;
