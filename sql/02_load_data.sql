-- =====================================================================
-- 02_load_data.sql  -  OPTIONAL: load the CSV files with pure SQL
--
-- The easy way is:  python src/load_to_mysql.py   (does 01 + load + 03)
-- Use this file instead if you prefer MySQL Workbench / the mysql client.
--
-- Before running:
--   1. Run 01_schema.sql
--   2. Allow local file loading:
--        SET GLOBAL local_infile = 1;                       (as root, once)
--      and in MySQL Workbench: Edit connection > Advanced > Others:
--        OPT_LOCAL_INFILE=1
--   3. Replace C:/path/to/india-china-import-analytics with your folder
--      (use forward slashes / even on Windows)
-- =====================================================================
USE india_china_trade;

LOAD DATA LOCAL INFILE 'C:/path/to/india-china-import-analytics/data/processed/dim_commodity.csv'
INTO TABLE dim_commodity
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(commodity_id, commodity_code, commodity_name, commodity_label, sector, fy2026_rank, fy2026_china_usd_mn);

LOAD DATA LOCAL INFILE 'C:/path/to/india-china-import-analytics/data/processed/dim_country.csv'
INTO TABLE dim_country
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(country_id, tradestat_code, country_name, region, supplier_group, is_china);

LOAD DATA LOCAL INFILE 'C:/path/to/india-china-import-analytics/data/processed/dim_date.csv'
INTO TABLE dim_date
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(date_key, month_start, year, month_no, month_name, quarter, fiscal_year, fy_quarter, fy_month_no, period_ym, has_actuals);

LOAD DATA LOCAL INFILE 'C:/path/to/india-china-import-analytics/data/processed/fact_imports.csv'
INTO TABLE fact_imports
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(date_key, commodity_id, country_id, value_inr_cr, value_usd_mn);

LOAD DATA LOCAL INFILE 'C:/path/to/india-china-import-analytics/data/processed/fact_forecast.csv'
INTO TABLE fact_forecast
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(date_key, commodity_id, model, run_type, forecast_usd_mn, @lower, @upper, is_best_model)
SET lower_usd_mn = NULLIF(@lower, ''), upper_usd_mn = NULLIF(@upper, '');

LOAD DATA LOCAL INFILE 'C:/path/to/india-china-import-analytics/data/processed/model_metrics.csv'
INTO TABLE model_metrics
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(commodity_id, model, mape, smape, rmse_usd_mn, is_best_model);

-- Quick check
SELECT 'dim_commodity' t, COUNT(*) n FROM dim_commodity UNION ALL
SELECT 'dim_country', COUNT(*) FROM dim_country UNION ALL
SELECT 'dim_date', COUNT(*) FROM dim_date UNION ALL
SELECT 'fact_imports', COUNT(*) FROM fact_imports UNION ALL
SELECT 'fact_forecast', COUNT(*) FROM fact_forecast UNION ALL
SELECT 'model_metrics', COUNT(*) FROM model_metrics;
