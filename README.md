# B2B Lead Funnel, Source ROI & Sales Velocity Analytics (2025)

An end-to-end B2B pipeline analytics project built with **Python**, **PostgreSQL 18**, and **Power BI Desktop (DAX)**.

The project simulates a realistic CRM dataset containing intentional data-quality anomalies, audits and cleans it into reusable PostgreSQL views, quantifies funnel conversion bottlenecks and channel unit economics (CPL, CAC, Marketing ROI), and delivers an interactive 2-page executive dashboard.

> **Data Transparency Note:** All data is **synthetic** (`12,010` raw rows generated programmatically with Python `faker` for Jan–Dec 2025) and designed specifically to reflect real B2B CRM hygiene issues, channel quality trade-offs, response-time drop-off, and late-stage sales cycle friction.

---

## Executive Snapshot (FY 2025 — Cleaned Pipeline)

| KPI | Value |
| :--- | :---: |
| **Raw Records → Clean Leads** | `12,010` → **`11,965`** |
| **Closed Won Deals** | **`1,026`** *(480 Open, 10,459 Closed Lost)* |
| **Overall Lead-to-Win Rate** | **`8.58%`** |
| **Total Revenue Won** | **`$7,570,946.97`** *(`$7.57M`)* |
| **Average Won Deal Size** | **`$7,379.09`** |
| **Total Marketing Cost** | **`$359,490.77`** |
| **Blended CPL / CAC** | **`$30.05`** / **`$350.38`** |
| **Blended Marketing ROI** | **`2,006.0%`** |
| **Average Sales Cycle (Won)** | **`33.96 days`** *(median: `33.50 days`)* |

---

## Interactive Power BI Dashboard

Both Full HD (`1920 × 1080`) pages share synced **`Lead Source`** and **`Region`** dropdown slicers and run in **Import mode** so anyone can open the `.pbix` file without a local PostgreSQL server.

### Page 1 — Funnel Executive Overview
![Funnel Executive Overview](assets/dashboard_overview.png)
- **5-Stage Conversion Funnel** driven dynamically by a disconnected `Funnel_Stages` table and DAX `SWITCH` measure, spotlighting the steepest drop from `Contacted` to `Qualified` (`-61.84%`).
- **Closed Lost Reasons** (`10,459` lost deals, excluding Won & `480` Open), highlighting the top two loss drivers (`Unqualified / Poor Fit` and `No Response / Ghosted`) ahead of `Timing / Not Ready`, `Pricing / Budget`, `Delayed Follow-up`, and `Chose Competitor`.
- **Monthly Leads vs. Won Deals (2025)** dual-axis combo chart showing late-year lead growth and the expected December closed-won dip caused by `480` deals still open as of year-end.

### Page 2 — Source Quality, ROI & Speed-to-Lead
![Source Quality & Speed-to-Lead](assets/dashboard_source_analysis.png)
- **Lead Volume vs. Win Rate Scatter Plot** (bubble size = revenue won), contrasting high-intent low-volume channels (`Referral`, `Organic Search`) against high-volume low-converting paid social (`Meta Ads`).
- **Win Rate by Speed-to-Lead Bucket** (filtered to contacted leads), visually contrasting `<2 hrs` (`16.43%`), `2–24 hrs` (`10.32%`), and `>24 hrs` (`5.50%`).
- **Source Efficiency, CAC & Marketing ROI Matrix** ranked descending by ROI %, pairing conversion data bars with conditional ROI shading.

---

## Core SQL Findings

All tables below come directly from the exported PostgreSQL views in [`outputs/`](outputs/).

### 1. 5-Stage Funnel Conversion (`vw_funnel_overall`)
| Stage | Leads | Stage Conv. % | Stage Drop-Off % | Cumulative Conv. % | Lost from Prev. Stage |
| :--- | :---: | :---: | :---: | :---: | :---: |
| 1. Lead Created | 11,965 | 100.00% | 0.00% | 100.00% | 0 |
| 2. Contacted | 9,572 | 80.00% | 20.00% | 80.00% | 2,393 |
| 3. Qualified | 3,653 | 38.16% | **61.84%** | 30.53% | **5,919** |
| 4. Proposal Sent | 2,391 | 65.45% | 34.55% | 19.98% | 1,262 |
| 5. Closed Won | 1,026 | 42.91% | 57.09% | **8.58%** | 1,365 |

