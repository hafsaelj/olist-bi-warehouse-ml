-- ==========================================
-- CONTROLES DE QUALITE DES DONNEES OLIST
-- ==========================================

-- ==========================================
-- Controle 1 : Dates de livraison manquantes
-- ==========================================

-- 1.1 Nombre et pourcentage des dates manquantes

SELECT
    COUNT(*) AS total_commandes,
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(order_delivered_customer_date::text), '') IS NULL
    ) AS dates_livraison_manquantes,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE NULLIF(TRIM(order_delivered_customer_date::text), '') IS NULL
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS pourcentage_manquant
FROM src.orders;


-- 1.2 Repartition des dates manquantes par statut

SELECT
    order_status,
    COUNT(*) AS total_commandes,
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(order_delivered_customer_date::text), '') IS NULL
    ) AS dates_manquantes
FROM src.orders
GROUP BY order_status
ORDER BY dates_manquantes DESC;

-- ==================================================
-- Contrôle 2 : Catégories de produits manquantes
-- ==================================================

-- Nombre et pourcentage de catégories manquantes

SELECT
    COUNT(*) AS total_produits,
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(product_category_name), '') IS NULL
    ) AS nb_categories_manquantes,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE NULLIF(TRIM(product_category_name), '') IS NULL
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS pourcentage_manquant
FROM src.products;


-- Identification des produits sans catégorie

SELECT
    product_id,
    product_category_name
FROM src.products
WHERE NULLIF(TRIM(product_category_name), '') IS NULL;

-- ==================================================
-- Contrôle 3 : Traductions de catégories manquantes
-- ==================================================

-- Nombre de catégories et de produits concernés

SELECT
    COUNT(DISTINCT p.product_category_name)
        AS nb_categories_sans_traduction,
    COUNT(*) AS nb_produits_concernes
FROM src.products p
WHERE NULLIF(TRIM(p.product_category_name), '') IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM src.category_translation t
    WHERE TRIM(t.product_category_name) =
          TRIM(p.product_category_name)
    AND NULLIF(
        TRIM(t.product_category_name_english), ''
    ) IS NOT NULL
);


-- Identification des catégories sans traduction

SELECT
    p.product_category_name,
    COUNT(*) AS nb_produits
FROM src.products p
WHERE NULLIF(TRIM(p.product_category_name), '') IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM src.category_translation t
    WHERE TRIM(t.product_category_name) =
          TRIM(p.product_category_name)
    AND NULLIF(
        TRIM(t.product_category_name_english), ''
    ) IS NOT NULL
)
GROUP BY p.product_category_name
ORDER BY nb_produits DESC;

-- ==================================================
-- Contrôle 4 : Plusieurs avis pour une même commande
-- ==================================================

-- Nombre de commandes possédant plusieurs avis

SELECT
    COUNT(*) AS nb_commandes_plusieurs_avis,
    COALESCE(SUM(nb_avis), 0) AS total_avis_concernes,
    COALESCE(SUM(nb_avis - 1), 0) AS nb_avis_supplementaires
FROM (
    SELECT
        order_id,
        COUNT(*) AS nb_avis
    FROM src.order_reviews
    WHERE NULLIF(TRIM(order_id), '') IS NOT NULL
    GROUP BY order_id
    HAVING COUNT(*) > 1
) AS avis_multiples;


-- Identification des commandes avec plusieurs avis

SELECT
    order_id,
    COUNT(*) AS nb_avis,
    COUNT(DISTINCT review_score) AS nb_notes_distinctes
FROM src.order_reviews
WHERE NULLIF(TRIM(order_id), '') IS NOT NULL
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY nb_avis DESC, order_id;

-- ==================================================
-- Contrôle 5 : Cohérence des montants et paiements
-- ==================================================

-- Nombre de commandes présentant un écart

