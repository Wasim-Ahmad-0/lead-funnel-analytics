-- ============================================================================
-- 01_schema_and_cleaning.sql
-- Purpose: Document raw schema, audit injected CRM anomalies, and build
--          the clean staging view (vw_clean_leads) without altering raw data.
-- ============================================================================

-- 1. Raw staging table schema (created by scripts/load_to_postgres.py)
CREATE TABLE IF NOT EXISTS raw_leads (
    lead_id        VARCHAR(20),
    company_name   TEXT,
    created_at     TIMESTAMP,
    contacted_at   TIMESTAMP,
    qualified_at   TIMESTAMP,
    proposal_at    TIMESTAMP,
    closed_at      TIMESTAMP,
    lead_source    VARCHAR(50),
    region         VARCHAR(50),
    assigned_rep   VARCHAR(100),
    deal_value     NUMERIC(12, 2),
    marketing_cost NUMERIC(10, 2),
    status         VARCHAR(30),
    lost_reason    VARCHAR(100)
);


-- ============================================================================
-- 2. DATA QUALITY AUDIT QUERIES
-- Tip: Highlight one SELECT block at a time and press F5 to view its grid.
-- ============================================================================

-- 2a. Full anomaly summary (duplicates, impossible dates, negative costs)
WITH deduped AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY lead_id
            ORDER BY created_at ASC, closed_at ASC NULLS LAST
        ) AS rn
    FROM raw_leads
)
SELECT
    (SELECT COUNT(*) FROM raw_leads) AS total_raw_rows,
    (SELECT COUNT(DISTINCT lead_id) FROM raw_leads) AS distinct_lead_ids,
    (SELECT COUNT(*) FROM raw_leads) - (SELECT COUNT(DISTINCT lead_id) FROM raw_leads) AS duplicate_rows,
    COUNT(*) FILTER (
        WHERE rn = 1
          AND contacted_at IS NOT NULL
          AND contacted_at < created_at
    ) AS bad_contact_timestamps,
    COUNT(*) FILTER (
        WHERE rn = 1
          AND (
              (qualified_at IS NOT NULL AND (contacted_at IS NULL OR qualified_at < contacted_at))
              OR (proposal_at IS NOT NULL AND (qualified_at IS NULL OR proposal_at < qualified_at))
              OR (closed_at IS NOT NULL AND closed_at < COALESCE(proposal_at, qualified_at, contacted_at, created_at))
          )
    ) AS other_bad_timestamps,
    COUNT(*) FILTER (WHERE rn = 1 AND marketing_cost < 0) AS negative_marketing_costs,
    COUNT(*) FILTER (WHERE rn = 1 AND deal_value <= 0) AS non_positive_deal_values,
    COUNT(*) FILTER (WHERE rn = 1 AND status = 'Closed Lost' AND lost_reason IS NULL) AS lost_missing_reason
FROM deduped;

-- 2b. Inspect exact duplicate lead_id values
SELECT
    lead_id,
    COUNT(*) AS occurrences
FROM raw_leads
GROUP BY lead_id
HAVING COUNT(*) > 1
ORDER BY lead_id;

-- 2c. Status distribution on raw data
SELECT
    status,
    COUNT(*) AS row_count
FROM raw_leads
GROUP BY status
ORDER BY row_count DESC;


