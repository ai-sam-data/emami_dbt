WITH month_values AS (
    SELECT 'rpt_sos_lines' AS model_name, visit_month, month_label
    FROM {{ ref('rpt_sos_lines') }}

    UNION ALL

    SELECT 'rpt_sos_monthly' AS model_name, visit_month, month_label
    FROM {{ ref('rpt_sos_monthly') }}

    UNION ALL

    SELECT 'rpt_sos_final' AS model_name, visit_month, month_label
    FROM {{ ref('rpt_sos_final') }}

    UNION ALL

    SELECT 'fct_paid_visibility' AS model_name, visit_month, month_label
    FROM {{ ref('fct_paid_visibility') }}

    UNION ALL

    SELECT 'fct_additional_visibility' AS model_name, visit_month, month_label
    FROM {{ ref('fct_additional_visibility') }}

    UNION ALL

    SELECT 'fct_stock_details' AS model_name, visit_month, month_label
    FROM {{ ref('fct_stock_details') }}

    UNION ALL

    SELECT 'rpt_store_coverage' AS model_name, visit_month, month_label
    FROM {{ ref('rpt_store_coverage') }}
)

SELECT model_name, visit_month, month_label
FROM month_values
WHERE NOT match(visit_month, '^[0-9]{4}-(0[1-9]|1[0-2])$')
   OR month_label != formatDateTime(
          toDate(concat(visit_month, '-01')),
          '%b'
      )
