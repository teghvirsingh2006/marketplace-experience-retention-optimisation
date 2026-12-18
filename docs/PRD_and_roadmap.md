# Product brief and roadmap

## Product question
How might the marketplace reduce avoidable delivery uncertainty and improve customer experience in a way that supports repeat purchasing?

## Evidence-based problem framing
In the 2016–2018 retrospective, 8.11% of delivered orders arrived after the original estimate (7,826 of 96,470). Late orders averaged 2.57 stars versus 4.29 for on-time orders. The gap is large enough to prioritise a focused delivery experience test, but it does not prove that changing messages or estimates will cause higher satisfaction or repeat purchase. Only 3.00% of customers with delivered orders placed more than one delivered order during the observed window; this is an ever-repeat statistic, not a comparable fixed-horizon retention metric.

The overall mean delivery variance was −11.18 days (actual minus estimate), so the system was early on average while still leaving a meaningful late tail. This points to calibration and uncertainty management by segment, rather than simply adding days to every promise.

## Product strategy
Start with transparency and exception handling for orders at credible risk of missing the promise. In parallel, identify the regional/seller causes with enough sample volume to fix operationally. Defer broad loyalty recommendations until category purchase cycles and fixed-window retention are understood.

## Proposed MVP: delivery exception experience

- Detect an order as at-risk when current fulfillment signals indicate a high chance of missing the promised date; the historic public dataset has no live event stream, so it cannot define this trigger.
- Show the current estimate, its last-updated timestamp, and a plain-language delay state in order tracking.
- Send one proactive notification when the estimate changes materially; offer an obvious route to help.
- Give operations a queue of at-risk orders with region, seller, order age, and promised-date variance.
- Do not expose an unvalidated seller score publicly. Use minimum volume and review before intervention.

## RICE prioritisation
The attached matrix uses 1–5 ordinal PM estimates. Formula: Reach × Impact × Confidence ÷ Effort. Scores are provisional and deliberately labelled as estimates. Reach means relative share of eligible orders/customers, not raw audience counts. Impact is expected customer/business effect if successful. Confidence reflects evidence strength. Effort is relative team effort, where higher means more effort. Replace the estimates with research, engineering sizing and pilot data before commitment.

Current order from provisional scores:

1. Proactive delay notifications — 24 (pilot first; simplest reversible test).
2. More accurate delivery estimates — 12 (data and operational dependency; backtest first).
3. Seller performance dashboard — 9 (seller pilot; use minimum delivered volume).
4. Complaint resolution improvements — 8 (requires support-ticket evidence absent from this dataset).
5. Personalised reorder recommendations — 3 (defer until category eligibility and incremental lift are proven).

A higher RICE score does not imply a measured business fact. The notification pilot should only proceed if a reliable risk trigger and communication consent exist.

## Roadmap

### Phase 0 — Validate (1–2 weeks)
- Rebuild fixed 30/60/90-day customer cohorts with censoring rules.
- Inspect negative review comments, code themes with a second reviewer, and join support/contact data if available.
- Backtest delivery error by state, seller, category, order value and season; add minimum samples and confidence intervals.
- Confirm data freshness, consent, notification eligibility, and engineering effort.

### Phase 1 — Instrument and prototype (2–3 weeks)
- Define at-risk trigger using operational event data, not only historic delivery outcome.
- Prototype order tracking state, updated promise, notification copy, and help pathway.
- Add event instrumentation for message eligibility, sent/delivered/opened, estimate changes, contact, refund/cancel, review and subsequent purchase.

### Phase 2 — Controlled pilot (3–6 weeks)
- Randomise eligible orders to proactive message vs current experience, stratified by region and seller volume.
- Primary metric: customer support contacts about delivery per 1,000 eligible orders (or post-delivery delivery CSAT if reliable).
- Secondary metrics: on-time-to-updated-promise, delivery-related negative review share, notification opt-out, cancellation/refund, repeat purchase at fixed horizon.
- Guardrails: message failure, complaint rate, opt-out, inaccurate promise changes, seller escalations.

### Phase 3 — Scale or revise
Scale only if the experiment improves the primary metric without worsening trust or operational guardrails. Use region/seller diagnosis to choose operational interventions. Test recommendations separately in categories with plausible replenishment cycles.

## Measurement plan

| Type | Metric | Definition |
|---|---|---|
| North star | Successful repeat-customer rate | Share of eligible acquired customers with a second delivered order inside a predeclared 90-day window; report mature cohorts only |
| Experience | Delivery-related contact rate | Support contacts tagged delivery per 1,000 delivered/eligible orders |
| Experience | Post-delivery rating | Mean review score plus 1–2 star share; report review response rate |
| Delivery | On-time-to-promise | Delivered by latest customer-visible promise / delivered orders with complete dates |
| Trust guardrail | Promise-change rate | Orders whose promised date was changed after checkout / eligible orders |
| Trust guardrail | Opt-out / complaint rate | Notification opt-outs and delivery-message complaints per eligible recipients |
| Commercial | Repeat contribution margin | Incremental margin from repeat behavior, net of incentives, cancellations and refunds |

## Risks and open questions
- The historical dataset does not include carrier scans, support tickets, notification delivery, refunds, or costs. Obtain these before defining triggers or claiming causal impact.
- State rates can be unstable in low-volume states. Use confidence intervals and a pre-agreed minimum sample.
- Informational updates may reduce uncertainty but cannot make a late order arrive faster; pair messaging with operational escalation where possible.
- Repeat-purchase behavior is category-dependent. Do not treat every one-time buyer as a retention failure.
