# Power BI report build guide

## Import
Use Get Data → Text/CSV and import `kpi_summary.csv`, `customer_rfm.csv`, `rfm_segments.csv`, `cohort_retention.csv`, `delivery_by_state.csv`, `seller_performance.csv`, `category_performance.csv`, `payment_mix.csv`, and `rating_distribution.csv` from `data/`. Treat IDs as text; date fields as Date; currency as decimal BRL. For an interactive report with slicers, import the raw Olist tables too and build the model below.

## Model
- `Orders` (one row/order) joins `Customers` (many orders per customer) by `customer_id`.
- `Orders` joins `Order Items`, `Payments`, and `Reviews` by `order_id` (each is one-to-many; do not join these raw fact tables together before aggregating or order values will multiply).
- `Order Items` joins `Products` by `product_id`, `Sellers` by `seller_id`.
- `Products` joins category translation by `product_category_name`.
- Use a date table related to `Orders[order_purchase_timestamp]`.
- Use `Customers[customer_unique_id]` for all distinct/returning customer measures.
- For revenue visuals, aggregate item facts by order/category first. For review visuals, aggregate review score by order before joining to item/category.

## Core DAX measures
```DAX
Delivered Orders = CALCULATE(DISTINCTCOUNT(Orders[order_id]), Orders[order_status] = "delivered")
Delivered Customers = CALCULATE(DISTINCTCOUNT(Customers[customer_unique_id]), Orders[order_status] = "delivered")
Repeat Customers =
VAR CustomerOrders = ADDCOLUMNS(VALUES(Customers[customer_unique_id]), "OrderCount", CALCULATE(DISTINCTCOUNT(Orders[order_id]), Orders[order_status] = "delivered"))
RETURN COUNTROWS(FILTER(CustomerOrders, [OrderCount] > 1))
Ever Repeat Rate = DIVIDE([Repeat Customers], [Delivered Customers])
Late Delivered Orders = CALCULATE(DISTINCTCOUNT(Orders[order_id]), Orders[order_status] = "delivered", Orders[order_delivered_customer_date] > Orders[order_estimated_delivery_date])
Late Delivery Rate = DIVIDE([Late Delivered Orders], [Delivered Orders])
Item Revenue BRL = SUM('Order Items'[price])
Freight BRL = SUM('Order Items'[freight_value])
Average Review = AVERAGE(Reviews[review_score])
```

For repeat-customer RFM, time-to-second purchase, mature 90-day cohorts and on-time/late review comparison, use the precomputed extracts or a dedicated order-level aggregate table. Do not label the lifetime repeat rate as a fixed-window retention KPI.

## Pages
1. **Executive overview** — KPI cards: delivered orders, ever-repeat rate, late rate, average review; monthly trend, category revenue and low-rating/high-volume scatter.
2. **Retention** — cohort table, first-to-second purchase distribution, RFM segment size/revenue, state slicer. Add an explicit lifetime-window caveat.
3. **Delivery** — late-rate bar by state with order-count labels, seller table filtered to ≥20 delivered orders, actual-vs-estimated variance distribution, review comparison.
4. **Satisfaction and commercial** — review distribution; category revenue vs average rating; payment mix; freight share. Show review counts.
5. **Prioritisation** — RICE matrix with score plus evidence/rationale and a banner that scores are provisional assumptions.

## Interpretation and design
- Add slicers for purchase month, customer state, category and seller where grain allows.
- Show sample sizes, particularly for seller/state ratings.
- Use an accessible palette: dark navy for base, teal for on-time/positive, amber for caution, red for late/low scores; don't use color alone to encode status.
- Don't combine state-level delivery and category review without clear grain/relationships.

The report should show both the all-history ever-repeat rate and a mature fixed 90-day second-purchase rate. The latter denominator includes only customers with at least 90 days of observation after first delivered purchase. Do not substitute the full-history metric for a fixed horizon.