### 2. Channel Quality & Marketing ROI (`vw_source_performance`)
| Lead Source | Leads | Share | Won | Win Rate | Spend | Revenue Won | Avg Deal | CPL | CAC | ROI % | Rank |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Referral** | 779 | 6.51% | 180 | 23.11% | $7,802.46 | $1,773,722.36 | $9,854.01 | $10.02 | $43.35 | 22,632.86% | 1 |
| **Organic Search** | 1,340 | 11.20% | 224 | 16.72% | $20,055.41 | $1,553,862.28 | $6,936.89 | $14.97 | $89.53 | 7,647.85% | 2 |
| **LinkedIn** | 1,833 | 15.32% | 227 | 12.38% | $119,301.45 | $2,022,498.02 | $8,909.68 | $65.09 | $525.56 | 1,595.28% | 3 |
| **Google Ads** | 2,576 | 21.53% | 247 | 9.59% | $123,528.84 | $1,644,913.35 | $6,659.57 | $47.95 | $500.12 | 1,231.60% | 4 |
| **Cold Email** | 1,495 | 12.49% | 53 | 3.55% | $17,923.06 | $222,282.41 | $4,194.01 | $11.99 | $338.17 | 1,140.20% | 5 |
| **Meta Ads** | 3,942 | 32.95% | 95 | 2.41% | $70,879.55 | $353,668.55 | $3,722.83 | $17.98 | $746.10 | 398.97% | 6 |

### 3. Speed-to-Lead Conversion Impact (`vw_response_time_analysis`)
*Contacted leads only (`n = 9,572`; excludes `2,393` uncontacted leads).*

| Response Bucket | Contacted Leads | Avg Hours | Qualified | Qual. Rate % | Won | Win Rate % | Revenue Won |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`<2 hrs`** | 2,745 | 1.05 | 1,525 | **55.56%** | 451 | **16.43%** | $3,262,671.00 |
| **`2-24 hrs`** | 4,138 | 13.21 | 1,619 | 39.13% | 427 | 10.32% | $3,189,856.52 |
| **`>24 hrs`** | 2,689 | 60.43 | 509 | 18.93% | 148 | 5.50% | $1,118,419.45 |

### 4. Stage-to-Stage Sales Velocity (`vw_stage_velocity`)
*Closed Won deals (`n = 1,026`).*

| Stage Transition | Avg Days | Median Days | Share of Avg Cycle |
| :--- | :---: | :---: | :---: |
| Created → Contacted | 0.63 | 0.23 | 1.9% |
| Contacted → Qualified | 3.31 | 3.41 | 9.7% |
| Qualified → Proposal | 4.50 | 4.54 | 13.3% |
| **Proposal → Closed Won** | **25.52** | **25.40** | **75.1%** |
| **Total Cycle (Created → Won)** | **33.96** | **33.50** | **100.0%** |

### 5. Regional Summary
| Region | Total Leads | Closed Won | Win Rate % | Revenue Won |
| :--- | :---: | :---: | :---: | :---: |
| North America | 4,992 | 435 | 8.71% | $3,225,967.33 |
| Europe | 3,048 | 270 | 8.86% | $1,981,942.13 |
| APAC | 2,697 | 218 | 8.08% | $1,621,839.73 |
| LATAM | 1,228 | 103 | 8.39% | $741,197.78 |

---

## Key Business Insights & Recommendations

1. **High volume masks poor lead quality:** `Meta Ads` and `Cold Email` generate **45.4%** of all leads (`5,437`) and absorb **24.7%** of spend (`$88,802.61`), yet deliver only **7.6%** of won revenue (`$575,950.96`). By contrast, `Referral` and `Organic Search` drive **44.0%** of revenue (`$3,327,584.64`) on just **7.7%** of spend (`$27,857.87`). `Referral` converts at roughly **9.6×** the win rate of `Meta Ads` (`23.11%` vs. `2.41%`) and carries a **17.2×** lower CAC (`$43.35` vs. `$746.10`).
   - **Action:** Tighten audience qualification on `Meta Ads` and cap low-intent prospecting, shifting incremental budget toward content/SEO (`Organic Search`), structured customer referral incentives, and higher-intent `Google Ads` / `LinkedIn` campaigns *(monitoring CAC carefully as spend scales, since referral and organic channels typically face diminishing returns)*.
2. **Response speed is a major qualification lever:** Leads contacted in **`<2 hrs`** convert at **`16.43%`** vs. **`5.50%`** beyond `24 hrs` (~**3.0×** higher), and **`71.3%`** of contacted leads (`6,827` of `9,572`) still wait longer than `2 hours` (while `2,393` leads are never contacted).
   - **Action:** Enforce a **2-hour SLA routing rule** starting with high-intent channels (`Referral`, `Organic Search`, `LinkedIn`, `Google Ads`). *Illustrative directional estimate:* moving 25% of `>24 hrs` leads (`~672` leads) to the `2–24 hrs` win rate (`+4.82` pp) corresponds to roughly **`~32` extra won deals** (`~$239K` at the `$7,379` average deal size), though an A/B or holdout test is needed to isolate true SLA causality from channel mix or rep-priority bias.
3. **Three-quarters of sales cycle time sits in Proposal → Close:** Deals spend **`25.52` of `33.96` days (`75.1%`)** waiting after a proposal is sent, even though pre-proposal stages move quickly (`8.44` days combined).
   - **Action:** Standardize proposal templates, introduce automated follow-up reminders at Days 7 and 14, and pre-align pricing/legal approval during `Qualified` to compress late-stage stalls without hurting win rate.

