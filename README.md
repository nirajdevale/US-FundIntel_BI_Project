# FundIntel

### Fund Intelligence & Investment Analytics | PostgreSQL · Python (statsmodels) · Power BI (DAX)

**Question:** within a fund category, do higher-fee US funds earn lower returns, and does the relationship survive controls and robustness checks?

FundScope takes three institutional-access extracts (US mutual funds, ETFs, money market funds; 12,325 funds, snapshot 13 Nov 2026) through a layered PostgreSQL pipeline, estimates the fee–return relationship with a fixed-effects regression, and reports it in a Power BI report whose measures are reconciled to the SQL layer.

> **Data note.** Source data comes from a licensed commercial fund database accessed through institutional access. Raw data is not redistributed, per the provider's licence terms, and is not in this repository. Schema, code, methodology and findings are original work.

## Result

Across **4,217 US mutual funds in 44 categories**, a 1 percentage point higher net expense ratio is associated with a **0.69 pp lower annualized 3-year return** within category (95% CI −1.18 to −0.20; category fixed effects; firm-clustered standard errors).

| Sample | Funds | Fee coefficient (pp) | 95% CI | Within-category R² |
|---|---|---|---|---|
| All categories | 4,217 | −0.69 | −1.18 to −0.20 | 0.037 |
| Excl. leveraged / inverse / hedged | 4,131 | −0.69 | −1.19 to −0.19 | 0.040 |
| Equity and other | 2,576 | −1.13 | −1.82 to −0.44 | 0.043 |
| Bond | 1,149 | −0.15 | −0.50 to +0.20 | 0.056 |
| Allocation | 492 | +0.19 | −0.57 to +0.95 | 0.105 |

- The effect is concentrated in equity categories. It is not distinguishable from zero in bond or allocation categories.
- Returns are net of fees, so an equity coefficient near −1 is consistent with high-fee funds not recovering their cost through higher gross performance (gross returns are not in the data, so this is not tested).
- Fee and controls explain about 4% of within-category return variation. The raw R² of 0.73 is almost entirely category dummies and is not reported as explanatory power.
- Passive funds show about +0.7 pp higher return than active funds in the same category after controls (p = 0.03).
- 37 of 44 per-category fee slopes are negative; 15 are significant at 5%, all negative. With 44 tests, about two false positives would be expected by chance.

Supporting SQL results (categories with at least 40 funds): cheapest fee quartile beat the priciest on median 3-year return in 18 of 20 categories; fee and 3-year return correlated negatively in 17 of 20; passive beat active on median 3-year return in 7 of 8.

These are associations in a single snapshot. Not causal, not a forecast, not investment advice.

## Pipeline

```
Source extracts -> raw tables -> clean schema -> analysis views (grain: one row per fund)
   -> SQL analysis -> Python regression + diagnostics -> results/ (aggregates)
   -> Power BI (DAX measures reconciled to SQL)
```

## Engineering and modelling decisions

| Decision | Why |
|---|---|
| **Grain fixed at one row per fund.** Mutual funds carry several share classes, so a primary class is selected with `ROW_NUMBER() OVER (PARTITION BY fund_key ORDER BY oldest-flag, inception, net assets)` | Prevents double-counted funds and share-class-weighted statistics. 20,708 share-class rows resolve to 6,226 funds |
| **Layered schemas** (raw untouched, `clean` for typing, `analysis` for flags and grain). Views use `CREATE OR REPLACE` and are re-runnable | Auditable lineage; raw data is never modified |
| **Defensive typing.** Numerics cast through text with a regex guard; blanks to NULL; `DD-MM-YYYY` text parsed to dates; comma-formatted numbers normalised | Source mixed units, separators and blank strings |
| **Flag, don't delete.** `is_current` and `fee_outlier` (fee < 0 or > 5) are columns; NULL fee means a NULL flag, so filters use `IS NOT TRUE` | Keeps exclusions explicit and reproducible |
| **Fund-level vs class-level assets.** `fund_size` for fund totals, never a sum of class `net_assets` | Avoids multiplying fund assets by class count |
| **Category fixed effects, firm-clustered covariance** | Compares funds only within category; errors correlated within a fund family |
| **Four nested specifications** (fee, + passive, + log size, + turnover and tenure) | Shows how the coefficient moves as controls enter (−1.22 to −0.69) |
| **Within-category R²** computed against a category-only baseline | Reports explanatory power net of category effects |

## Techniques by layer

| Layer | Used |
|---|---|
| **SQL (PostgreSQL)** | CTEs, window functions (`ROW_NUMBER`, `RANK`, `NTILE`, `SUM() OVER`), `PERCENTILE_CONT`, `CORR`, conditional aggregation, views, `LEFT JOIN` rewrite of a correlated `EXISTS` (37.6 s to 0.03 s) |
| **Python** | pandas, SQLAlchemy, statsmodels (OLS, cluster-robust covariance), matplotlib; credentials loaded from `.env` |
| **Statistics** | Fixed effects, clustered inference, VIF (all ≤ 1.27), Cook's distance, tail-trimmed refit, subsample re-estimation (ex-leveraged, equity / bond / allocation), multiple-testing context |
| **Power BI / DAX** | Measures with `CALCULATE`, filter context, `SUMX` over a `FILTER`ed table with `VAR` (asset-weighted fee), medians; SQL view for fee quartiles; slicers driving comparisons within category |

## Validation and reconciliation

- Row counts reconciled at each layer (raw to clean to view); remaining gaps are documented, not hidden.
- DAX measures were tested against SQL: median fee 0.75, median 3-year return 13.84 over 6,212 funds, and Large Blend fee-quartile and active/passive gaps of 2.96 and 1.88, matching the SQL results exactly.
- Differences between queries traced to their cause (for example, how a NULL outlier flag is treated) instead of being forced to match.

## Dashboard

Four-page Power BI report: universe overview, mutual funds (including the regression results table), ETFs and money market funds. Category and firm slicers let a reader compare like with like. The `.pbix` is kept private because it embeds licensed fund-level data; screenshots below.

![Universe overview](docs/images/overview.png)
![Mutual funds and regression results](docs/images/mutual_funds.png)
![Money Market funds](docs/images/mm.png)
![ETF](docs/images/etf.png)

## Limitations

Single snapshot; survivorship bias; each fund represented by its oldest share class; no benchmark returns; association, not causation. Full list in [docs/METHODOLOGY_AND_LIMITATIONS.md](docs/METHODOLOGY_AND_LIMITATIONS.md). Column definitions in [docs/DATA_DICTIONARY.md](docs/DATA_DICTIONARY.md).

## Repository

```
SQL/        numbered scripts: rename, profile, clean, analysis views, market overview,
            value analysis, fee quartiles, risk view
Python/     07_regression.py (statsmodels) and risk-score preparation and validation scripts
Power BI/   report export (the .pbix itself is kept private)
results/    aggregate outputs only (regression summary, findings table, slopes, chart)
docs/       data dictionary, methodology and limitations, dashboard screenshots
Data/       empty by design, see Data/README.md
```

## Reproducing

Requires your own licensed extracts with the same fields. Load them into PostgreSQL, run `SQL/` in numeric order, copy `.env.example` to `.env` and set `DATABASE_URL`, then `pip install -r requirements.txt` and `python Python/07_regression.py`.

## Disclaimer

Independent educational and portfolio project. Analytical and demonstration purposes only; not investment advice or a recommendation to buy or sell any instrument.