-- ============================================================================
-- 3. CLEAN ANALYTICS VIEW (vw_clean_leads)
-- Fixes:
--   1. Deduplicates lead_id (keeps 1 row per lead using ROW_NUMBER)
--   2. Excludes chronologically impossible timestamps
--   3. Excludes negative marketing_cost rows
-- Adds:
--   - Stage flags, furthest stage, speed-to-lead buckets, and stage durations
-- ============================================================================
CREATE OR REPLACE VIEW vw_clean_leads AS
WITH deduped_leads AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY lead_id
            ORDER BY created_at ASC, closed_at ASC NULLS LAST
        ) AS rn
    FROM raw_leads
)
SELECT
    lead_id,
    company_name,
    created_at,
    created_at::DATE AS created_date,
    DATE_TRUNC('month', created_at)::DATE AS created_month,
    contacted_at,
    qualified_at,
    proposal_at,
    closed_at,
    lead_source,
    region,
    assigned_rep,
    deal_value,
    marketing_cost,
    status,
    lost_reason,

    -- Stage progression flags
    CASE WHEN contacted_at IS NOT NULL THEN 1 ELSE 0 END AS reached_contacted,
    CASE WHEN qualified_at IS NOT NULL THEN 1 ELSE 0 END AS reached_qualified,
    CASE WHEN proposal_at IS NOT NULL THEN 1 ELSE 0 END AS reached_proposal,
    CASE WHEN status = 'Closed Won' THEN 1 ELSE 0 END AS is_won,
    CASE WHEN status = 'Closed Lost' THEN 1 ELSE 0 END AS is_lost,
    CASE WHEN status = 'Open' THEN 1 ELSE 0 END AS is_open,

    -- Furthest funnel stage reached
    CASE
        WHEN status = 'Closed Won' THEN 'Closed Won'
        WHEN proposal_at IS NOT NULL THEN 'Proposal Sent'
        WHEN qualified_at IS NOT NULL THEN 'Qualified'
        WHEN contacted_at IS NOT NULL THEN 'Contacted'
        ELSE 'Lead Created'
    END AS furthest_stage,

    -- Speed-to-lead metrics (hours from creation to first contact)
    CASE
        WHEN contacted_at IS NOT NULL
        THEN ROUND(EXTRACT(EPOCH FROM (contacted_at - created_at)) / 3600.0, 2)
    END AS response_time_hours,
    CASE
        WHEN contacted_at IS NULL THEN 'Not Contacted'
        WHEN EXTRACT(EPOCH FROM (contacted_at - created_at)) / 3600.0 < 2 THEN '<2 hrs'
        WHEN EXTRACT(EPOCH FROM (contacted_at - created_at)) / 3600.0 <= 24 THEN '2-24 hrs'
        ELSE '>24 hrs'
    END AS response_time_bucket,
    CASE
        WHEN contacted_at IS NULL THEN 4
        WHEN EXTRACT(EPOCH FROM (contacted_at - created_at)) / 3600.0 < 2 THEN 1
        WHEN EXTRACT(EPOCH FROM (contacted_at - created_at)) / 3600.0 <= 24 THEN 2
        ELSE 3
    END AS response_bucket_order,

    -- Stage-to-stage duration in days
    CASE
        WHEN contacted_at IS NOT NULL
        THEN ROUND(EXTRACT(EPOCH FROM (contacted_at - created_at)) / 86400.0, 2)
    END AS days_to_contact,
    CASE
        WHEN qualified_at IS NOT NULL AND contacted_at IS NOT NULL
        THEN ROUND(EXTRACT(EPOCH FROM (qualified_at - contacted_at)) / 86400.0, 2)
    END AS days_contact_to_qual,
    CASE
        WHEN proposal_at IS NOT NULL AND qualified_at IS NOT NULL
        THEN ROUND(EXTRACT(EPOCH FROM (proposal_at - qualified_at)) / 86400.0, 2)
    END AS days_qual_to_proposal,
    CASE
        WHEN closed_at IS NOT NULL AND proposal_at IS NOT NULL
        THEN ROUND(EXTRACT(EPOCH FROM (closed_at - proposal_at)) / 86400.0, 2)
    END AS days_proposal_to_close,
    CASE
        WHEN closed_at IS NOT NULL
        THEN ROUND(EXTRACT(EPOCH FROM (closed_at - created_at)) / 86400.0, 2)
    END AS total_cycle_days

FROM deduped_leads
WHERE rn = 1
  AND (contacted_at IS NULL OR contacted_at >= created_at)
  AND (qualified_at IS NULL OR (contacted_at IS NOT NULL AND qualified_at >= contacted_at))
  AND (proposal_at IS NULL OR (qualified_at IS NOT NULL AND proposal_at >= qualified_at))
  AND (closed_at IS NULL OR closed_at >= COALESCE(proposal_at, qualified_at, contacted_at, created_at))
  AND marketing_cost >= 0;


-- ============================================================================
-- 4. POST-CLEANING VERIFICATION CHECK
-- ============================================================================
SELECT
    COUNT(*) AS clean_leads,
    SUM(reached_contacted) AS contacted,
    SUM(reached_qualified) AS qualified,
    SUM(reached_proposal) AS proposal_sent,
    SUM(is_won) AS closed_won,
    SUM(is_open) AS open_pipeline,
    ROUND(SUM(deal_value) FILTER (WHERE is_won = 1), 2) AS total_won_revenue
FROM vw_clean_leads;