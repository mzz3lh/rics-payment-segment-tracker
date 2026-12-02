EXEC tSQLt.NewTestClass 'test_MOD035';
GO

CREATE PROCEDURE test_MOD035.[SetUp]
AS
BEGIN
    -- audit and progress logs
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_progress_log', @Identity = 1, @Defaults = 1;

    -- external sources of the segment bronze loads
    EXEC tSQLt.FakeTable 'Subs.tblSubsInvoices';
    EXEC tSQLt.FakeTable 'synapse_fo.CUSTTRANS_RICS';
    EXEC tSQLt.FakeTable 'Subs.vwCorpSubscriptions';
    EXEC tSQLt.FakeTable 'CE.vwConcessionType';
    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';

    -- bronze
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_invoice', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_invoice_line', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.brnz_corporate_subscription', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.brnz_concession', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_status', @Defaults = 1;

    -- segment reference lists and dimensions
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_invoice_line_type', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_currency', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_concession_type', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_payment_method', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_payer_type', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.dim_payment_method', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.dim_payer_type', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.dim_currency', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.dim_concession_type', @Defaults = 1;

    -- segment silver and the event tables
    EXEC tSQLt.FakeTable 'Layercake.silv_member_year_attributes', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_event_amount', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_data_anomaly', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.fact_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.silv_payment_events';
    EXEC tSQLt.FakeTable 'Layercake.ref_campaign_year_config';

    -- daily count and gold daily fact
    EXEC tSQLt.FakeTable 'Layercake.silv_member_state_ranges', @Identity = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_member_profile';
    EXEC tSQLt.FakeTable 'Layercake.ref_date_spine';
    EXEC tSQLt.FakeTable 'Layercake.dim_date';
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_membership_status';
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_membership_grade';
    EXEC tSQLt.FakeTable 'Layercake.dim_membership_grade';
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_local_group', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_daily_count_detail';
    EXEC tSQLt.FakeTable 'Layercake.silv_daily_count';
    EXEC tSQLt.FakeTable 'Layercake.silv_daily_count_adjustment', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_daily_count_loaded', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_daily_count_pending_rebuild', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_daily_count_input_basis', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_daily_count_applied_attribute', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_daily_count_applied_contact', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_daily_count_applied_event', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_daily_count_applied_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_daily_count_applied_state_range', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_daily_count_cell_contacts', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.fact_daily_member_count_detail', @Identity = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_state', @Defaults = 1;

    -- the Phase 1 orchestrators are not MOD-035's (their own suites test them)
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_bronze';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silver';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_gold';

    -- seeded reference rows
    INSERT INTO Layercake.silv_ref_payment_method (id, payment_method_name, source_code)
    VALUES (0, 'Unknown', NULL), (-1, 'Unrecognised', NULL), (-2, 'Not applicable', NULL),
           (1, 'Direct Debit', 'DD'), (2, 'Card', 'Card'), (5, 'Corporate', 'Corporate');

    INSERT INTO Layercake.silv_ref_payer_type (id, payer_type_name)
    VALUES (0, 'Unknown'), (-1, 'Unrecognised'), (-2, 'Not applicable'), (1, 'Individual'), (2, 'Corporate');

    INSERT INTO Layercake.silv_ref_concession_type (id, concession_type_bk, concession_type_name, item_code, is_full_concession, is_perpetual)
    VALUES (0, NULL, N'Unknown', NULL, 0, 0), (-1, NULL, N'Unrecognised', NULL, 0, 0),
           (-2, NULL, N'Not applicable', NULL, 0, 0), (1, NULL, N'No concession', NULL, 0, 0);

    WITH y AS (
        SELECT 2020 AS cy
        UNION ALL
        SELECT cy + 1 FROM y WHERE cy < 2060
    )
    INSERT INTO Layercake.ref_campaign_year_config (campaign_year, campaign_year_start, campaign_year_end, bulk_lapse_date)
    SELECT cy, DATEFROMPARTS(cy - 1, 10, 1), DATEFROMPARTS(cy, 9, 30),
           CASE WHEN cy >= 2026 THEN DATEFROMPARTS(cy, 5, 1) ELSE DATEFROMPARTS(cy, 6, 1) END
    FROM y
    OPTION (MAXRECURSION 100);

    INSERT INTO Layercake.silv_ref_membership_status (id, status_name)
    VALUES (0, 'N/A'), (1, 'Practising'), (2, 'Retired');

    INSERT INTO Layercake.silv_ref_membership_grade (id, grade_name)
    VALUES (0, 'N/A'), (1, 'Candidate'), (2, 'Qualified');

    INSERT INTO Layercake.dim_membership_grade (id, grade_name)
    VALUES (0, 'N/A'), (1, 'Candidate'), (2, 'Qualified');

    INSERT INTO Layercake.silv_ref_local_group (id, local_group_bk, local_group_name, is_reportable)
    VALUES (-2, NULL, N'Not applicable', 0), (0, NULL, N'Unknown', 0);
END;
GO

