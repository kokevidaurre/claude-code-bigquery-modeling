-- Exercise 3: Nested and Repeated Fields
-- Goal: Use BigQuery's native support for denormalized data structures

-- =============================================================================
-- UNDERSTANDING NESTED/REPEATED FIELDS
-- =============================================================================
-- BigQuery supports semi-structured data with:
--
-- STRUCT: A group of fields (like a row within a row)
--   Example: customer STRUCT<name STRING, email STRING>
--
-- ARRAY: A list of values (repeated field)
--   Example: tags ARRAY<STRING>
--
-- Combined: ARRAY<STRUCT<...>> for nested repeated structures
--   Example: line_items ARRAY<STRUCT<sku STRING, qty INT64, price NUMERIC>>
--
-- Benefits:
-- - Fewer JOINs needed (data co-located)
-- - Natural fit for hierarchical data
-- - Often better performance for read patterns
--
-- Trade-offs:
-- - More complex DML (updates to nested data)
-- - Larger row sizes
-- - Not always suitable for highly normalized operations


-- =============================================================================
-- STEP 1: Create a Table with Nested Structures
-- =============================================================================

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.orders_nested` (
  -- Order header
  order_id STRING NOT NULL,
  order_date DATE,
  order_status STRING,

  -- Customer as nested STRUCT (denormalized)
  customer STRUCT<
    customer_id STRING,
    name STRING,
    email STRING,
    segment STRING
  >,

  -- Shipping address as STRUCT
  shipping_address STRUCT<
    street STRING,
    city STRING,
    state STRING,
    postal_code STRING,
    country STRING
  >,

  -- Line items as ARRAY of STRUCTS (one-to-many embedded)
  line_items ARRAY<STRUCT<
    line_number INT64,
    product_id STRING,
    product_name STRING,
    quantity INT64,
    unit_price NUMERIC,
    discount_amount NUMERIC,
    line_total NUMERIC
  >>,

  -- Order-level totals
  subtotal NUMERIC,
  tax_amount NUMERIC,
  shipping_cost NUMERIC,
  total_amount NUMERIC,

  -- Metadata
  created_at TIMESTAMP,
  updated_at TIMESTAMP
);


-- =============================================================================
-- STEP 2: Insert Sample Data
-- =============================================================================

INSERT INTO `YOUR_PROJECT.YOUR_DATASET.orders_nested`
VALUES (
  'ORD-001',
  DATE '2024-01-15',
  'COMPLETED',

  -- Customer STRUCT
  STRUCT(
    'C001',
    'John Doe',
    'john.doe@email.com',
    'Premium'
  ),

  -- Shipping address STRUCT
  STRUCT(
    '123 Main St',
    'New York',
    'NY',
    '10001',
    'USA'
  ),

  -- Line items ARRAY
  [
    STRUCT(1, 'SKU001', 'iPhone 15 Pro', 1, 1199.00, 0.00, 1199.00),
    STRUCT(2, 'SKU003', 'AirPods Pro', 1, 249.00, 0.00, 249.00)
  ],

  1448.00,  -- subtotal
  115.84,   -- tax
  0.00,     -- shipping
  1563.84,  -- total

  TIMESTAMP '2024-01-15 10:30:00',
  TIMESTAMP '2024-01-15 10:30:00'
),
(
  'ORD-002',
  DATE '2024-01-16',
  'SHIPPED',

  STRUCT('C002', 'Jane Smith', 'jane.smith@email.com', 'Standard'),
  STRUCT('456 Oak Ave', 'Los Angeles', 'CA', '90001', 'USA'),

  [
    STRUCT(1, 'SKU002', 'MacBook Air M3', 1, 1299.00, 129.90, 1169.10),
    STRUCT(2, 'SKU004', 'Basic T-Shirt', 3, 19.99, 0.00, 59.97)
  ],

  1229.07,
  98.33,
  9.99,
  1337.39,

  TIMESTAMP '2024-01-16 14:22:00',
  TIMESTAMP '2024-01-17 08:15:00'
);


-- =============================================================================
-- STEP 3: Query Nested Fields
-- =============================================================================

-- Access STRUCT fields with dot notation
SELECT
  order_id,
  customer.name AS customer_name,
  customer.segment,
  shipping_address.city,
  total_amount
FROM `YOUR_PROJECT.YOUR_DATASET.orders_nested`;


-- UNNEST arrays to expand into rows
SELECT
  o.order_id,
  o.customer.name,
  li.product_name,
  li.quantity,
  li.line_total
FROM `YOUR_PROJECT.YOUR_DATASET.orders_nested` o,
UNNEST(o.line_items) AS li;


-- Aggregate within arrays (without UNNEST)
SELECT
  order_id,
  customer.name,
  ARRAY_LENGTH(line_items) AS item_count,
  (SELECT SUM(li.quantity) FROM UNNEST(line_items) AS li) AS total_units
FROM `YOUR_PROJECT.YOUR_DATASET.orders_nested`;


-- Filter based on array contents
SELECT
  order_id,
  customer.name,
  total_amount
FROM `YOUR_PROJECT.YOUR_DATASET.orders_nested`
WHERE EXISTS (
  SELECT 1 FROM UNNEST(line_items) AS li
  WHERE li.product_id = 'SKU001'
);


-- =============================================================================
-- STEP 4: Comparison - Nested vs Normalized
-- =============================================================================

-- NORMALIZED approach: Two tables, requires JOIN
/*
-- orders table
SELECT order_id, customer_id, total_amount FROM orders;

-- order_items table
SELECT order_id, product_id, quantity, price FROM order_items;

-- Query with JOIN
SELECT o.order_id, oi.product_name, oi.quantity
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id;
*/

-- NESTED approach: Single table, no JOIN
SELECT
  order_id,
  li.product_name,
  li.quantity
FROM `YOUR_PROJECT.YOUR_DATASET.orders_nested`,
UNNEST(line_items) AS li;

-- Performance benefits:
-- - No JOIN overhead
-- - Data locality (items stored with their order)
-- - Single table scan


-- =============================================================================
-- STEP 5: Working with Arrays
-- =============================================================================

-- Create an array from query results
SELECT
  customer.customer_id,
  ARRAY_AGG(order_id ORDER BY order_date) AS order_history
FROM `YOUR_PROJECT.YOUR_DATASET.orders_nested`
GROUP BY customer.customer_id;


-- Array functions
SELECT
  order_id,

  -- Length
  ARRAY_LENGTH(line_items) AS num_items,

  -- Access by index (0-based)
  line_items[OFFSET(0)].product_name AS first_item,

  -- SAFE access (returns NULL if out of bounds)
  line_items[SAFE_OFFSET(10)].product_name AS tenth_item,

  -- Check if array contains a value
  EXISTS(
    SELECT 1 FROM UNNEST(line_items) li WHERE li.product_id = 'SKU001'
  ) AS has_iphone

FROM `YOUR_PROJECT.YOUR_DATASET.orders_nested`;


-- Flatten array with CROSS JOIN UNNEST (explicit syntax)
SELECT
  o.order_id,
  o.order_date,
  li.line_number,
  li.product_name,
  li.line_total
FROM `YOUR_PROJECT.YOUR_DATASET.orders_nested` o
CROSS JOIN UNNEST(o.line_items) AS li;


-- LEFT JOIN UNNEST (preserves orders with no items)
SELECT
  o.order_id,
  li.product_name
FROM `YOUR_PROJECT.YOUR_DATASET.orders_nested` o
LEFT JOIN UNNEST(o.line_items) AS li;


-- =============================================================================
-- STEP 6: Update Nested Data
-- =============================================================================

-- Update a STRUCT field (simple)
UPDATE `YOUR_PROJECT.YOUR_DATASET.orders_nested`
SET customer = STRUCT(
  customer.customer_id,
  'John D. Doe',  -- Updated name
  customer.email,
  customer.segment
)
WHERE order_id = 'ORD-001';


-- Updating arrays is more complex - typically replace entire array
UPDATE `YOUR_PROJECT.YOUR_DATASET.orders_nested`
SET line_items = (
  SELECT ARRAY_AGG(
    IF(li.line_number = 1,
       STRUCT(li.line_number, li.product_id, li.product_name, li.quantity, li.unit_price, 50.00, li.line_total - 50.00),
       li
    )
  )
  FROM UNNEST(line_items) AS li
)
WHERE order_id = 'ORD-001';


-- =============================================================================
-- STEP 7: When to Use Nested vs Normalized
-- =============================================================================

/*
USE NESTED WHEN:
✓ Parent-child relationship with bounded children
✓ Data is typically read together
✓ Children are rarely queried independently
✓ Low update frequency
✓ Natural hierarchical structure (order→items, post→comments)

Examples: Order + line items, User + addresses, Product + reviews

USE NORMALIZED WHEN:
✓ Many-to-many relationships
✓ Children frequently updated independently
✓ Children queried without parent context
✓ Children shared across parents
✓ High cardinality relationships

Examples: Orders + Products (M:N), Users + Roles (M:N)
*/


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt:
--
-- "Convert our normalized fact_order_lines + dim tables into a
--  denormalized structure with nested customer, product, and line items.
--  Show the schema and a migration query."
