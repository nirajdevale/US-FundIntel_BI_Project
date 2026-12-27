-- analysis.etfs source

CREATE OR REPLACE VIEW analysis.etfs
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
    us_category_group,
    strategy_raw,
    management_style,
    strategic_beta,
    medalist_rating,
    star_rating,
    inception_date,
    return_date,
    net_assets,
    net_expense_ratio_pct,
    gross_expense_ratio_pct,
    adjusted_expense_ratio_pct,
    market_price,
    avg_daily_volume_3m,
    prem_disc_12m_avg_pct,
    ret_ytd_pct,
    ret_1y_pct,
    ret_3y_ann_pct,
    ret_5y_ann_pct,
    risk_score,
    turnover_ratio_pct,
    manager_tenure_longest_yrs,
    manager_tenure_avg_yrs,
    exchange,
    listing_date,
    return_date >= '2026-11-12'::date AS is_current,
    net_expense_ratio_pct < 0::numeric OR net_expense_ratio_pct > 5::numeric AS fee_outlier,
    (EXISTS ( SELECT 1
           FROM clean.us_mf mf
          WHERE NULLIF(btrim(mf.fundid::text), ''::text) = b.fund_key)) AS also_in_mutual_funds
   FROM ( SELECT 'etf'::text AS product_type,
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
            r.us_category_group,
            r.active_passive_strategy_type AS strategy_raw,
                CASE
                    WHEN r.active_passive_strategy_type::text ~~ 'Active%'::text THEN 'Active'::text
                    WHEN r.active_passive_strategy_type::text ~~ 'Passive%'::text THEN 'Passive'::text
                    ELSE NULL::text
                END AS management_style,
            r.strategic_beta,
            r.m_medalist_rating AS medalist_rating,
                CASE
                    WHEN replace(replace(btrim(r.m_rating_overall::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.m_rating_overall::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS star_rating,
            r.inception_date,
            r.return_date_daily AS return_date,
            r.net_assets_share_class_base_currency AS net_assets,
                CASE
                    WHEN replace(replace(btrim(r.annual_report_net_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.annual_report_net_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS net_expense_ratio_pct,
                CASE
                    WHEN replace(replace(btrim(r.annual_report_gross_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.annual_report_gross_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS gross_expense_ratio_pct,
                CASE
                    WHEN replace(replace(btrim(r.annual_report_adjusted_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.annual_report_adjusted_expense_ratio::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS adjusted_expense_ratio_pct,
                CASE
                    WHEN replace(replace(btrim(r.market_price_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.market_price_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS market_price,
                CASE
                    WHEN replace(replace(btrim(r.avg_daily_volume_3_mo::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.avg_daily_volume_3_mo::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS avg_daily_volume_3m,
                CASE
                    WHEN replace(replace(btrim(r.prem_disc_12_mo_avg::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.prem_disc_12_mo_avg::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS prem_disc_12m_avg_pct,
                CASE
                    WHEN replace(replace(btrim(r.total_ret_ytd_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.total_ret_ytd_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS ret_ytd_pct,
                CASE
                    WHEN replace(replace(btrim(r.total_ret_1_yr_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.total_ret_1_yr_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS ret_1y_pct,
                CASE
                    WHEN replace(replace(btrim(r.total_ret_annlzd_3_yr_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.total_ret_annlzd_3_yr_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS ret_3y_ann_pct,
                CASE
                    WHEN replace(replace(btrim(r.total_ret_annlzd_5_yr_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.total_ret_annlzd_5_yr_daily_base_currency::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS ret_5y_ann_pct,
                CASE
                    WHEN replace(replace(btrim(r.portfolio_risk_score::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.portfolio_risk_score::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS risk_score,
                CASE
                    WHEN replace(replace(btrim(r.turnover_ratio::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.turnover_ratio::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS turnover_ratio_pct,
                CASE
                    WHEN replace(replace(btrim(r.manager_tenure_longest::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.manager_tenure_longest::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS manager_tenure_longest_yrs,
                CASE
                    WHEN replace(replace(btrim(r.manager_tenure_average::text), ','::text, ''::text), '%'::text, ''::text) ~ '^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$'::text THEN replace(replace(btrim(r.manager_tenure_average::text), ','::text, ''::text), '%'::text, ''::text)::numeric
                    ELSE NULL::numeric
                END AS manager_tenure_avg_yrs,
            NULLIF(btrim(r.exchange::text), ''::text) AS exchange,
            r.listing_date
           FROM ( SELECT m.name,
                    m.ticker,
                    m.isin,
                    m.m_category_broad_group,
                    m.m_category_group,
                    m.m_category,
                    m.global_category,
                    m.primary_share,
                    m.investment_area,
                    m.m_rating_overall,
                    m.us_category_group,
                    m.broad_theme,
                    m.theme,
                    m.sub_theme,
                    m.domicile,
                    m.fund_legal_structure,
                    m.equity_style_box_long,
                    m.fixed_income_surveyed_style_box,
                    m.firm_name,
                    m.branding_name,
                    m.m_category_group_id,
                    m.active_passive_strategy_type,
                    m.inception_date,
                    m.manager_tenure_longest,
                    m.manager_tenure_average,
                    m.strategic_beta,
                    m.strategic_beta_group,
                    m.index_selection,
                    m.index_weighting,
                    m.net_assets_date,
                    m.net_assets_share_class_base_currency,
                    m.shares_outstanding_date,
                    m.shares_outstanding,
                    m.holding_of_an_investment,
                    m.oldest_share_class,
                    m.c_12_mo_yield_date,
                    m.c_12_mo_yield,
                    m.yield_12_month_at_market_price,
                    m.yield_12_month_at_market_price_end_date,
                    m.total_distribution_rate_nav,
                    m.last_distribution_inc_capgns_roc,
                    m.last_distribution_inc_capgns_roc_date,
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
                    m.portfolio_date,
                    m.return_date_daily,
                    m.base_currency,
                    m.market_price_daily_base_currency,
                    m.total_ret_1_day_daily_base_currency,
                    m.total_ret_ytd_daily_base_currency,
                    m.total_ret_1_yr_daily_base_currency,
                    m.total_ret_annlzd_2_yr_daily_base_currency,
                    m.total_ret_annlzd_3_yr_daily_base_currency,
                    m.total_ret_annlzd_5_yr_daily_base_currency,
                    m.prem_disc_12_mo_avg,
                    m.annual_report_net_expense_ratio,
                    m.annual_report_ongoing_charge,
                    m.annual_report_ongoing_charge_date,
                    m.annual_report_gross_expense_ratio,
                    m.prospectus_objective,
                    m.turnover_ratio_date,
                    m.turnover_ratio,
                    m.semi_annual_report_turnover_ratio,
                    m.semi_annual_report_turnover_ratio_date,
                    m.other_sources_turnover_ratio,
                    m.other_sources_turnover_ratio_date,
                    m.unannualized,
                    m.exchange,
                    m.exchange_country,
                    m.avg_daily_volume_3_mo,
                    m.secid,
                    m.performanceid,
                    m.fundid,
                    m.cusip,
                    m.m_index,
                    m.index_family_id,
                    m.index_family_name,
                    m.primary_prospectus_benchmark,
                    m.primary_prospectus_benchmark_id,
                    m.primary_prospectus_benchmark_inception_date,
                    m.s_and_p_dow_jones_benchmark,
                    m.ftse_russell_benchmark,
                    m.performance_data_ready,
                    m.price_data_ready,
                    m.operations_data_ready,
                    m.portfolio_data_ready,
                    m.prospectus_gross_expense_ratio,
                    m.irs_tax_classification,
                    m.prospectus_deferred_tax_expense,
                    m.note_effective_date,
                    m.primary_share_in_market,
                    m.strategy_name,
                    m.strategyid,
                    m.strategy_provider_company,
                    m.m_medalist_rating_disclosures_type,
                    m.m_medalist_rating,
                    m.m_medalist_rating_parent_pillar,
                    m.m_medalist_rating_people_pillar,
                    m.m_medalist_rating_process_pillar,
                    m.m_medalist_rating_price_pillar,
                    m.m_medalist_rating_performance_pillar,
                    m.ranking_eligibility,
                    m.k1_issued,
                    m.target_maturity_bond,
                    m.target_maturity_bond_year,
                    m.currency_tracking_detail,
                    m.currency_hedged,
                    m.currency_hedged_to,
                    m.listing_date,
                    m.delisting_date,
                    m.clean_share_service_fee_arrangement,
                    m.annual_report_adjusted_expense_ratio,
                    m.prospectus_adjusted_expense_ratio,
                    m.most_recent_category_peer_group_name,
                    m.dividend_expense,
                    m.managed_investment_report_availability,
                    m.managed_investment_report_analysis_date,
                    m.portfolio_risk_score_date,
                    m.portfolio_risk_score,
                    COALESCE(NULLIF(btrim(m.fundid::text), ''::text), btrim(m.secid::text)) AS fund_key,
                    count(*) OVER (PARTITION BY (COALESCE(NULLIF(btrim(m.fundid::text), ''::text), btrim(m.secid::text)))) AS share_class_count,
                    row_number() OVER (PARTITION BY (COALESCE(NULLIF(btrim(m.fundid::text), ''::text), btrim(m.secid::text))) ORDER BY (COALESCE(m.oldest_share_class::text = 'Yes'::text, false)) DESC, m.inception_date, m.net_assets_share_class_base_currency DESC NULLS LAST, m.secid) AS rn
                   FROM clean.etf m
                  WHERE NULLIF(btrim(m.secid::text), ''::text) IS NOT NULL) r
          WHERE r.rn = 1) b;