WITH montants_articles AS (
    SELECT
        order_id,
        SUM(price::numeric + freight_value::numeric)
            AS montant_attendu
    FROM src.order_items
    GROUP BY order_id
),
montants_paiements AS (
    SELECT
        order_id,
        SUM(payment_value::numeric) AS montant_paye
    FROM src.order_payments
    GROUP BY order_id
)
SELECT
    COUNT(*) AS nb_commandes_comparees,
    COUNT(*) FILTER (
        WHERE ABS(montant_paye - montant_attendu) > 0.01
    ) AS nb_commandes_avec_ecart,
    ROUND(
        SUM(ABS(montant_paye - montant_attendu)), 2
    ) AS montant_total_ecarts
FROM montants_articles a
JOIN montants_paiements p
    ON a.order_id = p.order_id;

WITH montants_articles AS (
    SELECT
        order_id,
        SUM(price::numeric + freight_value::numeric)
            AS montant_attendu
    FROM src.order_items
    GROUP BY order_id
),
montants_paiements AS (
    SELECT
        order_id,
        SUM(payment_value::numeric) AS montant_paye
    FROM src.order_payments
    GROUP BY order_id
)
SELECT
    a.order_id,
    a.montant_attendu,
    p.montant_paye,
    ROUND(
        p.montant_paye - a.montant_attendu, 2
    ) AS ecart
FROM montants_articles a
JOIN montants_paiements p
    ON a.order_id = p.order_id
WHERE ABS(p.montant_paye - a.montant_attendu) > 0.01
ORDER BY ABS(p.montant_paye - a.montant_attendu) DESC;

-- ==================================================
-- Contrôle 6 : Détection des doublons complets
-- ==================================================

SELECT
    'customers' AS table_name,
    COUNT(*) AS total_lignes,
    COUNT(*) - COUNT(DISTINCT c) AS nb_doublons
FROM src.customers c

UNION ALL

SELECT
    'orders',
    COUNT(*),
    COUNT(*) - COUNT(DISTINCT o)
FROM src.orders o

UNION ALL

SELECT
    'order_items',
    COUNT(*),
    COUNT(*) - COUNT(DISTINCT i)
FROM src.order_items i

UNION ALL

SELECT
    'order_payments',
    COUNT(*),
    COUNT(*) - COUNT(DISTINCT p)
FROM src.order_payments p

UNION ALL

SELECT
    'order_reviews',
    COUNT(*),
    COUNT(*) - COUNT(DISTINCT r)
FROM src.order_reviews r

UNION ALL

SELECT
    'products',
    COUNT(*),
    COUNT(*) - COUNT(DISTINCT p)
FROM src.products p

UNION ALL

SELECT
    'sellers',
    COUNT(*),
    COUNT(*) - COUNT(DISTINCT s)
FROM src.sellers s

UNION ALL

SELECT
    'category_translation',
    COUNT(*),
    COUNT(*) - COUNT(DISTINCT t)
FROM src.category_translation t

UNION ALL

SELECT
    'geolocation',
    COUNT(*),
    COUNT(*) - COUNT(DISTINCT g)
FROM src.geolocation g

ORDER BY nb_doublons DESC;

-- Vérification de l'unicité des clés métier

SELECT
    'customers' AS table_name,
    COUNT(*) - COUNT(DISTINCT customer_id)
        AS nb_cles_dupliquees
FROM src.customers
WHERE customer_id IS NOT NULL

UNION ALL

SELECT
    'orders',
    COUNT(*) - COUNT(DISTINCT order_id)
FROM src.orders
WHERE order_id IS NOT NULL

UNION ALL

SELECT
    'order_items',
    COUNT(*) - COUNT(DISTINCT (order_id, order_item_id))
FROM src.order_items
WHERE order_id IS NOT NULL
  AND order_item_id IS NOT NULL

UNION ALL

SELECT
    'order_payments',
    COUNT(*) - COUNT(DISTINCT (order_id, payment_sequential))
FROM src.order_payments
WHERE order_id IS NOT NULL
  AND payment_sequential IS NOT NULL

UNION ALL

SELECT
    'products',
    COUNT(*) - COUNT(DISTINCT product_id)
