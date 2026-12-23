-- =====================================================================
-- 04_analysis_queries.sql  -  business questions answered in SQL
-- MySQL 8.0+ (uses CTEs and window functions)
--
-- Note on "share": the dataset covers 9 suppliers (China + 8 others), so
-- "China's share" means China's share of imports from these 9 countries,
-- not of India's imports from the whole world.
-- FY = Indian financial year (Apr-Mar). FY 2026-27 has data for Apr-Oct only.
-- =====================================================================
USE india_china_trade;

-- Q1. How have imports of the top 25 commodities from China grown each financial year?
--     (complete FYs only; FY 2026-27 is partial, see Q2 for the same-period comparison)
SELECT d.fiscal_year,
       COUNT(DISTINCT d.date_key)                                   AS months,
       ROUND(SUM(f.value_usd_mn) / 1000, 2)                         AS china_usd_bn,
       ROUND(100 * (SUM(f.value_usd_mn) / LAG(SUM(f.value_usd_mn)) OVER (ORDER BY d.fiscal_year) - 1), 1) AS growth_pct
FROM fact_imports f
JOIN dim_date d ON d.date_key = f.date_key
WHERE f.country_id = 1 AND d.fiscal_year BETWEEN '2020-21' AND '2025-26'
GROUP BY d.fiscal_year
ORDER BY d.fiscal_year;

-- Q2. Same-period comparison for the current year: Apr-Oct 2026 vs Apr-Oct 2025
SELECT c.sector,
       ROUND(SUM(CASE WHEN d.fiscal_year = '2025-26' THEN f.value_usd_mn END), 0) AS apr_oct_2025,
       ROUND(SUM(CASE WHEN d.fiscal_year = '2026-27' THEN f.value_usd_mn END), 0) AS apr_oct_2026,
       ROUND(100 * (SUM(CASE WHEN d.fiscal_year = '2026-27' THEN f.value_usd_mn END)
                  / SUM(CASE WHEN d.fiscal_year = '2025-26' THEN f.value_usd_mn END) - 1), 1) AS growth_pct
FROM fact_imports f
JOIN dim_date d      ON d.date_key = f.date_key
JOIN dim_commodity c ON c.commodity_id = f.commodity_id
WHERE f.country_id = 1 AND d.fiscal_year IN ('2025-26', '2026-27') AND d.fy_month_no <= 7
GROUP BY c.sector
ORDER BY apr_oct_2026 DESC;

-- Q3. Top 10 commodities from China in FY 2025-26 with cumulative share (Pareto)
WITH fy AS (
    SELECT c.commodity_label, SUM(f.value_usd_mn) AS usd_mn
    FROM fact_imports f
    JOIN dim_date d      ON d.date_key = f.date_key
    JOIN dim_commodity c ON c.commodity_id = f.commodity_id
    WHERE f.country_id = 1 AND d.fiscal_year = '2025-26'
    GROUP BY c.commodity_label
)
SELECT RANK() OVER (ORDER BY usd_mn DESC)                                        AS rnk,
       commodity_label,
       ROUND(usd_mn, 0)                                                          AS usd_mn,
       ROUND(100 * usd_mn / SUM(usd_mn) OVER (), 1)                              AS pct_of_top25,
       ROUND(100 * SUM(usd_mn) OVER (ORDER BY usd_mn DESC) / SUM(usd_mn) OVER (), 1) AS cumulative_pct
FROM fy
ORDER BY usd_mn DESC
LIMIT 10;

-- Q4. Which commodities is India most dependent on China for? (FY 2025-26 share among 9 suppliers)
SELECT commodity_label, sector,
       ROUND(SUM(fy_usd_mn), 0)                                                   AS nine_supplier_usd_mn,
       ROUND(100 * SUM(CASE WHEN country_name = 'China' THEN share_of_commodity END), 1) AS china_share_pct
FROM vw_fy_supplier_share
WHERE fiscal_year = '2025-26'
GROUP BY commodity_label, sector
ORDER BY china_share_pct DESC;