CREATE PROCEDURE test_MOD035.[Arrange run set]
AS
BEGIN
    -- Phase 1 state: two 2025 Renewals in silver and gold, segment columns 0 / NULL
    INSERT INTO Layercake.silv_membership_events
        (event_id, event_nk, event_type, event_subtype, event_date, source_enr_id, contact_no, grade_id,
         assessment_route_id, rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id,
         campaign_year, campaign_quarter, payment_method_id, payment_method_carried, payer_type_id,
         payer_type_carried, concession_type_id, concession_type_carried, subs_amount_gbp,
         invoiced_subtotal_gbp, amount_status, local_group_id, contact_country_id, paid_amount_gbp)
    VALUES
        (101, N'RN:PA1:2025', 'Renewal', 'Standard', '2024-10-15', NULL, N'PA1', 2, 0, 0, 0, 1, 1, 1,
         2025, 'Q1', 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 0, 1, NULL),
        (102, N'RN:PA2:2025', 'Renewal', 'Standard', '2024-10-20', NULL, N'PA2', 2, 0, 0, 0, 1, 1, 1,
         2025, 'Q1', 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 0, 1, NULL);

    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_subtype, event_date, date_id, contact_no, grade_id,
         assessment_route_id, rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id,
         campaign_year, campaign_quarter, payment_method_id, payment_method_carried, payer_type_id,
         payer_type_carried, concession_type_id, concession_type_carried, subs_amount_gbp,
         invoiced_subtotal_gbp, amount_status, local_group_id, contact_country_id, paid_amount_gbp)
    VALUES
        (101, 'Renewal', 'Standard', '2024-10-15', 0, N'PA1', 2, 0, 0, 0, 1, 1, 1,
         2025, 'Q1', 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 0, 1, NULL),
        (102, 'Renewal', 'Standard', '2024-10-20', 0, N'PA2', 2, 0, 0, 0, 1, 1, 1,
         2025, 'Q1', 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 0, 1, NULL);

    INSERT INTO Layercake.silv_payment_events (contact_no, campaign_year, payment_date, renewal_date_adj, invoice_position)
    VALUES (N'PA1', 2025, '2024-10-15', '2024-10-15', N'Fully Paid'),
           (N'PA2', 2025, '2024-10-20', '2024-10-20', N'Partially Paid');

    INSERT INTO Layercake.brnz_subs_status
        ([Contact No.], [Campaign Year], [Member Invoice Position], [Renewal Date], [Renewal Date Adj],
         inv_total_amount, retired_concession, _is_deleted)
    VALUES (N'PA1', 2025, 'Fully Paid', '2024-10-15', '2024-10-15', 450.000000, 'No Conc.', 0),
           (N'PA2', 2025, 'Partially Paid', '2024-10-20', '2024-10-20', 450.000000, 'No Conc.', 0);

    -- the payments source
    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID],
         [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES (8101, N'PA1', 2025, '2024-10-15', '2024-10-15', 7101, 9101, N'INV-PA1', 'Fully Paid', 300.000000),
           (8102, N'PA1', 2025, '2024-11-01', '2024-11-01', 7101, 9102, N'INV-PA1', 'Fully Paid', 150.000000),
           (8103, N'PA2', 2025, '2024-10-20', '2024-10-20', 7102, 9103, N'INV-PA2', 'Partially Paid', 200.000000);

    -- daily count inputs: both members election, UK, open ranges from 2024-10-01
    INSERT INTO Layercake.silv_member_state_ranges
        (contact_no, valid_from, valid_to, campaign_year_from, grade, region, state_seq, contact_region)
    VALUES (N'PA1', '2024-10-01', NULL, 2025, 'election', 'UK', 1, 'UK'),
           (N'PA2', '2024-10-01', NULL, 2025, 'election', 'UK', 1, 'UK');

    INSERT INTO Layercake.silv_member_profile (contact_no, country_id, gender_id, retirement_date, local_group_id, contact_country_id)
    VALUES (N'PA1', 1, 1, NULL, 0, 1),
           (N'PA2', 1, 1, NULL, 0, 1);

    INSERT INTO Layercake.ref_date_spine ([date], campaign_year, campaign_quarter)
    VALUES ('2024-10-15', 2025, 'Q1'), ('2025-03-31', 2025, 'Q2');

    INSERT INTO Layercake.dim_date (id, [date], campaign_year, campaign_quarter)
    VALUES (1, '2024-10-15', 2025, 'Q1'), (2, '2025-03-31', 2025, 'Q2');
END;
GO

CREATE PROCEDURE test_MOD035.[Arrange report set]
AS
BEGIN
    -- paid positions of the last full Campaign Year 2025 and their attributes (PB3 has none: 0 Unknown)
    INSERT INTO Layercake.silv_payment_events (contact_no, campaign_year, payment_date, renewal_date_adj, invoice_position)
    VALUES (N'PB1', 2025, '2024-10-15', '2024-10-15', N'Fully Paid'),
           (N'PB2', 2025, '2025-02-10', '2025-02-10', N'Fully Paid'),
           (N'PB3', 2025, '2024-11-20', '2024-11-20', N'Fully Paid');

    INSERT INTO Layercake.silv_member_year_attributes
        (contact_no, campaign_year, payment_method_id, payment_method_carried, payer_type_id,
         payer_type_carried, concession_type_id, concession_type_carried)
    VALUES (N'PB1', 2025, 1, 0, 1, 0, 1, 0),
           (N'PB2', 2025, 5, 0, 2, 0, 1, 0);

    -- events: PB1 2025 Renewal, PB2 2025 Readmission, PB1 2025 Lapse, PB4 2024 Renewal
    INSERT INTO Layercake.silv_membership_events
        (event_id, event_nk, event_type, event_subtype, event_date, contact_no, grade_id,
         assessment_route_id, rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id,
         campaign_year, campaign_quarter, payment_method_id, payment_method_carried, payer_type_id,
         payer_type_carried, concession_type_id, concession_type_carried, subs_amount_gbp,
         invoiced_subtotal_gbp, amount_status, local_group_id, contact_country_id, paid_amount_gbp)
    VALUES
        (201, N'RN:PB1:2025', 'Renewal', 'Standard', '2024-10-15', N'PB1', 2, 0, 0, 0, 1, 1, 1,
         2025, 'Q1', 1, 0, 1, 0, 1, 0, 450.0000, 450.0000, 'Invoiced', 0, 1, 450.0000),
        (202, N'RM:PB2:2025', 'Readmission', 'Standard', '2025-02-10', N'PB2', 2, 0, 0, 0, 1, 1, 1,
         2025, 'Q2', 5, 0, 2, 0, 1, 0, 300.0000, 300.0000, 'Invoiced', 0, 1, 280.0000),
        (203, N'LA:PB1:2025', 'Lapse', 'Standard', '2025-06-01', N'PB1', 2, 0, 0, 0, 1, 1, 1,
         2025, 'Q3', 1, 0, 1, 0, 1, 0, NULL, NULL, NULL, 0, 1, NULL),
        (204, N'RN:PB4:2024', 'Renewal', 'Standard', '2023-10-20', N'PB4', 2, 0, 0, 0, 1, 1, 1,
         2024, 'Q1', 1, 0, 1, 0, 1, 0, 100.0000, 100.0000, 'Invoiced', 0, 1, 40.0000);

    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, event_date, amount_campaign_year, invoice_rec_id,
         match_outcome, subs_amount_gbp, invoiced_subtotal_gbp, amount_status, paid_amount_gbp)
    VALUES (N'RN:PB1:2025', 201, N'PB1', 'Renewal', '2024-10-15', 2025, NULL, 'No eligible invoice', 450.0000, 450.0000, 'Invoiced', 450.0000),
           (N'RM:PB2:2025', 202, N'PB2', 'Readmission', '2025-02-10', 2025, NULL, 'No eligible invoice', 300.0000, 300.0000, 'Invoiced', 280.0000),
           (N'RN:PB4:2024', 204, N'PB4', 'Renewal', '2023-10-20', 2024, NULL, 'No eligible invoice', 100.0000, 100.0000, 'Invoiced', 40.0000);

    -- landed payments
    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (8301, N'PB1', 2025, '2024-10-15', '2024-10-15', N'INV-PB1', 'Fully Paid', 450.000000, 0),
           (8302, N'PB2', 2025, '2025-02-10', '2025-02-10', N'INV-PB2', 'Fully Paid', 300.000000, 0),
           (8303, N'PB2', 2025, '2025-03-01', '2025-03-01', N'INV-PB2', 'Fully Paid', -20.000000, 0),
           (8304, N'PB3', 2025, '2024-11-20', '2024-11-20', N'INV-PB3', 'Fully Paid', 150.000000, 0),
           (8305, N'PB3', 2025, '2024-12-20', '2024-12-20', N'INV-PB3', 'Fully Paid', 100.000000, 0),
           (8306, N'PB4', NULL, '2025-01-05', '2025-01-05', N'INV-PB4X', 'Fully Paid', 75.000000, 0),
           (8307, N'PB4', 2024, '2023-10-20', '2023-10-20', N'INV-PB4', 'Fully Paid', 40.000000, 0),
           (8308, N'PB3', 2025, '2025-01-15', '2025-01-15', N'INV-PB3', 'Fully Paid', 999.000000, 1);
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-001 the last full year totals add the paid total and the paid on no event total and keep every earlier measure]
AS
BEGIN
    EXEC test_MOD035.[Arrange report set];

    CREATE TABLE #Actual
    (
        campaign_year int NULL,
        measure varchar(40) COLLATE DATABASE_DEFAULT NULL,
        category nvarchar(100) COLLATE DATABASE_DEFAULT NULL,
        value decimal(19, 4) NULL
    );

    INSERT INTO #Actual (campaign_year, measure, category, value)
    EXEC Layercake.usp_report_last_full_year_totals @as_of_date = '2026-06-15';

    SELECT v.campaign_year, v.measure, v.category, v.value
    INTO #Expected
    FROM (VALUES
        (2025, CAST('paid_members_by_payment_method' AS varchar(40)), CAST(N'Corporate' AS nvarchar(100)), CAST(1.0000 AS decimal(19, 4))),
        (2025, 'paid_members_by_payment_method', N'Direct Debit', 1.0000),
        (2025, 'paid_members_by_payment_method', N'Unknown', 1.0000),
        (2025, 'corporate_paid_members', NULL, 1.0000),
        (2025, 'corporate_share_pct', NULL, 33.3000),
        (2025, 'invoiced_subtotal_gbp_total', NULL, 750.0000),
        (2025, 'subs_amount_gbp_total', NULL, 750.0000),
        (2025, 'paid_members_by_concession_type', N'No concession', 2.0000),
        (2025, 'paid_members_by_concession_type', N'Unknown', 1.0000),
        (2025, 'paid_amount_gbp_total', NULL, 730.0000),
        (2025, 'paid_amount_gbp_no_event_total', NULL, 250.0000)
    ) AS v (campaign_year, measure, category, value);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-002 the paid total plus the paid on no event total equal the live 2025 payment rows]