FROM src.products
WHERE product_id IS NOT NULL

UNION ALL

SELECT
    'sellers',
    COUNT(*) - COUNT(DISTINCT seller_id)
FROM src.sellers
WHERE seller_id IS NOT NULL

UNION ALL

SELECT
    'category_translation',
    COUNT(*) - COUNT(DISTINCT product_category_name)
FROM src.category_translation
WHERE product_category_name IS NOT NULL

ORDER BY nb_cles_dupliquees DESC;

-- ==================================================
-- Contrôle 7 : Identifiants manquants
-- ==================================================

SELECT
    'customers' AS table_name,
    COUNT(*) AS total_lignes,
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(customer_id), '') IS NULL
           OR NULLIF(TRIM(customer_unique_id), '') IS NULL
    ) AS nb_identifiants_manquants
FROM src.customers

UNION ALL

SELECT
    'orders',
    COUNT(*),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(order_id), '') IS NULL
           OR NULLIF(TRIM(customer_id), '') IS NULL
    )
FROM src.orders

UNION ALL

SELECT
    'order_items',
    COUNT(*),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(order_id), '') IS NULL
           OR NULLIF(TRIM(order_item_id), '') IS NULL
           OR NULLIF(TRIM(product_id), '') IS NULL
           OR NULLIF(TRIM(seller_id), '') IS NULL
    )
FROM src.order_items

UNION ALL

SELECT
    'order_payments',
    COUNT(*),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(order_id), '') IS NULL
           OR NULLIF(TRIM(payment_sequential), '') IS NULL
    )
FROM src.order_payments

UNION ALL

SELECT
    'order_reviews',
    COUNT(*),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(review_id), '') IS NULL
           OR NULLIF(TRIM(order_id), '') IS NULL
    )
FROM src.order_reviews

UNION ALL

SELECT
    'products',
    COUNT(*),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(product_id), '') IS NULL
    )
FROM src.products

UNION ALL

SELECT
    'sellers',
    COUNT(*),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(seller_id), '') IS NULL
    )
FROM src.sellers

UNION ALL

SELECT
    'category_translation',
    COUNT(*),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(product_category_name), '') IS NULL
    )
FROM src.category_translation

UNION ALL

SELECT
    'geolocation',
    COUNT(*),
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(geolocation_zip_code_prefix), '') IS NULL
    )
FROM src.geolocation

ORDER BY nb_identifiants_manquants DESC;

-- ==================================================
-- Contrôle 8 : Références inexistantes entre les tables
-- ==================================================

-- Commandes avec un client inexistant

SELECT
    'orders -> customers' AS relation,
    COUNT(*) AS nb_references_inexistantes
FROM src.orders o
WHERE NOT EXISTS (
    SELECT 1
    FROM src.customers c
    WHERE c.customer_id = o.customer_id
)

UNION ALL

-- Articles avec une commande inexistante

SELECT
    'order_items -> orders',
    COUNT(*)
FROM src.order_items i
WHERE NOT EXISTS (
    SELECT 1
    FROM src.orders o
    WHERE o.order_id = i.order_id
)

UNION ALL

-- Articles avec un produit inexistant

SELECT
    'order_items -> products',
    COUNT(*)
FROM src.order_items i
WHERE NOT EXISTS (
    SELECT 1
    FROM src.products p
    WHERE p.product_id = i.product_id
)

UNION ALL

-- Articles avec un vendeur inexistant

SELECT
    'order_items -> sellers',
    COUNT(*)
FROM src.order_items i
WHERE NOT EXISTS (
    SELECT 1
    FROM src.sellers s
    WHERE s.seller_id = i.seller_id
)

UNION ALL

-- Paiements avec une commande inexistante

SELECT
    'order_payments -> orders',
    COUNT(*)
FROM src.order_payments p
WHERE NOT EXISTS (
    SELECT 1
    FROM src.orders o
    WHERE o.order_id = p.order_id
)

UNION ALL

-- Avis avec une commande inexistante