---

## Architecture, Data Hygiene & Modeling

- **Staging & Auditing (`sql/01_schema_and_cleaning.sql`):** Loaded `12,010` raw CSV rows into `raw_leads` and audited for duplicate `lead_id` values, illogical stage timestamps, negative `marketing_cost`, non-positive `deal_value`, and `Closed Lost` records missing `lost_reason`. Cleaned output sits in `vw_clean_leads` (`11,965` unique valid leads; `45` duplicate/anomalous rows removed or resolved).
- **Reusable SQL Views (`6` total):** `vw_clean_leads`, `vw_funnel_overall`, `vw_funnel_monthly`, `vw_source_performance`, `vw_response_time_analysis`, and `vw_stage_velocity`—exported via `scripts/export_outputs.py` into `outputs/` so results can be audited directly on GitHub without PostgreSQL.
- **Power BI Model:** Single fact view (`vw_clean_leads`) connected via one-to-many single-direction filter to `Dim_Date`, paired with a disconnected 5-row `Funnel_Stages` helper table and **14 DAX measures** under `_Measures` (`Total Leads`, `Contacted Leads`, `Qualified Leads`, `Proposal Sent Leads`, `Won Deals`, `Total Revenue`, `Total Marketing Cost`, `Overall Conversion %`, `Avg Sales Cycle (Days)`, `CPL`, `CAC`, `Marketing ROI %`, `Stage Leads`, `Stage Drop-Off %`).

---

## Project Structure

```text
02-lead-funnel-analytics/
├── assets/
│   ├── dashboard_overview.png
│   └── dashboard_source_analysis.png
├── data/
│   └── raw/
│       └── leads_synthetic.csv          # Generated synthetic CRM dataset
├── docs/
│   └── kpi_definitions.md               # Formal KPI & funnel rules
├── outputs/
│   ├── funnel_monthly.csv
│   ├── funnel_overall.csv
│   ├── response_time_analysis.csv
│   ├── source_performance.csv
│   └── stage_velocity.csv               # Exported SQL view results
├── powerbi/
│   └── lead_funnel_dashboard.pbix       # 2-page report (Import mode)
├── scripts/
│   ├── generate_leads.py                # Synthetic dataset generator (faker)
│   ├── load_to_postgres.py              # Bulk loader -> PostgreSQL raw_leads
│   └── export_outputs.py                # Exports analytical views -> outputs/
├── sql/
│   ├── 01_schema_and_cleaning.sql
│   ├── 02_funnel_conversion.sql
│   └── 03_source_and_velocity_analysis.sql
├── .gitignore
├── README.md
└── requirements.txt
```

---

## Tech Stack

- **Python** (`faker`, `pandas`, `psycopg2-binary`, `python-dotenv`)
- **PostgreSQL 18** & **pgAdmin 4**
- **Power BI Desktop** & **DAX**
- **VS Code**, **Git** & **GitHub**

---

## How to Reproduce Locally

1. **Clone the repository:**
   ```bash
   git clone [https://github.com/Wasim-Ahmad-0/](https://github.com/Wasim-Ahmad-0/)<your-repo-name>.git
   cd <your-repo-name>
   ```
2. **Explore the dashboard right away:** Open `powerbi/lead_funnel_dashboard.pbix` in Power BI Desktop *(Import mode works without PostgreSQL running)*.
3. **Optional — Rebuild the PostgreSQL pipeline:**
   - Install dependencies: `pip install -r requirements.txt`
   - Create an empty PostgreSQL database named `lead_funnel_db`.
   - Create a local `.env` file (gitignored):
     ```text
     DB_HOST=localhost
     DB_PORT=5432
     DB_NAME=lead_funnel_db
     DB_USER=postgres
     DB_PASSWORD=your_password
     ```
   - *(Optional)* Regenerate raw data with `python scripts/generate_leads.py`, then load into PostgreSQL with `python scripts/load_to_postgres.py`.
   - Execute `sql/01_schema_and_cleaning.sql`, `sql/02_funnel_conversion.sql`, and `sql/03_source_and_velocity_analysis.sql` in order.
   - Re-export CSVs with `python scripts/export_outputs.py`.

---

## What I'd Explore Next

- **Cohort-normalized late-year win rates:** Exclude open `Nov–Dec 2025` leads or track 60-day mature conversion windows so end-of-year pipeline lag doesn't artificially depress cohort win rates.
- **Rep & region SLA diagnostics:** Drill down into `assigned_rep` workload vs. response time to separate capacity bottlenecks from rep coaching gaps.
- **Multivariate lead scoring:** Build a lightweight logistic regression / tree baseline in Python on lead source, region, and response bucket to prioritize `<2 hr` outreach dynamically.