AS
BEGIN
    EXEC test_MOD035.[Arrange report set];

    CREATE TABLE #Actual
    (
        campaign_year int NULL,
        measure varchar(40) COLLATE DATABASE_DEFAULT NULL,
        category nvarchar(100) COLLATE DATABASE_DEFAULT NULL,
        value decimal(19, 4) NULL
    );

    INSERT INTO #Actual (campaign_year, measure, category, value)
    EXEC Layercake.usp_report_last_full_year_totals @as_of_date = '2026-06-15';

    DECLARE @paid_measures decimal(19, 4) =
        (SELECT SUM(a.value) FROM #Actual AS a
         WHERE a.measure IN ('paid_amount_gbp_total', 'paid_amount_gbp_no_event_total'));
    DECLARE @paid_measure_rows int =
        (SELECT COUNT(*) FROM #Actual AS a
         WHERE a.measure IN ('paid_amount_gbp_total', 'paid_amount_gbp_no_event_total')
           AND a.category IS NULL AND a.campaign_year = 2025);
    -- 450 + 300 - 20 + 150 + 100: the live 2025 rows; not the NULL-year 75, the 2024 40 or the soft-deleted 999
    DECLARE @expected_total decimal(19, 4) = 980.0000;

    EXEC tSQLt.AssertEquals @Expected = 2, @Actual = @paid_measure_rows;
    EXEC tSQLt.AssertEquals @Expected = @expected_total, @Actual = @paid_measures;
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-003 paid total by event own year and no event total by amount year so a Lapse only year counts as no event]
AS
BEGIN
    -- PJ: Join in CY2024 whose amount Campaign Year is 2025; PL: only a 2025 Lapse; PR: a 2025 Renewal
    INSERT INTO Layercake.silv_membership_events
        (event_id, event_nk, event_type, event_subtype, event_date, contact_no, grade_id,
         assessment_route_id, rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id,
         campaign_year, campaign_quarter, payment_method_id, payment_method_carried, payer_type_id,
         payer_type_carried, concession_type_id, concession_type_carried, subs_amount_gbp,
         invoiced_subtotal_gbp, amount_status, local_group_id, contact_country_id, paid_amount_gbp)
    VALUES
        (301, N'JN:PJ', 'Join', 'Direct Entry', '2024-09-01', N'PJ', 2, 0, 0, 0, 1, 1, 1,
         2024, 'Q4', 0, 0, 0, 0, 0, 0, 200.0000, 200.0000, 'Invoiced', 0, 1, 200.0000),
        (302, N'LA:PL:2025', 'Lapse', 'Standard', '2025-06-01', N'PL', 2, 0, 0, 0, 1, 1, 1,
         2025, 'Q3', 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 0, 1, NULL),
        (303, N'RN:PR:2025', 'Renewal', 'Standard', '2024-10-10', N'PR', 2, 0, 0, 0, 1, 1, 1,
         2025, 'Q1', 0, 0, 0, 0, 0, 0, 100.0000, 100.0000, 'Invoiced', 0, 1, 100.0000);

    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, event_date, amount_campaign_year, invoice_rec_id,
         match_outcome, subs_amount_gbp, invoiced_subtotal_gbp, amount_status, paid_amount_gbp)
    VALUES (N'JN:PJ', 301, N'PJ', 'Join', '2024-09-01', 2025, NULL, 'No eligible invoice', 200.0000, 200.0000, 'Invoiced', 200.0000),
           (N'RN:PR:2025', 303, N'PR', 'Renewal', '2024-10-10', 2025, NULL, 'No eligible invoice', 100.0000, 100.0000, 'Invoiced', 100.0000);

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (8401, N'PJ', 2025, '2024-10-05', '2024-10-05', N'INV-PJ', 'Fully Paid', 200.000000, 0),
           (8402, N'PL', 2025, '2024-10-08', '2024-10-08', N'INV-PL', 'Fully Paid', 30.000000, 0),
           (8403, N'PR', 2025, '2024-10-10', '2024-10-10', N'INV-PR', 'Fully Paid', 100.000000, 0);

    CREATE TABLE #Report
    (
        campaign_year int NULL,
        measure varchar(40) COLLATE DATABASE_DEFAULT NULL,
        category nvarchar(100) COLLATE DATABASE_DEFAULT NULL,
        value decimal(19, 4) NULL
    );

    INSERT INTO #Report (campaign_year, measure, category, value)
    EXEC Layercake.usp_report_last_full_year_totals @as_of_date = '2026-06-15';

    SELECT r.campaign_year, r.measure, r.category, r.value
    INTO #Actual
    FROM #Report AS r
    WHERE r.measure IN ('paid_amount_gbp_total', 'paid_amount_gbp_no_event_total');

    SELECT v.campaign_year, v.measure, v.category, v.value
    INTO #Expected
    FROM (VALUES
        (2025, CAST('paid_amount_gbp_total' AS varchar(40)), CAST(NULL AS nvarchar(100)), CAST(100.0000 AS decimal(19, 4))),
        (2025, 'paid_amount_gbp_no_event_total', NULL, 30.0000)
    ) AS v (campaign_year, measure, category, value);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-004 with no contact year left without an event the paid on no event row is returned NULL]
