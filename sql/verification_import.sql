-- Vérification du nombre de lignes importées

SELECT 'customers' AS table_name, COUNT(*) AS nb_lignes
FROM src.customers
UNION ALL
SELECT 'orders', COUNT(*) FROM src.orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM src.order_items
UNION ALL
SELECT 'order_payments', COUNT(*) FROM src.order_payments
UNION ALL
SELECT 'order_reviews', COUNT(*) FROM src.order_reviews
UNION ALL
SELECT 'products', COUNT(*) FROM src.products
UNION ALL
SELECT 'sellers', COUNT(*) FROM src.sellers
UNION ALL
SELECT 'category_translation', COUNT(*) FROM src.category_translation
UNION ALL
SELECT 'geolocation', COUNT(*) FROM src.geolocation;