SELECT
    'order_reviews -> orders',
    COUNT(*)
FROM src.order_reviews r
WHERE NOT EXISTS (
    SELECT 1
    FROM src.orders o
    WHERE o.order_id = r.order_id
)

ORDER BY nb_references_inexistantes DESC;

-- ==================================================
-- Contrôle 9 : Prix et frais de port négatifs
-- ==================================================

-- Nombre de montants négatifs

SELECT
    COUNT(*) AS total_articles,
    COUNT(*) FILTER (
        WHERE price::numeric < 0
    ) AS nb_prix_negatifs,
    COUNT(*) FILTER (
        WHERE freight_value::numeric < 0
    ) AS nb_frais_port_negatifs,
    COUNT(*) FILTER (
        WHERE price::numeric < 0
           OR freight_value::numeric < 0
    ) AS nb_lignes_anormales
FROM src.order_items;


-- Identification des lignes concernées

SELECT
    order_id,
    order_item_id,
    product_id,
    price,
    freight_value
FROM src.order_items
WHERE price::numeric < 0
   OR freight_value::numeric < 0;

-- ==================================================
-- Contrôle 10 : Notes clients invalides
-- ==================================================

-- Nombre de notes manquantes et invalides

SELECT
    COUNT(*) AS total_avis,
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(review_score), '') IS NULL
    ) AS nb_notes_manquantes,
    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(review_score), '') IS NOT NULL
          AND TRIM(review_score) NOT IN ('1', '2', '3', '4', '5')
    ) AS nb_notes_invalides
FROM src.order_reviews;


-- Identification des avis concernés

SELECT
    review_id,
    order_id,
    review_score
FROM src.order_reviews
WHERE NULLIF(TRIM(review_score), '') IS NULL
   OR TRIM(review_score) NOT IN ('1', '2', '3', '4', '5');


-- Distribution des notes clients

SELECT
    review_score,
    COUNT(*) AS nb_avis,
    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (),
        2
    ) AS pourcentage
FROM src.order_reviews
GROUP BY review_score
ORDER BY review_score;

-- ==================================================
-- Contrôle 11 : Incohérences entre les dates
-- ==================================================

-- Nombre d'incohérences chronologiques

SELECT
    COUNT(*) AS total_commandes,

    COUNT(*) FILTER (
        WHERE order_approved_at::timestamp
            < order_purchase_timestamp::timestamp
    ) AS approbation_avant_achat,

    COUNT(*) FILTER (
        WHERE order_delivered_carrier_date::timestamp
            < order_purchase_timestamp::timestamp
    ) AS expedition_avant_achat,

    COUNT(*) FILTER (
        WHERE order_delivered_carrier_date::timestamp
            < order_approved_at::timestamp
    ) AS expedition_avant_approbation,

    COUNT(*) FILTER (
        WHERE order_delivered_customer_date::timestamp
            < order_purchase_timestamp::timestamp
    ) AS livraison_avant_achat,

    COUNT(*) FILTER (
        WHERE order_delivered_customer_date::timestamp
            < order_approved_at::timestamp
    ) AS livraison_avant_approbation,

    COUNT(*) FILTER (
        WHERE order_delivered_customer_date::timestamp
            < order_delivered_carrier_date::timestamp
    ) AS livraison_avant_expedition,

    COUNT(*) FILTER (
        WHERE order_estimated_delivery_date::date
            < order_purchase_timestamp::date
    ) AS date_estimee_avant_achat

FROM src.orders;

-- Identification des incohérences chronologiques

SELECT
    order_id,
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date
FROM src.orders

WHERE order_approved_at::timestamp
        < order_purchase_timestamp::timestamp

   OR order_delivered_carrier_date::timestamp
        < order_purchase_timestamp::timestamp

   OR order_delivered_carrier_date::timestamp
        < order_approved_at::timestamp

   OR order_delivered_customer_date::timestamp
        < order_purchase_timestamp::timestamp

   OR order_delivered_customer_date::timestamp
        < order_approved_at::timestamp

   OR order_delivered_customer_date::timestamp
        < order_delivered_carrier_date::timestamp

   OR order_estimated_delivery_date::date
        < order_purchase_timestamp::date;