-- Q5. Is dependence on China rising or falling? Share in FY 2020-21 vs FY 2025-26 (percentage points)
WITH s AS (
    SELECT commodity_label, fiscal_year, share_of_commodity
    FROM vw_fy_supplier_share
    WHERE country_name = 'China' AND fiscal_year IN ('2020-21', '2025-26')
)
SELECT commodity_label,
       ROUND(100 * MAX(CASE WHEN fiscal_year = '2020-21' THEN share_of_commodity END), 1) AS share_fy21,
       ROUND(100 * MAX(CASE WHEN fiscal_year = '2025-26' THEN share_of_commodity END), 1) AS share_fy26,
       ROUND(100 * (MAX(CASE WHEN fiscal_year = '2025-26' THEN share_of_commodity END)
                  - MAX(CASE WHEN fiscal_year = '2020-21' THEN share_of_commodity END)), 1) AS change_pp
FROM s
GROUP BY commodity_label
ORDER BY change_pp DESC;

-- Q6. Biggest alternative supplier (after China) for each commodity in FY 2025-26
WITH ranked AS (
    SELECT commodity_label, country_name, fy_usd_mn, share_of_commodity,
           ROW_NUMBER() OVER (PARTITION BY commodity_id ORDER BY fy_usd_mn DESC) AS rn
    FROM vw_fy_supplier_share
    WHERE fiscal_year = '2025-26' AND country_name <> 'China'
)
SELECT commodity_label, country_name AS top_alternative,
       ROUND(fy_usd_mn, 0) AS usd_mn, ROUND(100 * share_of_commodity, 1) AS share_pct
FROM ranked
WHERE rn = 1
ORDER BY usd_mn DESC;

-- Q7. Supplier groups over time: is the China+1 shift visible?
SELECT d.fiscal_year, k.supplier_group,
       ROUND(SUM(f.value_usd_mn) / 1000, 2) AS usd_bn,
       ROUND(100 * SUM(f.value_usd_mn) / SUM(SUM(f.value_usd_mn)) OVER (PARTITION BY d.fiscal_year), 1) AS share_pct
FROM fact_imports f
JOIN dim_date d    ON d.date_key = f.date_key
JOIN dim_country k ON k.country_id = f.country_id
WHERE d.fiscal_year BETWEEN '2020-21' AND '2025-26'
GROUP BY d.fiscal_year, k.supplier_group
ORDER BY d.fiscal_year, usd_bn DESC;

-- Q8. Electronics: 5-year growth (CAGR, FY 2020-21 to FY 2025-26) by supplier
WITH e AS (
    SELECT k.country_name, d.fiscal_year, SUM(f.value_usd_mn) AS usd_mn
    FROM fact_imports f
    JOIN dim_date d      ON d.date_key = f.date_key
    JOIN dim_country k   ON k.country_id = f.country_id
    JOIN dim_commodity c ON c.commodity_id = f.commodity_id
    WHERE c.sector = 'Electronics' AND d.fiscal_year IN ('2020-21', '2025-26')
    GROUP BY k.country_name, d.fiscal_year
)
SELECT country_name,
       ROUND(MAX(CASE WHEN fiscal_year = '2020-21' THEN usd_mn END), 0) AS fy21_usd_mn,
       ROUND(MAX(CASE WHEN fiscal_year = '2025-26' THEN usd_mn END), 0) AS fy26_usd_mn,
       ROUND(100 * (POWER(MAX(CASE WHEN fiscal_year = '2025-26' THEN usd_mn END)
                        / NULLIF(MAX(CASE WHEN fiscal_year = '2020-21' THEN usd_mn END), 0), 1 / 5) - 1), 1) AS cagr_pct
FROM e
GROUP BY country_name
ORDER BY fy26_usd_mn DESC;

-- Q9. Supplier concentration: Herfindahl-Hirschman Index (HHI) across the 9 suppliers, FY 2025-26
--     HHI = sum of squared % shares; above 2,500 = highly concentrated, 10,000 = single supplier
SELECT commodity_label,
       ROUND(SUM(POWER(100 * share_of_commodity, 2)), 0) AS hhi,
       CASE WHEN SUM(POWER(100 * share_of_commodity, 2)) > 2500 THEN 'Highly concentrated'
            WHEN SUM(POWER(100 * share_of_commodity, 2)) > 1500 THEN 'Moderately concentrated'
            ELSE 'Diversified' END AS concentration
