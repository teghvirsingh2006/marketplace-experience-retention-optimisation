-- Olist retrospective marketplace analysis | PostgreSQL 14+
-- Replace the placeholder paths below. Run in psql from the project folder.
CREATE SCHEMA IF NOT EXISTS olist;
SET search_path TO olist, public;

CREATE TABLE IF NOT EXISTS customers (customer_id text PRIMARY KEY, customer_unique_id text, customer_zip_code_prefix text, customer_city text, customer_state text);
CREATE TABLE IF NOT EXISTS orders (order_id text PRIMARY KEY, customer_id text, order_status text, order_purchase_timestamp timestamp, order_approved_at timestamp, order_delivered_carrier_date timestamp, order_delivered_customer_date timestamp, order_estimated_delivery_date timestamp);
CREATE TABLE IF NOT EXISTS order_items (order_id text, order_item_id int, product_id text, seller_id text, shipping_limit_date timestamp, price numeric(12,2), freight_value numeric(12,2));
CREATE TABLE IF NOT EXISTS order_payments (order_id text, payment_sequential int, payment_type text, payment_installments int, payment_value numeric(12,2));
CREATE TABLE IF NOT EXISTS order_reviews (review_id text, order_id text, review_score int, review_comment_title text, review_comment_message text, review_creation_date timestamp, review_answer_timestamp timestamp);
CREATE TABLE IF NOT EXISTS products (product_id text PRIMARY KEY, product_category_name text, product_name_length int, product_description_length int, product_photos_qty int, product_weight_g numeric, product_length_cm numeric, product_height_cm numeric, product_width_cm numeric);
CREATE TABLE IF NOT EXISTS sellers (seller_id text PRIMARY KEY, seller_zip_code_prefix text, seller_city text, seller_state text);
CREATE TABLE IF NOT EXISTS category_translation (product_category_name text, product_category_name_english text);

-- Uncomment and update absolute file paths. CSV headers must be present.
-- \copy customers FROM 'C:/path/data/olist_customers_dataset.csv' CSV HEADER;
-- \copy orders FROM 'C:/path/data/olist_orders_dataset.csv' CSV HEADER;
-- \copy order_items FROM 'C:/path/data/olist_order_items_dataset.csv' CSV HEADER;
-- \copy order_payments FROM 'C:/path/data/olist_order_payments_dataset.csv' CSV HEADER;
-- \copy order_reviews FROM 'C:/path/data/olist_order_reviews_dataset.csv' CSV HEADER;
-- \copy products FROM 'C:/path/data/olist_products_dataset.csv' CSV HEADER;
-- \copy sellers FROM 'C:/path/data/olist_sellers_dataset.csv' CSV HEADER;
-- \copy category_translation FROM 'C:/path/data/product_category_name_translation.csv' CSV HEADER;

-- One row per order with item, review and customer dimensions aggregated independently.
CREATE OR REPLACE VIEW order_facts AS
WITH item AS (
 SELECT order_id, SUM(price) AS item_revenue_brl, SUM(freight_value) AS freight_brl, COUNT(*) AS item_count
 FROM order_items GROUP BY order_id
), review AS (
 SELECT order_id, AVG(review_score)::numeric(4,2) AS review_score, COUNT(*) AS review_count
 FROM order_reviews GROUP BY order_id
)
SELECT o.order_id, c.customer_unique_id, c.customer_state, o.order_status,
       o.order_purchase_timestamp, o.order_delivered_customer_date, o.order_estimated_delivery_date,
       EXTRACT(EPOCH FROM (o.order_delivered_customer_date-o.order_estimated_delivery_date))/86400.0 AS delay_days,
       (o.order_delivered_customer_date > o.order_estimated_delivery_date) AS is_late,
       COALESCE(i.item_revenue_brl,0) AS item_revenue_brl, COALESCE(i.freight_brl,0) AS freight_brl,
       i.item_count, r.review_score, r.review_count
FROM orders o JOIN customers c USING (customer_id)
LEFT JOIN item i USING (order_id) LEFT JOIN review r USING (order_id);

