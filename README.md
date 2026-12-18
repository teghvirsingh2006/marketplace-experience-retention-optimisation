# Marketplace Experience & Retention Optimisation

A retrospective Associate Product Manager case study using the Brazilian E-Commerce Public Dataset by Olist. The source contains anonymised marketplace transactions from 2016–2018; it is historical, so this analysis supports hypotheses and prioritisation, not live operating decisions.

## What is included

- `data/`: computed, Power BI/Excel-ready tables from the public Olist data; source manifest.
- `sql/olist_analysis.sql`: PostgreSQL schema, import template, and queries for all six modules.
- `analysis.py`: reproducible pandas analysis and chart generation from the raw CSV tables.
- `powerbi/PowerBI_build_guide.md`: model relationships, DAX measures, pages, and build steps.
- `excel/rice_prioritisation.csv`: Excel-ready product prioritisation matrix with explicit assumptions.
- `docs/PRD_and_roadmap.md`: product problem, strategy, roadmap, experiments, and metrics.
- `wireframes/order_tracking.svg`: optional order tracking and proactive delay notification concept; import SVG into Figma.

## Tool-to-output map

| Tool | Purpose | Included output |
|---|---|---|
| PostgreSQL | Data storage and SQL analysis | Table schema and load template in `sql/olist_analysis.sql` |
| SQL | Business metrics and customer analysis | Retention, delivery, satisfaction, commercial and 90-day cohort queries |
| Python | Statistical analysis and visualisation | `analysis.py` produces the analysis tables and two charts |
| Pandas | Data cleaning and aggregation | Joins Olist entities safely at order/customer/category/seller grain |
| Power BI | Interactive dashboard | Ready-to-import data plus model, DAX and page guide; build the `.pbix` in Power BI Desktop |
| Excel | Product prioritisation matrix | `excel/rice_prioritisation.xlsx` and companion CSV |
| Notion | PRD and product documentation | `docs/PRD_and_roadmap.md`, ready to paste/import into a Notion page |
| Figma | Optional feature wireframes | `wireframes/order_tracking.svg`, import into Figma to edit |
## Main findings

| Finding | Result | Reading |
|---|---:|---|
| Delivered orders | 96,470 | Valid delivered records with purchase and delivery timestamps |
| Unique delivered customers | 93,350 | Identified by `customer_unique_id`, not order-level `customer_id` |
| Ever-repeat customer rate | 3.00% (2,801 customers) | More than one delivered order over all observed history |
| Mature 90-day repeat rate | 2.28% (1,716 / 75,385) | Second delivered order within 90 days, only among customers with at least 90 days of observation |
| Mean first-to-second purchase gap | 81.2 days | Among repeat customers only |
| Late delivery rate | 8.11% (7,826 orders) | Delivered after the estimated date |
| Average estimate variance | −11.18 days | Actual minus estimate across delivered orders; negative means orders were early on average, despite the late tail |
| Mean review, on-time vs late | 4.29 vs 2.57 stars | Descriptive association, not a causal estimate |
| Mean item-price AOV | R$137.04 | Per delivered order, item prices only; freight excluded |

The worst state late rates in the available delivered sample are Alagoas (AL, 23.93%, n=397), Maranhão (MA, 19.67%, n=717), Piauí (PI, 15.97%, n=476), Ceará (CE, 15.32%, n=1,279), and Sergipe (SE, 15.22%, n=335). Use minimum-volume thresholds before operational escalation.

Among low-score written comments, heuristic Portuguese keyword tags most often matched product condition/quality (6,165 tags) and delivery/late arrival (3,695). Tags are multi-label and need human review. Higher-revenue categories with average ratings below 4 include bed/bath/table (9,417 orders, R$1.04m, 3.90 stars), computers/accessories (6,689, R$0.91m, 3.93) and furniture/decor (6,449, R$0.73m, 3.91). These are investigation leads, not proven causes.

The output tables are the source for the figures above. `seller_performance.csv` includes sellers with at least 20 delivered orders; its late metric is the share of delivered seller items associated with a late order, so seller mix and multi-item orders matter.

## Six modules

1. Customer retention: repeat rate, time to second purchase, cohorts, and RFM.
2. Delivery experience: actual vs estimate, state and seller variation, and review association.
3. Satisfaction: review distribution, category ratings, and negative-comment themes to validate qualitatively.
4. Product/commercial: category revenue, order value, freight, payment mix, and regional demand.
5. Prioritisation: provisional RICE scores with reach, impact, confidence, effort rationales.
6. Roadmap and measurement: MVP, experiments, guardrails, and decision criteria.

## Reproduce

1. Download the eight Olist CSVs listed in `data/source_manifest.csv` from the official [Kaggle dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) or the [classroom mirror](https://github.com/labzinho/dataset-olist). Respect the dataset's CC BY-NC-SA 4.0 terms; use for non-commercial educational/research work and retain attribution/share-alike on redistributed derivatives.
2. Place extracted files under `data/raw/`, preserving their canonical filenames.
3. Install Python 3 with `pandas` and `matplotlib`; run `python analysis.py --input data/raw --output data/rebuilt`.
4. For PostgreSQL, run `sql/olist_analysis.sql` after updating the `\copy` paths in its import section.
5. Open the CSV outputs in Excel or import them into Power BI following `powerbi/PowerBI_build_guide.md`.

## Important limitations

- Historical coverage ends in 2018; no current operational claim is made.
- Repeat rate is observed over the full available history. Customers acquired near the end have less time to return.
- Customer location is the delivery/customer state; it does not identify a carrier or exact route.
- Reviews are optional and the dataset lacks support tickets, notification logs, margin, refunds, and experiments. Review text alone cannot establish complaint-resolution failures.
- The RICE scores are reasoned PM estimates, not measured facts. Re-score with engineering sizing, addressable reach, and pilot evidence before roadmap commitment.
- Analysis excludes non-delivered orders from customer repeat and delivery-duration KPIs. Revenue summaries use item price and are not net revenue or profit.

## Attribution

Source: Olist, *Brazilian E-Commerce Public Dataset by Olist*, published on Kaggle. A classroom mirror documents the source tables, relationship keys and CC BY-NC-SA 4.0 terms at https://github.com/labzinho/dataset-olist.





## Included dataset

The original nine Olist source tables are included in compressed form under `dataset/` with the source license and attribution. Extract the `.csv.gz` files into `data/raw/` to run `analysis.py`. The dataset is published for non-commercial education/research under CC BY-NC-SA 4.0; see `dataset/LICENSE`.