AS
BEGIN
    EXEC test_MOD035.[Arrange report set];
    DELETE FROM Layercake.brnz_subs_payment WHERE contact_no = N'PB3';

    CREATE TABLE #Actual
    (
        campaign_year int NULL,
        measure varchar(40) COLLATE DATABASE_DEFAULT NULL,
        category nvarchar(100) COLLATE DATABASE_DEFAULT NULL,
        value decimal(19, 4) NULL
    );

    -- a fifth (contact-level) column would make this INSERT fail
    INSERT INTO #Actual (campaign_year, measure, category, value)
    EXEC Layercake.usp_report_last_full_year_totals @as_of_date = '2026-06-15';

    SELECT v.campaign_year, v.measure, v.category, v.value
    INTO #Expected
    FROM (VALUES
        (2025, CAST('paid_members_by_payment_method' AS varchar(40)), CAST(N'Corporate' AS nvarchar(100)), CAST(1.0000 AS decimal(19, 4))),
        (2025, 'paid_members_by_payment_method', N'Direct Debit', 1.0000),
        (2025, 'paid_members_by_payment_method', N'Unknown', 1.0000),
        (2025, 'corporate_paid_members', NULL, 1.0000),
        (2025, 'corporate_share_pct', NULL, 33.3000),
        (2025, 'invoiced_subtotal_gbp_total', NULL, 750.0000),
        (2025, 'subs_amount_gbp_total', NULL, 750.0000),
        (2025, 'paid_members_by_concession_type', N'No concession', 2.0000),
        (2025, 'paid_members_by_concession_type', N'Unknown', 1.0000),
        (2025, 'paid_amount_gbp_total', NULL, 730.0000),
        (2025, 'paid_amount_gbp_no_event_total', NULL, NULL)
    ) AS v (campaign_year, measure, category, value);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-005 one daily run lands the payments under its run id and leaves PA1 Renewal with paid 450 in silver and gold]
