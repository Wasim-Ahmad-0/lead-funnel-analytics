# Lead Funnel Stage & KPI Definitions

> **Dataset Notice:** This project uses a clearly labelled synthetic B2B lead dataset (`data/raw/leads_synthetic.csv`) engineered to mirror a real sales CRM funnel with realistic conversion drop-offs, channel quality gaps, and follow-up bottlenecks.

---

## 1. Funnel Stages & Definitions

| Stage # | Stage Name | Timestamp Column | Entry Criteria |
| :---: | :--- | :--- | :--- |
| 1 | **Lead Created** | `created_at` | Prospect enters the tracker via any marketing or outbound channel. |
| 2 | **Contacted** | `contacted_at` | Sales rep logs first meaningful outreach (call, email, or message). |
| 3 | **Qualified** | `qualified_at` | Lead passes BANT/fit check (budget, authority, need, timeline). |
| 4 | **Proposal Sent** | `proposal_at` | Formal quote or commercial proposal is delivered to the prospect. |
| 5 | **Closed Won** | `closed_at` (`status = 'Closed Won'`) | Contract signed and revenue booked (`deal_value`). |
| — | **Closed Lost** | `closed_at` (`status = 'Closed Lost'`) | Lead exits at any stage with a documented `lost_reason`. |

---

## 2. Core Business KPIs

| KPI Name | Formula | Business Purpose |
| :--- | :--- | :--- |
| **Total Leads** | `COUNT(DISTINCT lead_id)` | Measures top-of-funnel acquisition volume across channels and regions. |
| **Stage-to-Stage Conversion Rate (%)** | `(Leads Reaching Stage N / Leads Reaching Stage N-1) × 100` | Pinpoints exact handoff efficiency between consecutive sales stages. |
| **Overall Win Rate (%)** | `(Closed Won Leads / Total Leads) × 100` | Measures end-to-end funnel effectiveness from lead creation to revenue. |
| **Stage Drop-off Rate (%)** | `100% − Stage-to-Stage Conversion Rate (%)` | Highlights where the largest share of pipeline leaks out of the funnel. |
| **Lead Response Time (Hours)** | `AVG(contacted_at − created_at)` in hours | Tracks speed-to-lead SLA adherence (`<2 hrs`, `2–24 hrs`, `>24 hrs`). |
| **Average Time-to-Convert (Days)** | `AVG(closed_at − created_at)` for Closed Won deals | Measures full sales cycle length and identifies stage-level stalls. |
| **Cost per Lead (CPL)** | `SUM(marketing_cost) / Total Leads` | Evaluates top-of-funnel marketing efficiency by channel. |
| **Customer Acquisition Cost (CAC)** | `SUM(marketing_cost) / Closed Won Leads` | Measures true marketing spend required to acquire one paying customer. |
| **Pipeline Value / Revenue Won** | `SUM(deal_value)` (all active/won vs. `status = 'Closed Won'`) | Quantifies total revenue potential versus realized closed revenue. |
| **Marketing ROI (%)** | `((Revenue Won − SUM(marketing_cost)) / SUM(marketing_cost)) × 100` | Ranks channels by actual financial return rather than vanity lead volume. |