-- analysis.money_market_funds source

CREATE OR REPLACE VIEW analysis.money_market_funds
AS SELECT product_type,
    fund_key,
    share_class_count,
    primary_share_rule,
    secid,
    fundid,
    name,
    ticker,
    firm_name,
    m_category,
    medalist_rating,
    inception_date,
    return_date,
    net_assets,
    fund_size,
    yield_7d_pct,
    yield_7d_gross_pct,
    yield_7d_unsubsidized_pct,
    yield_12m_pct,
    net_expense_ratio_pct,
    gross_expense_ratio_pct,
    prospectus_net_expense_ratio_pct,
    return_date >= '2026-11-12'::date AS is_current,
    net_expense_ratio_pct < 0::numeric OR net_expense_ratio_pct > 5::numeric AS fee_outlier
   FROM ( SELECT 'money_market'::text AS product_type,
            r.fund_key,
            r.share_class_count,
                CASE
                    WHEN r.oldest_share_class::text = 'Yes'::text THEN 'flagged_oldest'::text
                    WHEN r.share_class_count = 1 THEN 'only_share_class'::text
                    ELSE 'fallback_earliest_inception'::text
                END AS primary_share_rule,
            r.secid,
            r.fundid,
            r.name,
            r.ticker,
            r.firm_name,
            r.m_category,
            r.m_medalist_rating AS medalist_rating,
            r.inception_date,
            r.return_date_daily AS return_date,
            r.net_assets_share_class_base_currency AS net_assets,
            r.fund_size_base_currency AS fund_size,
                CASE
                    WHEN replace(replace(btrim(r.c_7_day_yield::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.c_7_day_yield::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS yield_7d_pct,
                CASE
                    WHEN replace(replace(btrim(r.c_7_day_gross_yield::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.c_7_day_gross_yield::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS yield_7d_gross_pct,
                CASE
                    WHEN replace(replace(btrim(r.c_7_day_unsubsidized_yield::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.c_7_day_unsubsidized_yield::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS yield_7d_unsubsidized_pct,
                CASE
                    WHEN replace(replace(btrim(r.c_12_mo_yield::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.c_12_mo_yield::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS yield_12m_pct,
                CASE
                    WHEN replace(replace(btrim(r.annual_report_net_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.annual_report_net_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS net_expense_ratio_pct,
                CASE
                    WHEN replace(replace(btrim(r.annual_report_gross_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.annual_report_gross_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS gross_expense_ratio_pct,
                CASE
                    WHEN replace(replace(btrim(r.prospectus_net_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.prospectus_net_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS prospectus_net_expense_ratio_pct
           FROM ( SELECT m.name,
                    m.ticker,
                    m.return_date_daily,
                    m.c_7_day_yield,
                    m.c_7_day_yield_date,
                    m.m_category_group,
                    m.m_category,
                    m.us_category_group,
                    m.firm_name,
                    m.branding_name,
                    m.inception_date,
                    m.manager_tenure_longest,
                    m.manager_tenure_average,
                    m.m_index,
                    m.index_family_id,
                    m.index_family_name,
                    m.primary_prospectus_benchmark,
                    m.primary_prospectus_benchmark_id,
                    m.primary_prospectus_benchmark_inception_date,
                    m.net_assets_date,
                    m.net_assets_share_class_base_currency,
                    m.fund_size_date,
                    m.fund_size_base_currency,
                    m.holding_of_an_investment,
                    m.oldest_share_class,
                    m.c_12_mo_yield_date,
                    m.c_12_mo_yield,
                    m.yield_12_month_at_market_price,
                    m.yield_12_month_at_market_price_end_date,
                    m.latest_dividend_date,
                    m.latest_dividend_base_currency,
                    m.latest_dividend_nav_base_currency,
                    m.share_split,
                    m.latest_capital_gain_date,
                    m.latest_capital_gain_base_currency,
                    m.latest_capital_gain_nav_base_currency,
                    m.latest_capital_gain_date_long_term,
                    m.latest_capital_gain_long_term_base_currency,
                    m.latest_capital_gain_date_middle_term,
                    m.latest_capital_gain_middle_term_base_currency,
                    m.latest_capital_gain_date_short_term,
                    m.latest_capital_gain_short_term_base_currency,
                    m.latest_roc_date,
                    m.latest_roc_base_currency,
                    m.annual_report_net_expense_ratio,
                    m.annual_report_ongoing_charge,
                    m.annual_report_ongoing_charge_date,
                    m.annual_report_gross_expense_ratio,
                    m.prospectus_net_expense_ratio,
                    m.prospectus_gross_expense_ratio,
                    m.prospectus_objective,
                    m.share_class_type,
                    m.secid,
                    m.performanceid,
                    m.fundid,
                    m.cusip,
                    m.performance_data_ready,
                    m.price_data_ready,
                    m.operations_data_ready,
                    m.portfolio_data_ready,
                    m.note_effective_date,
                    m.c_7_day_gross_yield,
                    m.c_7_day_gross_yield_date,
                    m.c_7_day_unsubsidized_yield,
                    m.c_7_day_unsubsidized_yield_date,
                    m.c_30_day_unsubsidized_sec_yield,
                    m.c_30_day_unsubsidized_sec_yield_date,
                    m.strategy_name,
                    m.strategyid,
                    m.strategy_provider_company,
                    m.annual_report_adjusted_expense_ratio,
                    m.prospectus_adjusted_expense_ratio,
                    m.m_medalist_rating_disclosures_type,
                    m.m_medalist_rating,
                    m.m_medalist_rating_parent_pillar,
                    m.m_medalist_rating_people_pillar,
                    m.m_medalist_rating_process_pillar,
                    m.m_medalist_rating_price_pillar,
                    m.m_medalist_rating_performance_pillar,
                    m.m_category_group_id,
                    m.trailing_12_month_distribution_rate_end_date,
                    m.trailing_12_month_distribution_rate,
                    COALESCE(NULLIF(btrim(m.fundid::text), ''::text), btrim(m.secid::text)) AS fund_key,
                    count(*) OVER (PARTITION BY (COALESCE(NULLIF(btrim(m.fundid::text), ''::text), btrim(m.secid::text)))) AS share_class_count,
                    row_number() OVER (PARTITION BY (COALESCE(NULLIF(btrim(m.fundid::text), ''::text), btrim(m.secid::text))) ORDER BY (COALESCE(m.oldest_share_class::text = 'Yes'::text, false)) DESC, m.inception_date, m.net_assets_share_class_base_currency DESC NULLS LAST, m.secid) AS rn
                   FROM clean.money_market m
                  WHERE NULLIF(btrim(m.secid::text), ''::text) IS NOT NULL) r
          WHERE r.rn = 1) b;