AS
BEGIN
    EXEC test_MOD035.[Arrange run set];
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_daily_count';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_fact_daily_member_count_detail';

    EXEC Layercake.usp_run_daily_load;

    DECLARE @run_id uniqueidentifier;
    SELECT TOP (1) @run_id = l.run_id
    FROM Layercake.etl_run_log AS l
    WHERE l.layer = 'run' AND l.step_name = 'usp_run_daily_load'
    ORDER BY l.log_id DESC;

    SELECT l.status, l.rows_inserted, CASE WHEN l.run_id = @run_id THEN 1 ELSE 0 END AS under_daily_run
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.layer = 'bronze' AND l.step_name = 'brnz_subs_payment';

    SELECT v.status, v.rows_inserted, v.under_daily_run
    INTO #ExpectedLog
    FROM (VALUES (CAST('Success' AS varchar(10)), 3, 1)) AS v (status, rows_inserted, under_daily_run);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';

    SELECT b.rec_id, b.contact_no, b.campaign_year, b.subs_paid_gbp, b._is_deleted
    INTO #ActualBronze
    FROM Layercake.brnz_subs_payment AS b;

    SELECT v.rec_id, v.contact_no, v.campaign_year, v.subs_paid_gbp, v._is_deleted
    INTO #ExpectedBronze
    FROM (VALUES
        (CAST(8101 AS bigint), CAST(N'PA1' AS nvarchar(20)), 2025, CAST(300.000000 AS numeric(38, 6)), CAST(0 AS bit)),
        (8102, N'PA1', 2025, 150.000000, 0),
        (8103, N'PA2', 2025, 200.000000, 0)
    ) AS v (rec_id, contact_no, campaign_year, subs_paid_gbp, _is_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedBronze', '#ActualBronze';

    SELECT e.event_id, e.paid_amount_gbp
    INTO #ActualSilver
    FROM Layercake.silv_membership_events AS e;

    SELECT f.event_id, f.paid_amount_gbp
    INTO #ActualGold
    FROM Layercake.fact_membership_events AS f;

    SELECT v.event_id, v.paid_amount_gbp
    INTO #ExpectedEvents
    FROM (VALUES (101, CAST(450.0000 AS decimal(19, 4))), (102, 200.0000)) AS v (event_id, paid_amount_gbp);

    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualSilver';
    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualGold';
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-006 a second daily run on unchanged payments logs 0 0 0 for brnz_subs_payment and changes no payment or event row]
AS
BEGIN
    EXEC test_MOD035.[Arrange run set];
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_daily_count';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_fact_daily_member_count_detail';

    EXEC Layercake.usp_run_daily_load;

    SELECT * INTO #BronzeBefore FROM Layercake.brnz_subs_payment;
    SELECT * INTO #SilverBefore FROM Layercake.silv_membership_events;
    SELECT * INTO #GoldBefore FROM Layercake.fact_membership_events;

    EXEC Layercake.usp_run_daily_load;

    DECLARE @run2 uniqueidentifier;
    SELECT TOP (1) @run2 = l.run_id
    FROM Layercake.etl_run_log AS l
    WHERE l.layer = 'run' AND l.step_name = 'usp_run_daily_load'
    ORDER BY l.log_id DESC;

    SELECT l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run2 AND l.layer = 'bronze' AND l.step_name = 'brnz_subs_payment';

    SELECT v.status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES (CAST('Success' AS varchar(10)), 0, 0, 0)) AS v (status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';

    SELECT * INTO #BronzeAfter FROM Layercake.brnz_subs_payment;
    SELECT * INTO #SilverAfter FROM Layercake.silv_membership_events;
    SELECT * INTO #GoldAfter FROM Layercake.fact_membership_events;

    EXEC tSQLt.AssertEqualsTable '#BronzeBefore', '#BronzeAfter';
    EXEC tSQLt.AssertEqualsTable '#SilverBefore', '#SilverAfter';
    EXEC tSQLt.AssertEqualsTable '#GoldBefore', '#GoldAfter';
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-007 a paid change reaches the events and the next daily run writes no adjustment and changes no daily row]
AS
BEGIN
    EXEC test_MOD035.[Arrange run set];

    EXEC Layercake.usp_run_daily_load;
    EXEC Layercake.usp_run_daily_load;

    SELECT * INTO #DetailBefore FROM Layercake.silv_daily_count_detail;
    SELECT * INTO #DailyBefore FROM Layercake.silv_daily_count;
    SELECT * INTO #FactBefore FROM Layercake.fact_daily_member_count_detail;

    UPDATE Subs.vwSubsPayments SET [Subs Paid GBP] = 250.000000 WHERE [Rec ID] = 8103;

    EXEC Layercake.usp_run_daily_load;

    DECLARE @run3 uniqueidentifier;
    SELECT TOP (1) @run3 = l.run_id
    FROM Layercake.etl_run_log AS l
    WHERE l.layer = 'run' AND l.step_name = 'usp_run_daily_load'
    ORDER BY l.log_id DESC;

    -- the daily count and gold daily fact ran in this run
    SELECT l.layer, l.step_name, l.status
    INTO #ActualSteps
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run3
      AND ((l.layer = 'silver' AND l.step_name = 'silv_daily_count')
        OR (l.layer = 'gold' AND l.step_name = 'fact_daily_member_count_detail')
        OR (l.layer = 'run' AND l.step_name = 'usp_run_daily_load'));

    SELECT v.layer, v.step_name, v.status
    INTO #ExpectedSteps
    FROM (VALUES
        (CAST('run' AS varchar(12)), CAST('usp_run_daily_load' AS varchar(128)), CAST('Success' AS varchar(10))),
        ('silver', 'silv_daily_count', 'Success'),
        ('gold', 'fact_daily_member_count_detail', 'Success')
    ) AS v (layer, step_name, status);

    EXEC tSQLt.AssertEqualsTable '#ExpectedSteps', '#ActualSteps';

    -- the change reached the events
    DECLARE @expected_paid decimal(19, 4) = 250.0000;
    DECLARE @pa2_silver decimal(19, 4) = (SELECT e.paid_amount_gbp FROM Layercake.silv_membership_events AS e WHERE e.event_id = 102);
    DECLARE @pa2_gold decimal(19, 4) = (SELECT f.paid_amount_gbp FROM Layercake.fact_membership_events AS f WHERE f.event_id = 102);
    EXEC tSQLt.AssertEquals @Expected = @expected_paid, @Actual = @pa2_silver;
    EXEC tSQLt.AssertEquals @Expected = @expected_paid, @Actual = @pa2_gold;

    -- no adjustment row and no daily count change
    DECLARE @adjustments int = (SELECT COUNT(*) FROM Layercake.silv_daily_count_adjustment AS a WHERE a.run_id = @run3);
    EXEC tSQLt.AssertEquals @Expected = 0, @Actual = @adjustments;

    SELECT * INTO #DetailAfter FROM Layercake.silv_daily_count_detail;
    SELECT * INTO #DailyAfter FROM Layercake.silv_daily_count;
    SELECT * INTO #FactAfter FROM Layercake.fact_daily_member_count_detail;

    EXEC tSQLt.AssertEqualsTable '#DetailBefore', '#DetailAfter';
    EXEC tSQLt.AssertEqualsTable '#DailyBefore', '#DailyAfter';
    EXEC tSQLt.AssertEqualsTable '#FactBefore', '#FactAfter';

    -- the daily count is not empty: both members active on both spine dates
    SELECT d.[date], SUM(d.active_count) AS active_count
    INTO #ActualActive
    FROM Layercake.silv_daily_count AS d
    GROUP BY d.[date];

    SELECT v.[date], v.active_count
    INTO #ExpectedActive
    FROM (VALUES (CAST('2024-10-15' AS date), 2), ('2025-03-31', 2)) AS v ([date], active_count);

    EXEC tSQLt.AssertEqualsTable '#ExpectedActive', '#ActualActive';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD035.[test TC-035-008 a repeated Rec ID fails the daily run which re raises and runs no later segment load or daily count]
