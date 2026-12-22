{{ config(
    materialized='table',
    engine='MergeTree()',
    order_by='(visit_month, store_id, sos_definition_id)'
) }}

WITH store_month_aggregate AS (
    SELECT
        store_id,
        sos_definition_id,
        sos_definition_name,
        toStartOfMonth(visit_date) AS month_start,
        sum(product_facing) AS monthly_product_facing,
        sum(shelf_facing) AS monthly_shelf_facing,
        count(achieved_sos) AS measured_visits,
        countIf(achieved_sos = 1) AS compliance,
        countIf(achieved_sos = 0) AS non_compliance,
        avgIf(target_sos, isNotNull(achieved_sos)) AS target_sos
    FROM {{ ref('rpt_sos_lines') }}
    GROUP BY
        store_id,
        sos_definition_id,
        sos_definition_name,
        month_start
),

store_month_sos AS (
    SELECT
        store_id,
        sos_definition_id,
        sos_definition_name,
        month_start,
        monthly_product_facing,
        monthly_shelf_facing,
        measured_visits,
        compliance,
        non_compliance,
        target_sos,
        round(
            100.0 * monthly_product_facing / nullIf(monthly_shelf_facing, 0),
            2
        ) AS actual_sos_pct,
        round(
            compliance * 100.0 / nullIf(measured_visits, 0),
            2
        ) AS compliance_pct
    FROM store_month_aggregate
),

category_month_stores AS (
    SELECT
        sos_definition_id,
        toStartOfMonth(visit_date) AS month_start,
        uniqExact(store_id) AS total_stores
    FROM {{ ref('rpt_sos_lines') }}
    GROUP BY sos_definition_id, month_start
)

SELECT
    m.store_id AS store_id,
    m.sos_definition_id AS sos_definition_id,
    m.sos_definition_name AS category,
    formatDateTime(m.month_start, '%Y-%m') AS visit_month,
    formatDateTime(m.month_start, '%b') AS month_label,
    m.actual_sos_pct AS actual_sos_pct,
    m.target_sos AS target_sos,
    m.compliance_pct AS compliance_pct,
    m.measured_visits AS measured_visits,
    m.compliance AS compliance,
    m.non_compliance AS non_compliance,
    s.total_stores AS total_stores,
    round(m.actual_sos_pct - m.target_sos, 2) AS sos_target_gap_pp
FROM store_month_sos AS m
LEFT JOIN category_month_stores AS s
       ON s.sos_definition_id = m.sos_definition_id
      AND s.month_start = m.month_start
