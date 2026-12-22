{{ config(
    materialized='table',
    engine='MergeTree()',
    partition_by='toYYYYMM(visit_date)',
    order_by='(visit_date, sos_definition_id, store_id)',
    settings={'allow_nullable_key': 1}
) }}

-- Final Superset-ready Share of Shelf report.
-- Grain: one row per store, visit date, and SOS definition.
--
-- Achievement follows the updated rule in rpt_sos_lines:
--   actual_sos = (SUM(child_self_facing) / total header facing) * 100
--   achieved_sos = 1 when actual_sos >= target_sos, otherwise 0.
--
-- compliance_pct is store-based for each definition and visit date:
--   distinct achieved stores / distinct evaluated stores * 100.
-- Do not average compliance_pct across dates; for a different reporting
-- period, recompute it from the achieved and total store counts.

WITH visit_definition_compliance AS (
    SELECT
        sos_definition_id,
        visit_date,
        uniqExact(store_id) AS total_stores,
        uniqExactIf(store_id, achieved_sos = 1) AS achieved_stores
    FROM {{ ref('rpt_sos_lines') }}
    GROUP BY sos_definition_id, visit_date
)

SELECT
    l.*,
    c.total_stores AS total_stores,
    c.achieved_stores AS achieved_stores,
    round(
        100.0 * c.achieved_stores / nullIf(c.total_stores, 0),
        2
    ) AS compliance_pct
FROM {{ ref('rpt_sos_lines') }} AS l
INNER JOIN visit_definition_compliance AS c
    ON l.sos_definition_id = c.sos_definition_id
   AND l.visit_date = c.visit_date
