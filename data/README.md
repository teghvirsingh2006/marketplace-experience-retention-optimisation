# Data and source notes

`data/` holds aggregate outputs derived from the Olist public dataset. The raw transaction CSVs are not duplicated here; download them from the official Kaggle page or documented classroom mirror and retain the source license/attribution.

- `customer_rfm.csv`: one delivered-customer row, with recency measured from last available purchase in the dataset; segments are descriptive thresholds.
- `cohort_retention.csv`: first purchase-month cohort with fixed 90-day repeat rate for cohorts with enough observation time, plus ever-repeat count.
- `delivery_by_state.csv`: delivered-order state aggregates.
- `seller_performance.csv`: sellers with at least 20 delivered orders; late-item rate uses delivered item rows.
- `category_performance.csv`: translated category where translation exists; item revenue and item-level freight; review averages are associated order-level score means.
- `rating_distribution.csv`: all review order averages rounded to the nearest whole star for display.
- `payment_mix.csv`: payment transaction rows and total payment value.
- `kpi_summary.csv`: top-level descriptive metrics.
- `rice_prioritisation.csv`: assumed ordinal scores, not observed data.

- `review_themes.csv`: exploratory multi-label Portuguese keyword tagging of low-score review comments; validate through human coding before using as a finding.


