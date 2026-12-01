/*====================================================================
    Layercake.fact_membership_events
    Gold layer - table, keys and intrinsic indexes
====================================================================*/

/*====================================================================
    8. GOLD - facts
    ------------------------------------------------------------------
    NOTE: fact_daily_member_count (the old natural-key headline fact) is
    retired and is deliberately NOT in this baseline. The star detail
    fact fact_daily_member_count_detail covers everything it reported -
    the daily headline is SUM(detail), region rolls up from dim_country,
    grade from dim_membership_grade.
    RPST (MOD-007): segment keys, carried flags and amount measures added
    by change script, copied from silver by
    usp_load_fact_membership_events_segments.
    RPST (MOD-012): the eight amount columns Subs.vwSubsMemberStatuses
    cannot supply dropped by change script (Q-038).
    RPST (MOD-032, REQ-027, ADR-015): local_group_id and
    contact_country_id added by change script, copied from silver.
    country_id is the dim_country row of the member's region BY LOCAL
    GROUP (a reportable group's dim_country_id, else the silver country);
    contact_country_id reaches the own country's regions. No foreign keys.
    RPST (MOD-034, REQ-028, RULE-190): paid_amount_gbp added by change
    script, an additive measure copied from silver.
    RPST (MOD-036, REQ-029, REQ-030, RULE-196, RULE-200):
    paid_bad_debt_write_off_gbp (additive measure) and
    amount_campaign_year (-> dim_campaign_year, no foreign key) added by
    change script, copied from silver. Paid amounts are summed by
    amount_campaign_year; every other measure keeps campaign_year.
====================================================================*/

create table Layercake.fact_membership_events
(
    event_id             int not null constraint pk_fact_membership_events primary key,
    event_type           varchar(20) not null,
    event_subtype        varchar(20) not null,
    event_date           date not null,          -- kept as an attribute: pre-spine events can't resolve via dim_date
    date_id              int not null            -- -> dim_date (0 = pre-spine 'NA' member)
        constraint df_fact_membership_events_date_id default 0,
    contact_no           nvarchar(200) not null,
    grade_id             int not null,          -- -> dim_membership_grade
    assessment_route_id  int not null,          -- -> dim_assessment_route
    rpq_variant_id       int not null,          -- -> dim_rpq_variant
    hpb_id               int not null,
    country_id           int not null,          -- -> dim_country (region BY LOCAL GROUP, MOD-032)
    gender_id            int not null,          -- -> dim_gender
    membership_status_id int not null,          -- -> dim_membership_status
    campaign_year        int not null,          -- -> dim_campaign_year (kept: pre-spine events)
    campaign_quarter     char(2) not null,
    payment_method_id       int not null constraint DF_Layercake_fact_membership_events_payment_method_id default 0,            -- -> dim_payment_method
    payment_method_carried  bit not null constraint DF_Layercake_fact_membership_events_payment_method_carried default 0,
    payer_type_id           int not null constraint DF_Layercake_fact_membership_events_payer_type_id default 0,                -- -> dim_payer_type
    payer_type_carried      bit not null constraint DF_Layercake_fact_membership_events_payer_type_carried default 0,
    concession_type_id      int not null constraint DF_Layercake_fact_membership_events_concession_type_id default 0,           -- -> dim_concession_type
    concession_type_carried bit not null constraint DF_Layercake_fact_membership_events_concession_type_carried default 0,
    subs_amount_gbp         decimal(19, 4) null,    -- additive measures: Join / Renewal / Readmission only
    invoiced_subtotal_gbp   decimal(19, 4) null,
    amount_status           varchar(30) null,
    local_group_id          int not null,           -- -> dim_local_group (MOD-032)
    contact_country_id      int not null,           -- -> dim_country: the member's OWN country (MOD-032)
    paid_amount_gbp         decimal(19, 4) null,    -- additive measure: paid amount on the amount event only (MOD-034)
    paid_bad_debt_write_off_gbp decimal(19, 4) null, -- additive measure: its Bad Debt Write Off part (MOD-036)
    amount_campaign_year    int null                -- -> dim_campaign_year: year the paid amounts sum under (MOD-036)
);
