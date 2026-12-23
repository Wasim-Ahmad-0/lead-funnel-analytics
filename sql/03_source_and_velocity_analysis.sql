-- ============================================================================
-- 03_source_and_velocity_analysis.sql
-- Purpose: Rank lead sources by ROI/CAC, quantify speed-to-lead win rates,
--          measure stage-to-stage velocity, and review rep/region breakdowns.
-- ============================================================================

-- 1. Lead source performance, CPL, CAC, and Marketing ROI view
CREATE OR REPLACE VIEW vw_source_performance AS
WITH source_agg AS (
    SELECT
        lead_source,
        COUNT(*) AS total_leads,
        SUM(reached_contacted) AS contacted,
        SUM(reached_qualified) AS qualified,
        SUM(reached_proposal) AS proposal_sent,
        SUM(is_won) AS closed_won,
        ROUND(SUM(marketing_cost), 2) AS total_marketing_cost,
        COALESCE(ROUND(SUM(deal_value) FILTER (WHERE is_won = 1), 2), 0) AS revenue_won
    FROM vw_clean_leads
    GROUP BY lead_source
)
SELECT
    lead_source,
    total_leads,
    ROUND(100.0 * total_leads / SUM(total_leads) OVER (), 2) AS lead_volume_share_pct,
    contacted,
    qualified,
    proposal_sent,
    closed_won,
    ROUND(100.0 * qualified / NULLIF(contacted, 0), 2) AS qual_rate_of_contacted_pct,
    ROUND(100.0 * closed_won / NULLIF(total_leads, 0), 2) AS win_rate_pct,
    total_marketing_cost,
    revenue_won,
    ROUND(100.0 * revenue_won / NULLIF(SUM(revenue_won) OVER (), 0), 2) AS revenue_share_pct,
    ROUND(revenue_won / NULLIF(closed_won, 0), 2) AS avg_deal_size,
    ROUND(total_marketing_cost / NULLIF(total_leads, 0), 2) AS cpl,
    ROUND(total_marketing_cost / NULLIF(closed_won, 0), 2) AS cac,
    ROUND(100.0 * (revenue_won - total_marketing_cost) / NULLIF(total_marketing_cost, 0), 2) AS marketing_roi_pct,
    DENSE_RANK() OVER (
        ORDER BY (revenue_won - total_marketing_cost) / NULLIF(total_marketing_cost, 0) DESC
    ) AS roi_rank
FROM source_agg
ORDER BY marketing_roi_pct DESC;


-- 2. Speed-to-lead bucket conversion view
CREATE OR REPLACE VIEW vw_response_time_analysis AS
SELECT
    response_bucket_order,
    response_time_bucket,
    COUNT(*) AS contacted_leads,
    ROUND(AVG(response_time_hours), 2) AS avg_response_hours,
    SUM(reached_qualified) AS qualified,
    ROUND(100.0 * SUM(reached_qualified) / NULLIF(COUNT(*), 0), 2) AS qualification_rate_pct,
    SUM(is_won) AS closed_won,
    ROUND(100.0 * SUM(is_won) / NULLIF(COUNT(*), 0), 2) AS win_rate_pct,
    COALESCE(ROUND(SUM(deal_value) FILTER (WHERE is_won = 1), 2), 0) AS revenue_won
FROM vw_clean_leads
WHERE reached_contacted = 1
GROUP BY response_bucket_order, response_time_bucket
ORDER BY response_bucket_order;


-- 3. Stage velocity view (average & median days between stages for Closed Won)
CREATE OR REPLACE VIEW vw_stage_velocity AS
SELECT
    1 AS transition_order,
    'Created -> Contacted' AS stage_transition,
    ROUND(AVG(days_to_contact), 2) AS avg_days,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_to_contact)::NUMERIC, 2) AS median_days
FROM vw_clean_leads
WHERE is_won = 1
UNION ALL
SELECT
    2,
    'Contacted -> Qualified',
    ROUND(AVG(days_contact_to_qual), 2),
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_contact_to_qual)::NUMERIC, 2)
FROM vw_clean_leads
WHERE is_won = 1
UNION ALL
SELECT
    3,
    'Qualified -> Proposal',
    ROUND(AVG(days_qual_to_proposal), 2),
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_qual_to_proposal)::NUMERIC, 2)
FROM vw_clean_leads
WHERE is_won = 1
UNION ALL
SELECT
    4,
    'Proposal -> Closed Won',
    ROUND(AVG(days_proposal_to_close), 2),
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_proposal_to_close)::NUMERIC, 2)
FROM vw_clean_leads
WHERE is_won = 1
UNION ALL
SELECT
    5,
    'Total Cycle (Created -> Won)',
    ROUND(AVG(total_cycle_days), 2),
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY total_cycle_days)::NUMERIC, 2)
FROM vw_clean_leads
WHERE is_won = 1
ORDER BY transition_order;


-- 4. Exploratory queries (highlight one SELECT block and press F5)

-- 4a. Source ROI leaderboard
SELECT * FROM vw_source_performance;

-- 4b. Speed-to-lead conversion impact
SELECT * FROM vw_response_time_analysis;

-- 4c. Stage-to-stage sales velocity
SELECT * FROM vw_stage_velocity;

-- 4d. Sales rep leaderboard
SELECT
    assigned_rep,
    COUNT(*) AS total_leads,
    SUM(is_won) AS closed_won,
    ROUND(100.0 * SUM(is_won) / NULLIF(COUNT(*), 0), 2) AS win_rate_pct,
    ROUND(AVG(response_time_hours), 2) AS avg_response_hours,
    COALESCE(ROUND(SUM(deal_value) FILTER (WHERE is_won = 1), 2), 0) AS revenue_won,
    ROUND(AVG(total_cycle_days) FILTER (WHERE is_won = 1), 2) AS avg_won_cycle_days
FROM vw_clean_leads
GROUP BY assigned_rep
ORDER BY revenue_won DESC;

-- 4e. Regional performance summary
SELECT
    region,
    COUNT(*) AS total_leads,
    SUM(is_won) AS closed_won,
    ROUND(100.0 * SUM(is_won) / NULLIF(COUNT(*), 0), 2) AS win_rate_pct,
    COALESCE(ROUND(SUM(deal_value) FILTER (WHERE is_won = 1), 2), 0) AS revenue_won
FROM vw_clean_leads
GROUP BY region
ORDER BY revenue_won DESC;