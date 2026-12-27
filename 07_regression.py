"""
FundScope stage 7: regression on US mutual funds (one row per fund).
Question: within a Morningstar category, is a higher fee associated with a lower 3-year return,
after controlling for active/passive, fund size, turnover and manager tenure?
Associations in one snapshot only. Not causal, not a forecast, not investment advice.

Run:  python 07_regression.py
"""
import os
import numpy as np
import pandas as pd
import statsmodels.formula.api as smf
from sqlalchemy import create_engine
from statsmodels.stats.outliers_influence import variance_inflation_factor
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


# ---- 2. load: one row per fund, current, no fee outliers, fee and 3y return present ----
sql = """
SELECT fund_key, COALESCE(firm_name,'Unknown') AS firm, morningstar_category AS category, management_style AS style,
       net_expense_ratio_pct AS fee, ret_3y_ann_pct AS ret3y,
       fund_size, turnover_ratio_pct AS turnover, manager_tenure_longest_yrs AS tenure
FROM analysis.mutual_funds
WHERE is_current AND NOT fee_outlier
  AND net_expense_ratio_pct IS NOT NULL AND ret_3y_ann_pct IS NOT NULL
  AND morningstar_category IS NOT NULL
"""
df = pd.read_sql(sql, engine)
for c in ["fee", "ret3y", "fund_size", "turnover", "tenure"]:
    df[c] = pd.to_numeric(df[c], errors="coerce")
print("Funds loaded:", len(df))

# keep categories with at least 40 funds (same rule as the SQL)
big = df["category"].value_counts()
df = df[df["category"].isin(big[big >= 40].index)].copy()
df["log_size"] = np.log(df["fund_size"].where(df["fund_size"] > 0))
df["passive"] = (df["style"] == "Passive").astype(float).where(df["style"].notna())
print("Funds in categories with 40+ funds:", len(df), "| categories:", df["category"].nunique())

# ---- 3. models (category fixed effects, standard errors clustered by fund firm) ----
def fit(formula, data):
    d = data.dropna(subset=[v for v in ["ret3y","fee","passive","log_size","turnover","tenure"]
                            if v in formula])
    m = smf.ols(formula, data=d).fit(cov_type="cluster",
                                     cov_kwds={"groups": pd.factorize(d["firm"])[0]})
    return m, d

specs = {
 "M1 fee only":              "ret3y ~ fee + C(category)",
 "M2 + passive":             "ret3y ~ fee + passive + C(category)",
 "M3 + size":                "ret3y ~ fee + passive + log_size + C(category)",
 "M4 + turnover, tenure":    "ret3y ~ fee + passive + log_size + turnover + tenure + C(category)",
}
rows, models = [], {}
for name, f in specs.items():
    m, d = fit(f, df)
    models[name] = (m, d)
    ci = m.conf_int().loc["fee"]
    rows.append({"model": name, "n_funds": int(m.nobs),
                 "fee_coef": m.params["fee"], "ci_low": ci[0], "ci_high": ci[1],
                 "p_value": m.pvalues["fee"], "r_squared": m.rsquared})
res = pd.DataFrame(rows).round(3)
print("\n=== Effect of +1 percentage point of annual fee on 3-year annualized return (pct points) ===")
print(res.to_string(index=False))

print("\n=== Full coefficients for M4 (category dummies hidden) ===")
m4, d4 = models["M4 + turnover, tenure"]
keep = [i for i in m4.params.index if not i.startswith("C(")]
print(pd.DataFrame({"coef": m4.params[keep], "p": m4.pvalues[keep]}).round(3))

# ---- 4. diagnostics ----
print("\n=== VIF (above ~5 means overlapping predictors) ===")
X = d4[["fee", "passive", "log_size", "turnover", "tenure"]].assign(const=1.0)
print(pd.Series([variance_inflation_factor(X.values, i) for i in range(X.shape[1] - 1)],
                index=X.columns[:-1]).round(2))

