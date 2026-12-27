-- analysis.all_funds source

CREATE OR REPLACE VIEW analysis.all_funds
AS SELECT mutual_funds.product_type,
    mutual_funds.fund_key,
    mutual_funds.secid,
    mutual_funds.name,
    mutual_funds.ticker,
    mutual_funds.firm_name,
    mutual_funds.m_category,
    mutual_funds.management_style,
    mutual_funds.medalist_rating,
    mutual_funds.inception_date,
    mutual_funds.return_date,
    mutual_funds.net_assets,
    mutual_funds.net_expense_ratio_pct,
    mutual_funds.ret_3y_ann_pct,
    mutual_funds.is_current,
    mutual_funds.fee_outlier
   FROM analysis.mutual_funds
UNION ALL
 SELECT etfs.product_type,
    etfs.fund_key,
    etfs.secid,
    etfs.name,
    etfs.ticker,
    etfs.firm_name,
    etfs.m_category,
    etfs.management_style,
    etfs.medalist_rating,
    etfs.inception_date,
    etfs.return_date,
    etfs.net_assets,
    etfs.net_expense_ratio_pct,
    etfs.ret_3y_ann_pct,
    etfs.is_current,
    etfs.fee_outlier
   FROM analysis.etfs
UNION ALL
 SELECT money_market_funds.product_type,
    money_market_funds.fund_key,
    money_market_funds.secid,
    money_market_funds.name,
    money_market_funds.ticker,
    money_market_funds.firm_name,
    money_market_funds.m_category,
    NULL::text AS management_style,
    money_market_funds.medalist_rating,
    money_market_funds.inception_date,
    money_market_funds.return_date,
    money_market_funds.net_assets,
    money_market_funds.net_expense_ratio_pct,
    NULL::numeric AS ret_3y_ann_pct,
    money_market_funds.is_current,
    money_market_funds.fee_outlier
   FROM analysis.money_market_funds;