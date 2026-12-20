-- Importation des 9 fichiers CSV Olist

\set ON_ERROR_STOP on

BEGIN;

-- 1. Customers
\copy src.customers FROM 'data/olist_customers_dataset.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', ENCODING 'UTF8');

-- 2. Orders
\copy src.orders FROM 'data/olist_orders_dataset.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', ENCODING 'UTF8');

-- 3. Order items
\copy src.order_items FROM 'data/olist_order_items_dataset.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', ENCODING 'UTF8');

-- 4. Order payments
\copy src.order_payments FROM 'data/olist_order_payments_dataset.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', ENCODING 'UTF8');

-- 5. Order reviews
\copy src.order_reviews FROM 'data/olist_order_reviews_dataset.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', ENCODING 'UTF8');

-- 6. Products
\copy src.products FROM 'data/olist_products_dataset.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', ENCODING 'UTF8');

-- 7. Sellers
\copy src.sellers FROM 'data/olist_sellers_dataset.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', ENCODING 'UTF8');

-- 8. Category translation
\copy src.category_translation FROM 'data/product_category_name_translation.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', ENCODING 'UTF8');

-- 9. Geolocation
\copy src.geolocation FROM 'data/olist_geolocation_dataset.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', ENCODING 'UTF8');

COMMIT;