-- Module 1: returning customers, time to second purchase, order-level customer metrics.
WITH ordered AS (
 SELECT customer_unique_id, order_id, order_purchase_timestamp,
        ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp, order_id) AS purchase_number,
        LAG(order_purchase_timestamp) OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp, order_id) AS prior_purchase
 FROM order_facts WHERE order_status='delivered' AND order_delivered_customer_date IS NOT NULL
), customers AS (
 SELECT customer_unique_id, COUNT(*) AS delivered_orders,
        MIN(order_purchase_timestamp) AS first_purchase, MAX(order_purchase_timestamp) AS last_purchase,
        SUM(CASE WHEN purchase_number=2 THEN EXTRACT(EPOCH FROM (order_purchase_timestamp-prior_purchase))/86400 END) AS days_to_second_purchase
 FROM ordered GROUP BY customer_unique_id
)
SELECT COUNT(*) AS unique_customers,
       COUNT(*) FILTER (WHERE delivered_orders>1) AS repeat_customers,
       ROUND(100.0*COUNT(*) FILTER (WHERE delivered_orders>1)/NULLIF(COUNT(*),0),2) AS ever_repeat_rate_pct,
       ROUND(AVG(days_to_second_purchase) FILTER (WHERE delivered_orders>1),1) AS mean_days_to_second_purchase
FROM customers;

-- Cohort by first delivered-order month; ever-repeat is descriptive, not fixed-horizon retention.
WITH customer_first AS (
 SELECT customer_unique_id, DATE_TRUNC('month',MIN(order_purchase_timestamp))::date AS cohort_month,
        COUNT(*) AS delivered_orders
 FROM order_facts WHERE order_status='delivered' GROUP BY customer_unique_id
)
SELECT cohort_month, COUNT(*) AS customers,
       COUNT(*) FILTER (WHERE delivered_orders>1) AS ever_repeated,
       ROUND(100.0*COUNT(*) FILTER (WHERE delivered_orders>1)/NULLIF(COUNT(*),0),2) AS ever_repeat_rate_pct
FROM customer_first GROUP BY cohort_month ORDER BY cohort_month;

-- RFM snapshot: snapshot date is last available purchase date, not today's date.
WITH c AS (
 SELECT customer_unique_id, MAX(order_purchase_timestamp) AS last_purchase,
        COUNT(*) AS frequency, SUM(item_revenue_brl) AS monetary_brl
 FROM order_facts WHERE order_status='delivered' GROUP BY customer_unique_id
), snap AS (SELECT MAX(order_purchase_timestamp) AS as_of FROM order_facts)
SELECT c.customer_unique_id, (snap.as_of::date-c.last_purchase::date) AS recency_days,
       c.frequency, ROUND(c.monetary_brl,2) AS monetary_brl,
       NTILE(5) OVER (ORDER BY c.last_purchase DESC) AS recency_quintile,
       NTILE(5) OVER (ORDER BY c.frequency) AS frequency_quintile,
       NTILE(5) OVER (ORDER BY c.monetary_brl) AS monetary_quintile
FROM c CROSS JOIN snap;

-- Module 2: delivery by state; apply a minimum order threshold before acting.
SELECT customer_state, COUNT(*) AS delivered_orders,
       COUNT(*) FILTER (WHERE is_late) AS late_orders,
       ROUND(100.0*COUNT(*) FILTER (WHERE is_late)/NULLIF(COUNT(*),0),2) AS late_rate_pct,
       ROUND(AVG(delay_days)::numeric,2) AS mean_delay_days
FROM order_facts
WHERE order_status='delivered' AND order_delivered_customer_date IS NOT NULL AND order_estimated_delivery_date IS NOT NULL
GROUP BY customer_state ORDER BY late_rate_pct DESC;

-- Seller result is item-weighted: each seller item inherits its order's delivery result.
SELECT i.seller_id, COUNT(DISTINCT f.order_id) AS delivered_orders,
       COUNT(*) AS delivered_items, COUNT(*) FILTER (WHERE f.is_late) AS late_items,
       ROUND(100.0*COUNT(*) FILTER (WHERE f.is_late)/NULLIF(COUNT(*),0),2) AS late_item_rate_pct