AS
BEGIN
    EXEC test_MOD035.[Arrange run set];

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID],
         [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES (8101, N'PA1', 2025, '2024-12-01', '2024-12-01', 7101, 9104, N'INV-PA1', 'Fully Paid', 50.000000);

    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_daily_count',
        @CommandToExecute = N'DECLARE @l bigint; EXEC Layercake.usp_etl_log_start @run_id, ''silver'', ''daily_count_stub'', @l OUTPUT; EXEC Layercake.usp_etl_log_end @l, ''Success'';';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_fact_daily_member_count_detail',
        @CommandToExecute = N'DECLARE @l bigint; EXEC Layercake.usp_etl_log_start @run_id, ''gold'', ''daily_fact_stub'', @l OUTPUT; EXEC Layercake.usp_etl_log_end @l, ''Success'';';

    DECLARE @raised bit = 0;
    BEGIN TRY
        EXEC Layercake.usp_run_daily_load;
    END TRY
    BEGIN CATCH
        SET @raised = 1;
    END CATCH;

    IF @raised = 0
        EXEC tSQLt.Fail N'usp_run_daily_load did not raise an error for a repeated Rec ID.';

    DECLARE @run_id uniqueidentifier;
    SELECT TOP (1) @run_id = l.run_id
    FROM Layercake.etl_run_log AS l
    WHERE l.layer = 'run' AND l.step_name = 'usp_run_daily_load'
    ORDER BY l.log_id DESC;

    SELECT l.layer, l.step_name, l.status, CASE WHEN l.error_message IS NULL THEN 0 ELSE 1 END AS has_error_message
    INTO #ActualFailed
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id
      AND ((l.layer = 'run' AND l.step_name IN ('usp_run_daily_load', 'usp_run_payment_segments'))
        OR (l.layer = 'bronze' AND l.step_name = 'brnz_subs_payment'));

    SELECT v.layer, v.step_name, v.status, v.has_error_message
    INTO #ExpectedFailed
    FROM (VALUES
        (CAST('run' AS varchar(12)), CAST('usp_run_daily_load' AS varchar(128)), CAST('Failed' AS varchar(10)), 1),
        ('run', 'usp_run_payment_segments', 'Failed', 1),
        ('bronze', 'brnz_subs_payment', 'Failed', 1)
    ) AS v (layer, step_name, status, has_error_message);

    EXEC tSQLt.AssertEqualsTable '#ExpectedFailed', '#ActualFailed';

    SELECT l.layer, l.step_name
    INTO #LaterSteps
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id
      AND l.step_name IN ('silv_member_year_attributes', 'silv_event_amount', 'silv_data_anomaly_segment',
                          'silv_data_anomaly_invoice', 'silv_membership_events_segments',
                          'fact_membership_events_segments', 'daily_count_stub', 'daily_fact_stub');

    EXEC tSQLt.AssertEmptyTable '#LaterSteps';

    SELECT b.rec_id INTO #Bronze FROM Layercake.brnz_subs_payment AS b;
    EXEC tSQLt.AssertEmptyTable '#Bronze';

    SELECT e.event_id INTO #SilverPaid FROM Layercake.silv_membership_events AS e WHERE e.paid_amount_gbp IS NOT NULL;
    EXEC tSQLt.AssertEmptyTable '#SilverPaid';

    SELECT f.event_id INTO #GoldPaid FROM Layercake.fact_membership_events AS f WHERE f.paid_amount_gbp IS NOT NULL;
    EXEC tSQLt.AssertEmptyTable '#GoldPaid';
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-009 the segment run on its own runs the payment load with its other loads under one run id]
AS
BEGIN
    -- MOD-037: the two no-event tables its new loads write
    EXEC tSQLt.FakeTable 'Layercake.silv_paid_amount_no_event', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.fact_paid_amount_no_event', @Defaults = 1;

    EXEC test_MOD035.[Arrange run set];

    DECLARE @run_id uniqueidentifier = 'E0000000-0000-0000-0000-000000000035';
    EXEC Layercake.usp_run_payment_segments @run_id = @run_id, @as_of_date = '2026-06-15';

    SELECT l.layer, l.step_name, l.status, COUNT(*) AS row_count
    INTO #ActualSteps
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id
    GROUP BY l.layer, l.step_name, l.status;

    SELECT v.layer, v.step_name, v.status, v.row_count
    INTO #ExpectedSteps
    FROM (VALUES
        (CAST('run' AS varchar(12)), CAST('usp_run_payment_segments' AS varchar(128)), CAST('Success' AS varchar(10)), 1),
        ('bronze', 'brnz_subs_invoice', 'Success', 1),
        ('bronze', 'brnz_subs_invoice_line', 'Success', 1),
        ('bronze', 'brnz_corporate_subscription', 'Success', 1),
        ('bronze', 'brnz_concession', 'Success', 1),
        ('bronze', 'brnz_subs_payment', 'Success', 1),
        ('silver', 'silv_ref_invoice_line_type', 'Success', 1),
        ('silver', 'silv_ref_currency', 'Success', 1),
        ('silver', 'silv_ref_concession_type', 'Success', 1),
        ('gold', 'dim_payment_method', 'Success', 1),
        ('gold', 'dim_payer_type', 'Success', 1),
        ('gold', 'dim_currency', 'Success', 1),
        ('gold', 'dim_concession_type', 'Success', 1),
        ('silver', 'silv_member_year_attributes', 'Success', 1),
        ('silver', 'silv_event_amount', 'Success', 1),
        ('silver', 'silv_paid_amount_no_event', 'Success', 1),
        ('silver', 'silv_data_anomaly_segment', 'Success', 1),
        ('silver', 'silv_data_anomaly_invoice', 'Success', 1),
        ('silver', 'silv_membership_events_segments', 'Success', 1),
        ('gold', 'fact_membership_events_segments', 'Success', 1),
        ('gold', 'fact_paid_amount_no_event', 'Success', 1),
        ('gold', 'gold_paid_amount_check', 'Success', 1)
    ) AS v (layer, step_name, status, row_count);

    EXEC tSQLt.AssertEqualsTable '#ExpectedSteps', '#ActualSteps';

    SELECT l.log_id INTO #OtherRuns FROM Layercake.etl_run_log AS l WHERE l.run_id <> @run_id;
    EXEC tSQLt.AssertEmptyTable '#OtherRuns';

    SELECT e.event_id, e.paid_amount_gbp
    INTO #ActualSilver
    FROM Layercake.silv_membership_events AS e;

    SELECT f.event_id, f.paid_amount_gbp
    INTO #ActualGold
    FROM Layercake.fact_membership_events AS f;

    SELECT v.event_id, v.paid_amount_gbp
    INTO #ExpectedEvents
    FROM (VALUES (101, CAST(450.0000 AS decimal(19, 4))), (102, 200.0000)) AS v (event_id, paid_amount_gbp);

    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualSilver';
    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualGold';
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-010 a segment only rerun on unchanged data logs Success and 0 0 0 for every load including the payment load]
AS
BEGIN
    -- MOD-037: the two no-event tables its new loads write
    EXEC tSQLt.FakeTable 'Layercake.silv_paid_amount_no_event', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.fact_paid_amount_no_event', @Defaults = 1;

    EXEC test_MOD035.[Arrange run set];

    EXEC Layercake.usp_run_payment_segments @run_id = 'E0000000-0000-0000-0000-000000000351', @as_of_date = '2026-06-15';

    DECLARE @rerun_id uniqueidentifier = 'E0000000-0000-0000-0000-000000000352';
    EXEC Layercake.usp_run_payment_segments @run_id = @rerun_id, @as_of_date = '2026-06-15';

    SELECT l.layer, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #Actual
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @rerun_id;

    SELECT v.layer, v.step_name, v.status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #Expected
    FROM (VALUES
        (CAST('run' AS varchar(12)), CAST('usp_run_payment_segments' AS varchar(128)), CAST('Success' AS varchar(10)), CAST(NULL AS int), CAST(NULL AS int), CAST(NULL AS int)),
        ('bronze', 'brnz_subs_invoice', 'Success', 0, 0, 0),
        ('bronze', 'brnz_subs_invoice_line', 'Success', 0, 0, 0),
        ('bronze', 'brnz_corporate_subscription', 'Success', 0, 0, 0),
        ('bronze', 'brnz_concession', 'Success', 0, 0, 0),
        ('bronze', 'brnz_subs_payment', 'Success', 0, 0, 0),
        ('silver', 'silv_ref_invoice_line_type', 'Success', 0, 0, 0),
        ('silver', 'silv_ref_currency', 'Success', 0, 0, 0),
        ('silver', 'silv_ref_concession_type', 'Success', 0, 0, 0),
        ('gold', 'dim_payment_method', 'Success', 0, 0, 0),
        ('gold', 'dim_payer_type', 'Success', 0, 0, 0),
        ('gold', 'dim_currency', 'Success', 0, 0, 0),
        ('gold', 'dim_concession_type', 'Success', 0, 0, 0),
        ('silver', 'silv_member_year_attributes', 'Success', 0, 0, 0),
        ('silver', 'silv_event_amount', 'Success', 0, 0, 0),
        ('silver', 'silv_paid_amount_no_event', 'Success', 0, 0, 0),
        ('silver', 'silv_data_anomaly_segment', 'Success', 0, 0, 0),
        ('silver', 'silv_data_anomaly_invoice', 'Success', 0, 0, 0),
        ('silver', 'silv_membership_events_segments', 'Success', 0, 0, 0),
        ('gold', 'fact_membership_events_segments', 'Success', 0, 0, 0),
        ('gold', 'fact_paid_amount_no_event', 'Success', 0, 0, 0),
        ('gold', 'gold_paid_amount_check', 'Success', 0, 0, 0)
    ) AS v (layer, step_name, status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-011 a later payment restates the same event in place on the next segment run with no manual step]