-- Incohérences entre le statut et la livraison

SELECT
    order_id,
    order_status,
    order_purchase_timestamp,
    order_delivered_customer_date
FROM src.orders
WHERE (
    order_status = 'delivered'
    AND NULLIF(TRIM(order_delivered_customer_date), '') IS NULL
)
OR (
    order_status = 'canceled'
    AND NULLIF(TRIM(order_delivered_customer_date), '') IS NOT NULL
);

-- ==================================================
-- Contrôle 12 : Commandes sans articles
-- ==================================================

-- Nombre et pourcentage de commandes sans articles

SELECT
    COUNT(*) AS total_commandes,
    COUNT(*) FILTER (
        WHERE i.order_id IS NULL
    ) AS nb_commandes_sans_articles,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE i.order_id IS NULL
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS pourcentage_sans_articles
FROM src.orders o
LEFT JOIN (
    SELECT DISTINCT order_id
    FROM src.order_items
) i ON o.order_id = i.order_id;

-- Répartition des commandes sans articles par statut

SELECT
    o.order_status,
    COUNT(*) AS nb_commandes_sans_articles
FROM src.orders o
WHERE NOT EXISTS (
    SELECT 1
    FROM src.order_items i
    WHERE i.order_id = o.order_id
)
GROUP BY o.order_status
ORDER BY nb_commandes_sans_articles DESC;

-- Identification des commandes sans articles

SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp
FROM src.orders o
WHERE NOT EXISTS (
    SELECT 1
    FROM src.order_items i
    WHERE i.order_id = o.order_id
)
ORDER BY o.order_status, o.order_id;

-- ==================================================
-- Contrôles 13 : contrôles numériques complémentaires
-- ==================================================

-- A. Validité des montants des paiements

SELECT
    COUNT(*) AS total_paiements,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(payment_value), '') IS NULL
    ) AS montants_manquants,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(payment_value), '') IS NOT NULL
          AND NOT pg_input_is_valid(
              TRIM(payment_value), 'numeric'
          )
    ) AS montants_non_numeriques,

    COUNT(*) FILTER (
        WHERE CASE
            WHEN pg_input_is_valid(
                TRIM(payment_value), 'numeric'
            )
            THEN payment_value::numeric < 0
            ELSE FALSE
        END
    ) AS montants_negatifs

FROM src.order_payments;

-- B. Validité du nombre d'échéances

SELECT
    COUNT(*) AS total_paiements,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(payment_installments), '') IS NULL
    ) AS echeances_manquantes,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(payment_installments), '') IS NOT NULL
          AND NOT pg_input_is_valid(
              TRIM(payment_installments), 'integer'
          )
    ) AS echeances_invalides,

    COUNT(*) FILTER (
        WHERE CASE
            WHEN pg_input_is_valid(
                TRIM(payment_installments), 'integer'
            )
            THEN payment_installments::integer < 0
            ELSE FALSE
        END
    ) AS echeances_negatives

FROM src.order_payments;

-- C. Validité des numéros séquentiels des paiements

SELECT
    COUNT(*) AS total_paiements,

    COUNT(*) FILTER (
        WHERE CASE
            WHEN pg_input_is_valid(
                TRIM(payment_sequential), 'integer'
            )
            THEN payment_sequential::integer <= 0
            ELSE TRUE
        END
    ) AS numeros_paiement_invalides

FROM src.order_payments;

-- D. Validité des numéros d'articles

SELECT
    COUNT(*) AS total_articles,

    COUNT(*) FILTER (
        WHERE CASE
            WHEN pg_input_is_valid(
                TRIM(order_item_id), 'integer'
            )
            THEN order_item_id::integer <= 0
            ELSE TRUE
        END
    ) AS numeros_articles_invalides

FROM src.order_items;