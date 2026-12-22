WITH expected AS (
    SELECT
        sos_definition_id,
        visit_date,
        uniqExact(store_id) AS expected_total_stores,
        uniqExactIf(store_id, achieved_sos = 1) AS expected_achieved_stores
    FROM {{ ref('rpt_sos_final') }}
    GROUP BY sos_definition_id, visit_date
)

SELECT
    f.store_id,
    f.sos_definition_id,
    f.visit_date
FROM {{ ref('rpt_sos_final') }} AS f
INNER JOIN expected AS e
    ON f.sos_definition_id = e.sos_definition_id
   AND f.visit_date = e.visit_date
WHERE f.total_stores != e.expected_total_stores
   OR f.achieved_stores != e.expected_achieved_stores
   OR f.compliance_pct != round(
        100.0 * e.expected_achieved_stores / nullIf(e.expected_total_stores, 0),
        2
      )