AS
BEGIN
    EXEC test_MOD035.[Arrange run set];

    EXEC Layercake.usp_run_payment_segments @run_id = 'E0000000-0000-0000-0000-000000000353', @as_of_date = '2026-06-15';

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID],
         [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES (8104, N'PA1', 2025, '2025-01-10', '2025-01-10', 7101, 9105, N'INV-PA1', 'Fully Paid', 50.000000);

    DECLARE @rerun_id uniqueidentifier = 'E0000000-0000-0000-0000-000000000354';
    EXEC Layercake.usp_run_payment_segments @run_id = @rerun_id, @as_of_date = '2026-06-15';

    SELECT l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @rerun_id AND l.layer = 'bronze' AND l.step_name = 'brnz_subs_payment';

    SELECT v.status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES (CAST('Success' AS varchar(10)), 1, 0, 0)) AS v (status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';

    SELECT e.event_id, e.event_nk, e.paid_amount_gbp
    INTO #ActualSilver
    FROM Layercake.silv_membership_events AS e;

    SELECT v.event_id, v.event_nk, v.paid_amount_gbp
    INTO #ExpectedSilver
    FROM (VALUES
        (101, CAST(N'RN:PA1:2025' AS nvarchar(220)), CAST(500.0000 AS decimal(19, 4))),
        (102, N'RN:PA2:2025', 200.0000)
    ) AS v (event_id, event_nk, paid_amount_gbp);

    EXEC tSQLt.AssertEqualsTable '#ExpectedSilver', '#ActualSilver';

    SELECT f.event_id, f.paid_amount_gbp
    INTO #ActualGold
    FROM Layercake.fact_membership_events AS f;

    SELECT v.event_id, v.paid_amount_gbp
    INTO #ExpectedGold
    FROM (VALUES (101, CAST(500.0000 AS decimal(19, 4))), (102, 200.0000)) AS v (event_id, paid_amount_gbp);

    EXEC tSQLt.AssertEqualsTable '#ExpectedGold', '#ActualGold';
END;
GO

CREATE PROCEDURE test_MOD035.[test TC-035-012 payments with no event or no Campaign Year go on no event and only the first is in the no event total]
AS
BEGIN
    EXEC test_MOD035.[Arrange run set];

    -- PA15: a 2025 Renewal whose only payment row has no Campaign Year; PA14: 2025 payments and no event
    INSERT INTO Layercake.silv_membership_events
        (event_id, event_nk, event_type, event_subtype, event_date, source_enr_id, contact_no, grade_id,
         assessment_route_id, rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id,
         campaign_year, campaign_quarter, payment_method_id, payment_method_carried, payer_type_id,
         payer_type_carried, concession_type_id, concession_type_carried, subs_amount_gbp,
         invoiced_subtotal_gbp, amount_status, local_group_id, contact_country_id, paid_amount_gbp)
    VALUES (103, N'RN:PA15:2025', 'Renewal', 'Standard', '2024-11-01', NULL, N'PA15', 2, 0, 0, 0, 1, 1, 1,
            2025, 'Q1', 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 0, 1, NULL);

    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_subtype, event_date, date_id, contact_no, grade_id,
         assessment_route_id, rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id,
         campaign_year, campaign_quarter, payment_method_id, payment_method_carried, payer_type_id,
         payer_type_carried, concession_type_id, concession_type_carried, subs_amount_gbp,
         invoiced_subtotal_gbp, amount_status, local_group_id, contact_country_id, paid_amount_gbp)
    VALUES (103, 'Renewal', 'Standard', '2024-11-01', 0, N'PA15', 2, 0, 0, 0, 1, 1, 1,
            2025, 'Q1', 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, 0, 1, NULL);

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID],
         [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES (8201, N'PA14', 2025, '2024-10-25', '2024-10-25', 7114, 9201, N'INV-PA14', 'Fully Paid', 250.000000),
           (8202, N'PA15', NULL, '2024-11-01', '2024-11-01', 7115, 9202, N'INV-PA15', 'Fully Paid', 75.000000);

    EXEC Layercake.usp_run_payment_segments @run_id = 'E0000000-0000-0000-0000-000000000355', @as_of_date = '2026-06-15';

    SELECT e.event_id, e.paid_amount_gbp
    INTO #ActualSilver
    FROM Layercake.silv_membership_events AS e;

    SELECT f.event_id, f.paid_amount_gbp
    INTO #ActualGold
    FROM Layercake.fact_membership_events AS f;

    SELECT v.event_id, v.paid_amount_gbp
    INTO #ExpectedEvents
    FROM (VALUES (101, CAST(450.0000 AS decimal(19, 4))), (102, 200.0000), (103, NULL)) AS v (event_id, paid_amount_gbp);

    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualSilver';
    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualGold';

    CREATE TABLE #Report
    (
        campaign_year int NULL,
        measure varchar(40) COLLATE DATABASE_DEFAULT NULL,
        category nvarchar(100) COLLATE DATABASE_DEFAULT NULL,
        value decimal(19, 4) NULL
    );

    INSERT INTO #Report (campaign_year, measure, category, value)
    EXEC Layercake.usp_report_last_full_year_totals @as_of_date = '2026-06-15';

    SELECT r.campaign_year, r.measure, r.category, r.value
    INTO #ActualPaid
    FROM #Report AS r
    WHERE r.measure IN ('paid_amount_gbp_total', 'paid_amount_gbp_no_event_total');

    SELECT v.campaign_year, v.measure, v.category, v.value
    INTO #ExpectedPaid
    FROM (VALUES
        (2025, CAST('paid_amount_gbp_total' AS varchar(40)), CAST(NULL AS nvarchar(100)), CAST(650.0000 AS decimal(19, 4))),
        (2025, 'paid_amount_gbp_no_event_total', NULL, 250.0000)
    ) AS v (campaign_year, measure, category, value);

    EXEC tSQLt.AssertEqualsTable '#ExpectedPaid', '#ActualPaid';
END;
GO