FROM vw_fy_supplier_share
WHERE fiscal_year = '2025-26'
GROUP BY commodity_label
ORDER BY hhi DESC;

-- Q10. Biggest year-on-year jumps and drops in imports from China (single months; base month over US$ 100 mn)
(SELECT 'Largest increases' AS type, commodity_label, month_start,
        ROUND(china_usd_mn, 0) AS usd_mn, ROUND(100 * yoy_change, 0) AS yoy_pct
 FROM vw_china_trend
 WHERE yoy_change IS NOT NULL AND same_month_ly_usd_mn > 100
 ORDER BY yoy_change DESC LIMIT 5)
UNION ALL
(SELECT 'Largest decreases', commodity_label, month_start,
        ROUND(china_usd_mn, 0), ROUND(100 * yoy_change, 0)
 FROM vw_china_trend
 WHERE yoy_change IS NOT NULL AND same_month_ly_usd_mn > 100
 ORDER BY yoy_change ASC LIMIT 5);

-- Q11. Seasonality: average share of each FY's China imports that falls in each month (full FYs only)
WITH m AS (
    SELECT d.fiscal_year, d.fy_month_no, d.month_name, SUM(f.value_usd_mn) AS usd_mn
    FROM fact_imports f
    JOIN dim_date d ON d.date_key = f.date_key
    WHERE f.country_id = 1 AND d.fiscal_year BETWEEN '2020-21' AND '2025-26'
    GROUP BY d.fiscal_year, d.fy_month_no, d.month_name
)
SELECT fy_month_no, month_name,
       ROUND(100 * AVG(usd_mn / fy_total), 2) AS avg_share_of_year_pct
FROM (SELECT m.*, SUM(usd_mn) OVER (PARTITION BY fiscal_year) AS fy_total FROM m) x
GROUP BY fy_month_no, month_name
ORDER BY fy_month_no;

-- Q12. Rank movers: commodity rank (imports from China) in FY 2020-21 vs FY 2025-26
WITH r AS (
    SELECT c.commodity_label, d.fiscal_year,
           DENSE_RANK() OVER (PARTITION BY d.fiscal_year ORDER BY SUM(f.value_usd_mn) DESC) AS rnk
    FROM fact_imports f
    JOIN dim_date d      ON d.date_key = f.date_key
    JOIN dim_commodity c ON c.commodity_id = f.commodity_id
    WHERE f.country_id = 1 AND d.fiscal_year IN ('2020-21', '2025-26')
    GROUP BY c.commodity_label, d.fiscal_year
)
SELECT commodity_label,
       MAX(CASE WHEN fiscal_year = '2020-21' THEN rnk END) AS rank_fy21,
       MAX(CASE WHEN fiscal_year = '2025-26' THEN rnk END) AS rank_fy26,
       CAST(MAX(CASE WHEN fiscal_year = '2020-21' THEN rnk END) AS SIGNED)
     - CAST(MAX(CASE WHEN fiscal_year = '2025-26' THEN rnk END) AS SIGNED) AS places_moved_up
FROM r
GROUP BY commodity_label
ORDER BY places_moved_up DESC;

-- Q13. Latest momentum: rolling 12-month imports from China, Oct 2026 vs Oct 2025
SELECT a.commodity_label,
       ROUND(b.rolling_12m_usd_mn, 0) AS r12_oct_2025,
       ROUND(a.rolling_12m_usd_mn, 0) AS r12_oct_2026,
       ROUND(100 * (a.rolling_12m_usd_mn / b.rolling_12m_usd_mn - 1), 1) AS growth_pct
FROM vw_china_trend a
JOIN vw_china_trend b ON b.commodity_id = a.commodity_id AND b.month_start = '2025-10-01'
WHERE a.month_start = '2026-10-01'
ORDER BY growth_pct DESC;
