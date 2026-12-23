# Power BI guide

The report is a **Power BI Project** (`.pbip`): the data model and the report are stored as text files
(TMDL + PBIR), so they work with Git. Power BI Desktop opens it like a normal `.pbix`.

## Open the report (first time)

1. **Get the data files.** Run `notebooks/01_data_preparation.ipynb` and `03_forecasting.ipynb` once, so that
   `data/processed/` contains 6 CSV files: `dim_commodity`, `dim_country`, `dim_date`, `fact_imports`,
   `fact_forecast`, `model_metrics`. (They are already included in the repo, so this step is optional.)
2. **Open** `powerbi/India China Import Analytics.pbip` in Power BI Desktop (free, Microsoft Store or microsoft.com).
3. **Point it at your data folder.** The project opens without data. Go to **Home → Transform data → Edit parameters**
   and set **DataFolder** to the full path of your `data\processed` folder, for example
   `C:\Users\you\Documents\india-china-import-analytics\data\processed`.
   *Tip:* if you put the project at `C:\india-china-import-analytics`, the default path already works.
4. Click **Apply changes**, then **Refresh**. All 5 pages fill with data.
5. Save (Ctrl + S). Power BI keeps the project format.

## If Power BI Desktop won't open the project

| Message / problem | Fix |
|---|---|
| "This file uses a format that isn't supported" / PBIR error | Update Power BI Desktop to a 2025 or later version. On older versions turn on **File → Options → Preview features → Power BI Project (.pbip) save option** and **Store reports using enhanced metadata format (PBIR)**, then restart. |
| "Could not find file …dim_commodity.csv" | The **DataFolder** parameter is wrong (step 3). Check that the folder contains the 6 CSVs. |
| Visuals show "Something's wrong with one or more fields" | Refresh the data first. If one visual still fails, delete it; the rest of the report is not affected. |
| Numbers look 1000× too big or small | Check your Windows decimal separator; the queries read the CSVs with the en-US culture, so this should not happen. |

## Report pages

| Page | What it shows |
|---|---|
| **Overview** | 4 KPIs (latest 12 months, growth, China share, 12-month forecast), monthly trend with forecast, imports by financial year, top commodities. Sector slicer. |
| **China Dependency** | China's share of the 9 suppliers by commodity and sector, plus a detail table. Defaults to **FY 2025-26** (page filter; change it in the Filters pane). |
| **Supplier Shift** | Supplier-group shares per financial year and as a rolling 12-month trend; country trends. Sector + commodity slicers. |
| **Commodity Deep Dive** | KPIs, monthly trend by supplier group, seasonality (Apr → Mar), financial-year table for the selected commodity. |
| **Forecast** | Actual vs back-test vs forecast with 80% interval; model accuracy by model and by commodity. |

## Data model

Star schema, all relationships single-direction, many-to-one:

```
Calendar ──┐                ┌── Country
           ├── Imports ─────┤
Commodity ─┘                └
Calendar ──┬── Forecast ── Commodity
Commodity ─┴── Model Metrics
```

Measures live in the `_Measures` table, in 5 display folders:

| Folder | Measures |
|---|---|
| 1 Imports | Imports (US$ Mn / US$ Bn / Rs Cr), China Imports, All 9 Suppliers |
| 2 Share | China Share %, Supplier Share %, Supplier Share R12M % |
| 3 Growth | Imports PY, YoY %, China YoY %, Rolling 12M |
| 4 Latest | China L12M, China Prev L12M, China L12M Growth %, China Share L12M %, Latest Data Month |
| 5 Forecast | Forecast (+ lower/upper), Backtest Forecast, Forecast Next 12M, Expected Growth %, Best Model sMAPE, Avg sMAPE, Commodities Won |

**Why no time-intelligence functions?** The calendar has one row per month, and DAX functions like
`SAMEPERIODLASTYEAR` need a daily date table. The year-on-year and rolling measures use a `Month Index`
column (year × 12 + month) instead. For example, last year's value is the same months shifted by 12:

```dax
Imports PY (US$ Mn) =
VAR _months = VALUES ( 'Calendar'[Month Index] )
RETURN
    CALCULATE (
        [Imports (US$ Mn)],
        REMOVEFILTERS ( 'Calendar' ),
        TREATAS ( SELECTCOLUMNS ( _months, "MonthIndex", 'Calendar'[Month Index] - 12 ), 'Calendar'[Month Index] )
    )
```

The "Latest" measures always use the last 12 months of actual data, whatever date filter is applied, so the KPI
cards stay meaningful.

## Optional: read from MySQL instead of the CSV files

1. Install **MySQL Connector/NET** (needed by Power BI for MySQL).
2. In **Transform data**, open each table's query and replace the first two steps with, e.g. for `Commodity`:
   ```m
   Source = MySQL.Database("localhost", "india_china_trade", [ReturnSingleDatabase = true]),
   Promoted = Source{[Schema = "india_china_trade", Item = "dim_commodity"]}[Data],
   ```
   The table names in MySQL are the same as the CSV file names. Keep the remaining steps (types, renames).
3. Refresh. Power BI asks for your MySQL user and password once.
