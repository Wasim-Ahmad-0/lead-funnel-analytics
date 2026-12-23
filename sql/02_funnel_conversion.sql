-- ============================================================================
-- 02_funnel_conversion.sql
-- Purpose: Measure overall funnel conversion, stage drop-off, monthly trends,
--          and lost-deal reasons on top of vw_clean_leads.
-- ============================================================================

-- 1. Overall 5-stage funnel view (stage-to-stage & cumulative conversion)
CREATE OR REPLACE VIEW vw_funnel_overall AS
WITH stage_counts AS (
    SELECT 1 AS stage_order, 'Lead Created' AS stage_name, COUNT(*) AS lead_count FROM vw_clean_leads
    UNION ALL
    SELECT 2, 'Contacted', SUM(reached_contacted) FROM vw_clean_leads
    UNION ALL
    SELECT 3, 'Qualified', SUM(reached_qualified) FROM vw_clean_leads
    UNION ALL
    SELECT 4, 'Proposal Sent', SUM(reached_proposal) FROM vw_clean_leads
    UNION ALL
    SELECT 5, 'Closed Won', SUM(is_won) FROM vw_clean_leads
),
funnel_metrics AS (
    SELECT
        stage_order,
        stage_name,
        lead_count,
        LAG(lead_count) OVER (ORDER BY stage_order) AS prev_stage_count,
        FIRST_VALUE(lead_count) OVER (ORDER BY stage_order) AS total_leads
    FROM stage_counts
)
SELECT
    stage_order,
    stage_name,
    lead_count,
    CASE
        WHEN prev_stage_count IS NULL THEN 100.00
        ELSE ROUND(100.0 * lead_count / NULLIF(prev_stage_count, 0), 2)
    END AS stage_conversion_pct,
    CASE
        WHEN prev_stage_count IS NULL THEN 0.00
        ELSE ROUND(100.0 * (prev_stage_count - lead_count) / NULLIF(prev_stage_count, 0), 2)
    END AS stage_dropoff_pct,
    ROUND(100.0 * lead_count / NULLIF(total_leads, 0), 2) AS cumulative_conversion_pct,
    CASE
        WHEN prev_stage_count IS NULL THEN 0
        ELSE (prev_stage_count - lead_count)
    END AS leads_lost_from_prev
FROM funnel_metrics
ORDER BY stage_order;


-- 2. Monthly funnel cohort view (tracks volume, win rate, and open pipeline)
CREATE OR REPLACE VIEW vw_funnel_monthly AS
SELECT
    created_month,
    COUNT(*) AS total_leads,
    SUM(reached_contacted) AS contacted,
    SUM(reached_qualified) AS qualified,
    SUM(reached_proposal) AS proposal_sent,
    SUM(is_won) AS closed_won,
    SUM(is_open) AS open_pipeline,
    ROUND(100.0 * SUM(reached_contacted) / NULLIF(COUNT(*), 0), 2) AS contact_rate_pct,
    ROUND(100.0 * SUM(reached_qualified) / NULLIF(SUM(reached_contacted), 0), 2) AS contact_to_qual_pct,
    ROUND(100.0 * SUM(is_won) / NULLIF(COUNT(*), 0), 2) AS overall_win_rate_pct,
    COALESCE(ROUND(SUM(deal_value) FILTER (WHERE is_won = 1), 2), 0) AS revenue_won
FROM vw_clean_leads
GROUP BY created_month
ORDER BY created_month;


-- 3. Exploratory queries (highlight one SELECT block and press F5)

-- 3a. Overall funnel summary
SELECT * FROM vw_funnel_overall;

-- 3b. Monthly funnel trend (note: Dec 2025 carries open pipeline deals)
SELECT * FROM vw_funnel_monthly;

-- 3c. All Closed Lost reasons
SELECT
    COALESCE(lost_reason, 'Unknown') AS lost_reason,
    COUNT(*) AS lost_deals,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_of_lost_pct,
    ROUND(SUM(deal_value), 2) AS lost_pipeline_value
FROM vw_clean_leads
WHERE is_lost = 1
GROUP BY COALESCE(lost_reason, 'Unknown')
ORDER BY lost_deals DESC;

-- 3d. Lost reasons specifically after reaching Proposal Sent
SELECT
    COALESCE(lost_reason, 'Unknown') AS lost_reason,
    COUNT(*) AS lost_deals,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_of_proposal_lost_pct,
    ROUND(SUM(deal_value), 2) AS lost_proposal_value
FROM vw_clean_leads
WHERE is_lost = 1
  AND reached_proposal = 1
GROUP BY COALESCE(lost_reason, 'Unknown')
ORDER BY lost_deals DESC;