infl = m4.get_influence()
cook = infl.cooks_distance[0]
print("\nFunds with Cook's distance > 4/n:", int((cook > 4 / len(cook)).sum()), "of", len(cook))
# robustness: refit M4 after dropping the 1% most extreme 3y returns
lo, hi = d4["ret3y"].quantile([0.01, 0.99])
m4r, _ = fit(specs["M4 + turnover, tenure"], d4[d4["ret3y"].between(lo, hi)])
print("M4 fee coef, trimmed 1%% tails: %.3f (p=%.3f) vs full %.3f" %
      (m4r.params["fee"], m4r.pvalues["fee"], m4.params["fee"]))

# ---- 5. per-category fee slope ----
per = []
for cat, g in d4.groupby("category"):
    s = smf.ols("ret3y ~ fee", data=g).fit(cov_type="HC3")
    per.append({"category": cat, "n": len(g), "slope": s.params["fee"], "p": s.pvalues["fee"]})
per = pd.DataFrame(per).sort_values("slope").round(3)
print("\n=== Fee slope within each category ===")
print(per.to_string(index=False))

# ---- 5b. within-category R2: how much of the return gaps INSIDE a category the model explains ----
def within_r2(model, data):
    base = smf.ols("ret3y ~ C(category)", data=data).fit()
    return 1 - model.ssr / base.ssr
print("\n=== Within-category R2 (share of within-category return differences explained) ===")
for name, (m, d) in models.items():
    print("%-24s %.3f   (raw R2 incl. category dummies: %.3f)" % (name, within_r2(m, d), m.rsquared))

# ---- 5c. robustness: drop leveraged / inverse / hedged style categories ----
M4 = specs["M4 + turnover, tenure"]
odd = df["category"].str.contains("Leveraged|Inverse|Trading|Hedged|Volatility|Long-Short|Option", case=False)
print("\nDropping %d funds in %d leveraged/inverse/hedged-type categories" %
      (odd.sum(), df.loc[odd, "category"].nunique()))
m_ex, d_ex = fit(M4, df[~odd])

# ---- 5d. equity vs bond vs allocation ----
def grp(c):
    if any(k in c for k in ["Bond", "Muni", "Loan", "Fixed Income", "Ultrashort"]): return "Bond"
    if any(k in c for k in ["Allocation", "Target-Date", "Target Date"]): return "Allocation"
    return "Equity & other"
df["group"] = df["category"].map(grp)
rows2 = []
def add_row(label, m, d):
    ci = m.conf_int().loc["fee"]
    rows2.append({"sample": label, "n_funds": int(m.nobs), "n_categories": d["category"].nunique(),
                  "fee_coef": m.params["fee"], "ci_low": ci[0], "ci_high": ci[1],
                  "p_value": m.pvalues["fee"], "within_r2": within_r2(m, d)})
add_row("All categories (M4)", m4, d4)
add_row("Excl. leveraged/inverse/hedged (M4)", m_ex, d_ex)
for g, sub in df.groupby("group"):
    if sub["category"].nunique() >= 3 and len(sub) >= 150:
        mg, dg = fit(M4, sub)
        add_row(g + " only (M4)", mg, dg)
findings = pd.DataFrame(rows2).round(3)
print("\n=== Fee effect by sample (M4 spec; +1 pp fee -> change in 3y annualized return, pct pts) ===")
print(findings.to_string(index=False))

# ---- 6. save outputs (aggregates only, safe to publish after checking licence) ----
OUT = ROOT / "results"; OUT.mkdir(exist_ok=True)
res.to_csv(OUT / "regression_summary.csv", index=False)
per.to_csv(OUT / "fee_slope_by_category.csv", index=False)
findings.to_csv(OUT / "findings_table.csv", index=False)

fig, ax = plt.subplots(figsize=(8, 6))
p = per.sort_values("slope", ascending=False)
ax.barh(p["category"].str.replace("US Fund ", ""), p["slope"],
        color=["#1f6f8b" if s < 0 else "#c0562b" for s in p["slope"]])
ax.axvline(0, color="black", lw=0.8)
ax.set_xlabel("Change in 3-yr annualized return (pct pts) per +1 pt of fee")
ax.set_title("Fee vs 3-year return, within category (US mutual funds, one snapshot)")
plt.tight_layout(); plt.savefig(OUT / "fee_slope_by_category.png", dpi=150)
print("\nSaved to " + str(OUT))