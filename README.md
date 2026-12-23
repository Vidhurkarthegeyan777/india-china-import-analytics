# India's Imports: China vs Alternative Suppliers (2020–2026)

**An end-to-end data project with Python, MySQL and Power BI.**
It answers three questions about India's imports of its 25 largest import commodities from China:

1. **How fast are imports from China growing, and in which sectors?**
2. **How dependent is India on China for each commodity, and is that changing?** (compared with 8 other suppliers)
3. **What will imports from China look like over the next 12 months?** (4 forecasting models, back-tested)

| | |
|---|---|
| **Data** | TradeStat, Ministry of Commerce & Industry, Govt. of India: *Import → Commodity x Country wise (Monthly)* |
| **Scope** | 25 commodities (≈82% of imports from China in FY 2025-26) × 9 supplier countries × 82 months (Jan 2020 – Oct 2026) = 18,450 rows |
| **Suppliers** | China, USA, Japan, South Korea, Germany, Vietnam, Taiwan, Hong Kong, Singapore |
| **Tools** | Python (pandas, statsmodels, Prophet, LightGBM, matplotlib) · MySQL 8 · Power BI Desktop (PBIP) |

---

## Key findings

| | |
|---|---|
| **Growth** | Imports of these 25 commodities from China doubled from **US$ 52.4 bn (FY 2020-21) to US$ 108.3 bn (FY 2025-26)**, a CAGR of 15.6%. The latest 12 months (Nov 2025 – Oct 2026) reached **US$ 127.4 bn, +27.9%** on the year before. |
| **Biggest sector** | Electronics: US$ 44.7 bn in FY 2025-26 (components, telecom instruments, computers). |
| **Dependence** | China's share among the 9 suppliers **rose for 18 of 25 commodities** since FY 2020-21. Most dependent in FY 2025-26: fertilisers (89%), bulk drugs (88%), man-made yarn & fabrics (82%), batteries (80%). Biggest rise: batteries (+20.6 pp). |
| **China+1?** | Not visible in aggregate yet: China's share of the 9-supplier total (rolling 12 months) went from 46% (Dec 2020) to 51% (Oct 2026). Exceptions: **consumer electronics**, where China's share fell from 61% to 45% (FY21→FY26) while Vietnam rose from 13% to 19% and Singapore from 4% to 11%; and **electronics components**, where China fell from 44% to 38% and Taiwan rose from 4% to 9%. In electronics overall, imports from Taiwan and the USA grew ~28% a year (FY21→FY26) vs 14% from China. |
| **Forecast** | The best model per commodity forecasts **US$ 158.5 bn** of imports from China in Nov 2026 – Oct 2027 (adding up the commodities' 80% ranges gives roughly 110–210 bn), and about **US$ 142 bn for FY 2026-27** (+31%). |
| **Models** | All three models beat the seasonal-naive baseline (WAPE 24.6%). SARIMA was most accurate overall (WAPE 20.8%) and best for 11 commodities; LightGBM best for 10. Fertilisers are the hardest to forecast (sMAPE ≈ 50%): supply is driven by Chinese export policy, not by trend or season. |

> **Share** in this project = China's share of imports from the 9 tracked suppliers, not of India's imports from the whole world.

---

## Pipeline

```
TradeStat (225 monthly reports)
      │  downloaded Dec 2026
      ▼
data/raw/tradestat_imports_top25.csv
      │  notebooks/01_data_preparation.ipynb   (clean, fill gaps, build star schema)
      ▼
data/processed/*.csv  ──►  MySQL  india_china_trade   (src/load_to_mysql.py)
                               │  sql/03_views.sql: 5 analysis views
                               │  sql/04_analysis_queries.sql: 13 business questions
                               ▼
      notebooks/02_eda.ipynb · 03_forecasting.ipynb · 04_sql_analysis.ipynb
                               │  forecasts + model metrics written back to MySQL
                               ▼
      powerbi/India China Import Analytics.pbip   (5-page report)
```

### Star schema (MySQL)

| Table | Grain | Rows |
|---|---|---|
| `fact_imports` | commodity × country × month | 18,450 |
| `fact_forecast` | commodity × model × month × run (back-test / future) | 2,400 |
| `model_metrics` | commodity × model | 100 |
| `dim_commodity` | commodity (code, label, sector, FY 2025-26 rank) | 25 |
| `dim_country` | supplier (region, supplier group) | 9 |
| `dim_date` | month (calendar + Indian financial year), Jan 2020 – Oct 2027 | 94 |

---

## Project structure

```
india-china-import-analytics/
├── India_China_Imports_Colab.ipynb   run everything in Google Colab
├── data/
│   ├── raw/                  TradeStat download (CSV) + Excel version
│   └── processed/            star-schema CSVs (created by notebook 01 and 03)
├── notebooks/
│   ├── 01_data_preparation.ipynb
│   ├── 02_eda.ipynb
│   ├── 03_forecasting.ipynb
│   └── 04_sql_analysis.ipynb
├── sql/
│   ├── 01_schema.sql          database + tables
│   ├── 02_load_data.sql       optional: load CSVs with LOAD DATA (MySQL Workbench)
│   ├── 03_views.sql           analysis views
│   └── 04_analysis_queries.sql 13 business questions (CTEs, window functions)
├── src/
│   ├── db.py                  MySQL connection + data access
│   ├── load_to_mysql.py       one command: schema + load + views
│   └── style.py               chart style
├── powerbi/                   Power BI project (open the .pbip file)
├── reports/figures/           charts exported by the notebooks
├── docs/POWERBI_GUIDE.md      how to open, refresh and edit the Power BI report
└── requirements.txt
```

---

## How to run it

### Option A: Google Colab (no installation)
Open **`India_China_Imports_Colab.ipynb`** in [Google Colab](https://colab.research.google.com/) (*File → Upload notebook*),
then *Runtime → Run all*. When asked, upload `india-china-import-analytics.zip`. The notebook installs the packages and a
MySQL server inside Colab, runs all four project notebooks, and lets you download the processed data for Power BI.
About 5 minutes. (If the project is on GitHub, paste the repo URL into `GITHUB_URL` in the first cell instead of uploading.)

### Option B: on your own computer

#### 1. Python environment
```bash
pip install -r requirements.txt
```

#### 2. MySQL connection
Install MySQL 8 (Community Server). Then tell the project your login, either as environment variables
(Windows PowerShell):
```powershell
$env:MYSQL_USER="root"; $env:MYSQL_PASSWORD="your_password"
```
or by editing the defaults at the top of `src/db.py`.

#### 3. Run the notebooks in order
```bash
cd notebooks
jupyter notebook
```
1. `01_data_preparation.ipynb`: builds the CSVs **and loads them into MySQL** (creates `india_china_trade`)
2. `02_eda.ipynb`: charts and findings (reads from MySQL)
3. `03_forecasting.ipynb`: back-test + forecast (about 1–2 minutes); writes `fact_forecast` and `model_metrics` to MySQL
4. `04_sql_analysis.ipynb`: runs all 13 SQL questions

Without MySQL, notebooks 01–03 still run (they fall back to the CSV files); only 04 needs the database.

You can also run the SQL directly in **MySQL Workbench**: `01_schema.sql` → `02_load_data.sql` (edit the folder path) → `03_views.sql` → `04_analysis_queries.sql`.

#### 4. Power BI
Open `powerbi/India China Import Analytics.pbip` in Power BI Desktop, set the **DataFolder** parameter to your
`data\processed` folder, and click **Refresh**. Full steps: [docs/POWERBI_GUIDE.md](docs/POWERBI_GUIDE.md).

---

## Methods

**Data preparation.** 225 TradeStat reports (25 commodities × 9 countries). Checks: no duplicates, no negatives,
every series covers 82 months. TradeStat leaves out months with no trade, so 12 such months (fertilisers from Vietnam and
Hong Kong) were added as 0. Validation: monthly China values for FY 2025-26 add up to TradeStat's annual figures (max difference US$ 0.02 mn).

**Forecasting.** Target: monthly imports from China per commodity, on `log(1 + value)`.
- *Seasonal Naive* (baseline): same month last year.
- *SARIMA*(p,1,q)(P,1,Q)₁₂ with p, q, P, Q ∈ {0, 1}; order chosen by AIC per commodity.
- *Prophet*: yearly seasonality, 80% intervals.
- *LightGBM*: one global model for all 25 series; features = lag 12, lag 13, lag 24, mean of lags 12–23, month, time index, commodity; quantile regression for the 80% interval. Using only lags ≥ 12 lets it forecast all 12 months directly.

Back-test: train Jan 2020 – Oct 2025, test Nov 2025 – Oct 2026. Metrics: WAPE, sMAPE, RMSE.
The model with the lowest sMAPE per commodity is used for the final forecast (re-trained on all data).

| Model | WAPE | Avg sMAPE | Best for |
|---|---|---|---|
| SARIMA | **20.8%** | 22.3% | 11 commodities |
| Prophet | 21.4% | 23.4% | 3 |
| LightGBM | 21.7% | **20.5%** | 10 |
| Seasonal Naive (baseline) | 24.6% | 25.1% | 1 |

## Limitations
- **9 suppliers, not the world.** Shares are within the 9 tracked countries; a fall in China's share could also be a shift to a country not tracked here.
- **Values, not volumes.** US$ values mix price and quantity changes; TradeStat's monthly country reports do not give quantities for most of these commodities.
- **Recent months are provisional** and may be revised by DGCI&S.
- **Model selection uses the back-test period**, so the combined error of the chosen models (WAPE 17.7%) is optimistic. The per-model figures above are a fair comparison.
- **Policy shocks are not in the models.** Export curbs (e.g. on fertilisers or rare-earth magnets) or tariff changes can move imports far outside the forecast range.

## Source
TradeStat, Department of Commerce, Ministry of Commerce & Industry, Government of India: https://tradestat.commerce.gov.in/ (FTSPCC, data up to Oct 2026, last updated 30 Nov 2026).
