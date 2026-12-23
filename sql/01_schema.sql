-- =====================================================================
-- India's Imports: China vs Alternative Suppliers (2020-2026)
-- 01_schema.sql  -  star schema for MySQL 8.0+
--
-- fact_imports  : one row per commodity x country x month (US$ and Rs)
-- fact_forecast : model forecasts and back-test predictions (from Python)
-- model_metrics : back-test accuracy of each model for each commodity
-- dim_commodity : 25 principal commodities with sector and FY 2025-26 rank
-- dim_country   : China + 8 comparison suppliers, with region and group
-- dim_date      : one row per month (Jan 2020-Oct 2027), calendar + Indian FY
-- =====================================================================

DROP DATABASE IF EXISTS india_china_trade;
CREATE DATABASE india_china_trade CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE india_china_trade;

CREATE TABLE dim_commodity (
    commodity_id        TINYINT UNSIGNED PRIMARY KEY,
    commodity_code      VARCHAR(4)   NOT NULL UNIQUE,   -- TradeStat principal-commodity code
    commodity_name      VARCHAR(60)  NOT NULL,          -- name as published by TradeStat
    commodity_label     VARCHAR(60)  NOT NULL,          -- cleaned, readable name
    sector              VARCHAR(30)  NOT NULL,
    fy2026_rank         TINYINT UNSIGNED NOT NULL,      -- rank by imports from China, Apr 2025-Mar 2026
    fy2026_china_usd_mn DECIMAL(12,2) NOT NULL
);

CREATE TABLE dim_country (
    country_id      TINYINT UNSIGNED PRIMARY KEY,
    tradestat_code  SMALLINT UNSIGNED NOT NULL UNIQUE,
    country_name    VARCHAR(30) NOT NULL,
    region          VARCHAR(20) NOT NULL,
    supplier_group  VARCHAR(25) NOT NULL,               -- China / Advanced economy / China+1 alternative / Transshipment hub
    is_china        TINYINT(1)  NOT NULL
);

CREATE TABLE dim_date (
    date_key       INT PRIMARY KEY,                     -- yyyymmdd of the first day of the month
    month_start    DATE        NOT NULL UNIQUE,
    year           SMALLINT    NOT NULL,
    month_no       TINYINT     NOT NULL,
    month_name     CHAR(3)     NOT NULL,
    quarter        CHAR(2)     NOT NULL,                -- calendar quarter
    fiscal_year    CHAR(7)     NOT NULL,                -- Indian FY, Apr-Mar, e.g. 2025-26
    fy_quarter     CHAR(2)     NOT NULL,                -- Q1 = Apr-Jun
    fy_month_no    TINYINT     NOT NULL,                -- 1 = April ... 12 = March
    period_ym      CHAR(7)     NOT NULL,                -- 2026-10
    has_actuals    TINYINT(1)  NOT NULL                 -- 1 = Jan 2020-Oct 2026 (data), 0 = forecast months
);

CREATE TABLE fact_imports (
    date_key      INT              NOT NULL,
    commodity_id  TINYINT UNSIGNED NOT NULL,
    country_id    TINYINT UNSIGNED NOT NULL,
    value_inr_cr  DECIMAL(14,2)    NOT NULL,            -- Rs crore
    value_usd_mn  DECIMAL(12,2)    NOT NULL,            -- US$ million
    PRIMARY KEY (date_key, commodity_id, country_id),
    KEY ix_fact_commodity (commodity_id, country_id, date_key),
    KEY ix_fact_country (country_id, date_key),
    CONSTRAINT fk_fact_date      FOREIGN KEY (date_key)     REFERENCES dim_date (date_key),
    CONSTRAINT fk_fact_commodity FOREIGN KEY (commodity_id) REFERENCES dim_commodity (commodity_id),
    CONSTRAINT fk_fact_country   FOREIGN KEY (country_id)   REFERENCES dim_country (country_id)
);

CREATE TABLE fact_forecast (
    date_key      INT              NOT NULL,
    commodity_id  TINYINT UNSIGNED NOT NULL,
    model         VARCHAR(20)      NOT NULL,            -- SeasonalNaive / SARIMA / Prophet / LightGBM
    run_type      VARCHAR(10)      NOT NULL,            -- 'backtest' (Nov 2025-Oct 2026) or 'future' (Nov 2026-Oct 2027)
    forecast_usd_mn DECIMAL(12,2)  NOT NULL,
    lower_usd_mn  DECIMAL(12,2)    NULL,                -- 80% interval (future runs)
    upper_usd_mn  DECIMAL(12,2)    NULL,
    is_best_model TINYINT(1)       NOT NULL,            -- 1 = best model for this commodity in the back-test
    PRIMARY KEY (date_key, commodity_id, model, run_type),
    CONSTRAINT fk_fc_date      FOREIGN KEY (date_key)     REFERENCES dim_date (date_key),
    CONSTRAINT fk_fc_commodity FOREIGN KEY (commodity_id) REFERENCES dim_commodity (commodity_id)
);

CREATE TABLE model_metrics (
    commodity_id  TINYINT UNSIGNED NOT NULL,
    model         VARCHAR(20)      NOT NULL,
    mape          DECIMAL(8,4)     NOT NULL,            -- mean absolute % error, back-test Nov 2025-Oct 2026
    smape         DECIMAL(8,4)     NOT NULL,
    rmse_usd_mn   DECIMAL(12,2)    NOT NULL,
    is_best_model TINYINT(1)       NOT NULL,
    PRIMARY KEY (commodity_id, model),
    CONSTRAINT fk_mm_commodity FOREIGN KEY (commodity_id) REFERENCES dim_commodity (commodity_id)
);
