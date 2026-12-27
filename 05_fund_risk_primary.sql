-- analysis.fund_risk_primary source

CREATE OR REPLACE VIEW analysis.fund_risk_primary
AS WITH primary_funds AS (
         SELECT f.product_type,
            f.fund_key,
            f.secid,
            f.name,
            f.ticker,
            f.m_category,
            r.portfolio_risk_score,
            r.portfolio_risk_score_date
           FROM analysis.etfs f
             LEFT JOIN clean.etf r ON f.secid::text = r.secid::text
        UNION ALL
         SELECT f.product_type,
            f.fund_key,
            f.secid,
            f.name,
            f.ticker,
            f.m_category,
            r.portfolio_risk_score,
            r.portfolio_risk_score_date
           FROM analysis.mutual_funds f
             LEFT JOIN clean.us_mf r ON f.secid::text = r.secid::text
        )
 SELECT product_type,
    fund_key,
    secid,
    name,
    ticker,
    m_category,
    portfolio_risk_score,
    portfolio_risk_score_date,
        CASE
            WHEN portfolio_risk_score IS NULL THEN 'Missing'::text
            WHEN portfolio_risk_score_date IS NULL OR portfolio_risk_score_date < '2023-03-31'::date THEN 'Legacy Methodology'::text
            WHEN round(portfolio_risk_score::numeric) < 24::numeric THEN 'Conservative'::text
            WHEN round(portfolio_risk_score::numeric) < 48::numeric THEN 'Moderate'::text
            WHEN round(portfolio_risk_score::numeric) < 79::numeric THEN 'Aggressive'::text
            WHEN round(portfolio_risk_score::numeric) < 100::numeric THEN 'Very Aggressive'::text
            WHEN round(portfolio_risk_score::numeric) <= 200::numeric THEN 'Extreme Risk'::text
            ELSE 'Extrapolated Extreme Risk'::text
        END AS risk_category,
    (product_type || '|'::text) || fund_key AS product_fund_key
   FROM primary_funds;