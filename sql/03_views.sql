-- =====================================================================
-- 03_views.sql  -  analysis views (run after the tables are loaded)
-- =====================================================================
USE india_china_trade;

-- 1. Flat monthly table: fact joined with every dimension
CREATE OR REPLACE VIEW vw_monthly_imports AS
SELECT d.date_key, d.month_start, d.year, d.month_no, d.month_name, d.quarter,
       d.fiscal_year, d.fy_quarter, d.fy_month_no, d.period_ym, d.has_actuals,
       c.commodity_id, c.commodity_code, c.commodity_name, c.commodity_label, c.sector,
       c.fy2026_rank, c.fy2026_china_usd_mn,
       k.country_id, k.tradestat_code, k.country_name, k.region, k.supplier_group, k.is_china,
       f.value_inr_cr, f.value_usd_mn
FROM fact_imports f
JOIN dim_date      d ON d.date_key     = f.date_key
JOIN dim_commodity c ON c.commodity_id = f.commodity_id
JOIN dim_country   k ON k.country_id   = f.country_id;

-- 2. China's share of the 9-country total, per commodity and month
CREATE OR REPLACE VIEW vw_china_share_monthly AS
SELECT f.commodity_id, c.commodity_label, c.sector, f.date_key, d.month_start, d.fiscal_year,
       SUM(CASE WHEN k.is_china = 1 THEN f.value_usd_mn ELSE 0 END)            AS china_usd_mn,
       SUM(CASE WHEN k.is_china = 0 THEN f.value_usd_mn ELSE 0 END)            AS others_usd_mn,
       SUM(f.value_usd_mn)                                                     AS total_usd_mn,
       SUM(CASE WHEN k.is_china = 1 THEN f.value_usd_mn ELSE 0 END)
         / NULLIF(SUM(f.value_usd_mn), 0)                                      AS china_share
FROM fact_imports f
JOIN dim_country   k ON k.country_id   = f.country_id
JOIN dim_commodity c ON c.commodity_id = f.commodity_id
JOIN dim_date      d ON d.date_key     = f.date_key
GROUP BY f.commodity_id, c.commodity_label, c.sector, f.date_key, d.month_start, d.fiscal_year;

-- 3. Imports from China with month-on-month, year-on-year and rolling 12-month totals
CREATE OR REPLACE VIEW vw_china_trend AS
SELECT t.*,
       t.china_usd_mn / NULLIF(t.prev_month_usd_mn, 0) - 1 AS mom_change,
       t.china_usd_mn / NULLIF(t.same_month_ly_usd_mn, 0) - 1 AS yoy_change
FROM (
    SELECT f.commodity_id, c.commodity_label, c.sector, d.month_start, d.fiscal_year,
           f.value_usd_mn AS china_usd_mn,
           LAG(f.value_usd_mn, 1)  OVER w AS prev_month_usd_mn,
           LAG(f.value_usd_mn, 12) OVER w AS same_month_ly_usd_mn,
           CASE WHEN COUNT(*) OVER (w ROWS BETWEEN 11 PRECEDING AND CURRENT ROW) = 12
                THEN SUM(f.value_usd_mn) OVER (w ROWS BETWEEN 11 PRECEDING AND CURRENT ROW) END AS rolling_12m_usd_mn
    FROM fact_imports f
    JOIN dim_country   k ON k.country_id   = f.country_id AND k.is_china = 1
    JOIN dim_commodity c ON c.commodity_id = f.commodity_id
    JOIN dim_date      d ON d.date_key     = f.date_key
    WINDOW w AS (PARTITION BY f.commodity_id ORDER BY f.date_key)
) t;

-- 4. Financial-year totals by commodity and country, with each country's share
CREATE OR REPLACE VIEW vw_fy_supplier_share AS
SELECT x.*,
       x.fy_usd_mn / NULLIF(SUM(x.fy_usd_mn) OVER (PARTITION BY x.commodity_id, x.fiscal_year), 0) AS share_of_commodity,
       RANK() OVER (PARTITION BY x.commodity_id, x.fiscal_year ORDER BY x.fy_usd_mn DESC)          AS supplier_rank
FROM (
    SELECT f.commodity_id, c.commodity_label, c.sector, d.fiscal_year,
           k.country_name, k.supplier_group,
           COUNT(*)            AS months_in_data,
           SUM(f.value_usd_mn) AS fy_usd_mn
    FROM fact_imports f
    JOIN dim_date      d ON d.date_key     = f.date_key
    JOIN dim_commodity c ON c.commodity_id = f.commodity_id
    JOIN dim_country   k ON k.country_id   = f.country_id
    GROUP BY f.commodity_id, c.commodity_label, c.sector, d.fiscal_year, k.country_name, k.supplier_group
) x;

-- 5. Forecasts next to actuals (back-test months have actuals, future months do not)
CREATE OR REPLACE VIEW vw_forecast_vs_actual AS
SELECT fc.commodity_id, c.commodity_label, d.month_start, fc.model, fc.run_type, fc.is_best_model,
       fc.forecast_usd_mn, fc.lower_usd_mn, fc.upper_usd_mn,
       a.value_usd_mn AS actual_usd_mn,
       ABS(fc.forecast_usd_mn - a.value_usd_mn) / NULLIF(a.value_usd_mn, 0) AS abs_pct_error
FROM fact_forecast fc
JOIN dim_commodity c ON c.commodity_id = fc.commodity_id
JOIN dim_date      d ON d.date_key     = fc.date_key
LEFT JOIN fact_imports a
       ON a.commodity_id = fc.commodity_id AND a.date_key = fc.date_key AND a.country_id = 1;