FROM order_facts f JOIN order_items i USING(order_id)
WHERE f.order_status='delivered' AND f.is_late IS NOT NULL
GROUP BY i.seller_id HAVING COUNT(DISTINCT f.order_id)>=20
ORDER BY late_item_rate_pct DESC;

-- Review association by delivery result; descriptive, not causal.
SELECT CASE WHEN is_late THEN 'Late' ELSE 'On time' END AS delivery_result,
       COUNT(*) AS reviewed_orders, ROUND(AVG(review_score),2) AS mean_review,
       ROUND(100.0*COUNT(*) FILTER(WHERE review_score<=2)/NULLIF(COUNT(*),0),2) AS low_rating_share_pct
FROM order_facts WHERE order_status='delivered' AND review_score IS NOT NULL AND is_late IS NOT NULL
GROUP BY 1 ORDER BY 1;

-- Module 3: ratings by translated category. Aggregate review to order grain first to avoid item/review multiplication.
WITH order_review AS (SELECT order_id, AVG(review_score) AS score FROM order_reviews GROUP BY order_id)
SELECT COALESCE(t.product_category_name_english,p.product_category_name,'Unknown') AS category,
       COUNT(DISTINCT i.order_id) AS orders, SUM(i.price) AS item_revenue_brl,
       AVG(r.score)::numeric(4,2) AS average_review
FROM order_items i JOIN products p USING(product_id)
LEFT JOIN category_translation t USING(product_category_name)
LEFT JOIN order_review r USING(order_id)
GROUP BY 1 ORDER BY average_review ASC;

-- Module 4: category revenue, AOV, freight and payments.
SELECT COALESCE(t.product_category_name_english,p.product_category_name,'Unknown') AS category,
       COUNT(DISTINCT i.order_id) AS orders, SUM(i.price) AS item_revenue_brl,
       SUM(i.freight_value) AS freight_brl, AVG(i.price) AS average_item_price
FROM order_items i JOIN products p USING(product_id)
LEFT JOIN category_translation t USING(product_category_name)
GROUP BY 1 ORDER BY item_revenue_brl DESC;
SELECT payment_type, COUNT(*) AS payment_rows, SUM(payment_value) AS payment_value_brl
FROM order_payments GROUP BY payment_type ORDER BY payment_value_brl DESC;

-- Module 5 and 6: use excel/rice_prioritisation.csv; its scores are PM assumptions.
-- Do not present them as empirical data. Module 6 success criteria and roadmap are in docs/PRD_and_roadmap.md.


-- Fixed 90-day second-purchase rate with right-censoring handled explicitly.
WITH purchases AS (
 SELECT customer_unique_id, order_purchase_timestamp,
        ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp, order_id) AS rn
 FROM order_facts WHERE order_status='delivered'
), first_second AS (
 SELECT customer_unique_id,
        MIN(order_purchase_timestamp) FILTER(WHERE rn=1) AS first_purchase,
        MIN(order_purchase_timestamp) FILTER(WHERE rn=2) AS second_purchase
 FROM purchases GROUP BY customer_unique_id
), latest AS (SELECT MAX(order_purchase_timestamp) AS last_observed_purchase FROM order_facts WHERE order_status='delivered')
SELECT DATE_TRUNC('month',f.first_purchase)::date AS cohort_month,
       COUNT(*) FILTER(WHERE f.first_purchase + INTERVAL '90 days' <= latest.last_observed_purchase) AS mature_90d_customers,
       COUNT(*) FILTER(WHERE f.first_purchase + INTERVAL '90 days' <= latest.last_observed_purchase
                        AND f.second_purchase <= f.first_purchase + INTERVAL '90 days') AS retained_90d,
       ROUND(100.0*COUNT(*) FILTER(WHERE f.first_purchase + INTERVAL '90 days' <= latest.last_observed_purchase
                        AND f.second_purchase <= f.first_purchase + INTERVAL '90 days')
             / NULLIF(COUNT(*) FILTER(WHERE f.first_purchase + INTERVAL '90 days' <= latest.last_observed_purchase),0),2) AS retention_90d_pct
FROM first_second f CROSS JOIN latest GROUP BY 1 ORDER BY 1;

