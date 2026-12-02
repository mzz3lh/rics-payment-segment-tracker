EXEC tSQLt.NewTestClass 'test_MOD038';
GO

CREATE PROCEDURE test_MOD038.[SetUp]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment';
    EXEC tSQLt.FakeTable 'Layercake.fact_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.fact_paid_amount_no_event';
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
END;
GO

CREATE PROCEDURE test_MOD038.[Arrange S29]
AS
BEGIN
    -- live bronze as usp_load_brnz_subs_payment lands S29 (AC-029-01)
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (38001, N'PG1', 2026, 'Fully Paid', 400.00, 0),
           (38002, N'PG2', 2026, 'Bad Debt Write Off', 120.00, 0),
           (38003, N'PG2', 2026, 'Fully Paid', 30.00, 0),
           (38004, N'PG3', 2026, 'Fully Paid', 80.00, 0),
           (38005, N'PG4', 2026, 'Fully Paid', 100.00, 0),
           (38006, N'PG4', 2026, 'No Payment', -100.00, 0),
           (38007, N'PG5', 2026, 'Fully Paid', 50.00, 0),
           (38008, N'PG5', 2026, 'No Payment', -50.00, 0),
           (38009, N'PG6', 2025, 'Fully Paid', 30.00, 0),
           (38010, N'PG6', 2026, 'Fully Paid', 200.00, 0),
           (38011, N'PG3', NULL, 'Fully Paid', 75.00, 0);

    -- gold events as the MOD-036 loads leave them for S29
    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_date, contact_no, campaign_year, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3601, 'Renewal', '2025-10-15', N'PG1', 2026, 2026, 400.00, 0.00),
           (3602, 'Join', '2023-11-01', N'PG2', 2024, 2024, NULL, NULL),
           (3603, 'Lapse', '2026-02-01', N'PG2', 2026, NULL, NULL, NULL),
           (3604, 'Renewal', '2025-10-20', N'PG4', 2026, 2026, 0.00, 0.00),
           (3606, 'Join', '2025-09-15', N'PG6', 2025, 2026, 200.00, 0.00);

    -- gold no-event fact as the MOD-037 load leaves it for S29
    INSERT INTO Layercake.fact_paid_amount_no_event (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (N'PG2', 2026, 150.00, 120.00),
           (N'PG3', 2026, 80.00, 0.00),
           (N'PG5', 2026, 0.00, 0.00),
           (N'PG6', 2025, 30.00, 0.00);
END;
GO

CREATE PROCEDURE test_MOD038.[Spy run steps]
AS
BEGIN
    -- every step of the daily run except the gold paid amount check and the gold no-event load (each test spies that one itself)
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_bronze';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silver';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_gold';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_daily_count';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_fact_daily_member_count_detail';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_subs_invoice';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_subs_invoice_line';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_corporate_subscription';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_concession';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_subs_payment';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_ref_invoice_line_type';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_ref_currency';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_ref_concession_type';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_dim_payment_method';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_dim_payer_type';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_dim_currency';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_dim_concession_type';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_member_year_attributes';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_event_amount';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_paid_amount_no_event';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_data_anomaly_segment';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_data_anomaly_invoice';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_membership_events_segments';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_fact_membership_events_segments';
END;
GO

CREATE PROCEDURE test_MOD038.[test TC-038-001 after a daily run on S29 the reconciliation returns exactly the 2025 2026 and no-year rows]
AS
BEGIN
    EXEC test_MOD038.[Arrange S29];
    EXEC test_MOD038.[Spy run steps];
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_fact_paid_amount_no_event';

    EXEC Layercake.usp_run_daily_load;

    DECLARE @run_status varchar(10) =
        (SELECT l.status FROM Layercake.etl_run_log AS l WHERE l.layer = 'run' AND l.step_name = 'usp_run_daily_load');
    EXEC tSQLt.AssertEquals @Expected = 'Success', @Actual = @run_status, @Message = N'S29 daily run should end Success';

    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    SELECT v.campaign_year, v.source_as_landed, v.carried_on_events, v.carried_by_no_event, v.bad_debt_write_off
    INTO #Expected
    FROM (VALUES (2025, CAST(30.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)), CAST(30.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6))),
                 (2026, CAST(830.00 AS decimal(38,6)), CAST(600.00 AS decimal(38,6)), CAST(230.00 AS decimal(38,6)), CAST(120.00 AS decimal(38,6))),
                 (CAST(NULL AS int), CAST(75.00 AS decimal(38,6)), CAST(NULL AS decimal(38,6)), CAST(NULL AS decimal(38,6)), CAST(NULL AS decimal(38,6))))
         AS v(campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off);

    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#Actual';
END;
GO

CREATE PROCEDURE test_MOD038.[test TC-038-002 on S29 source as landed equals carried on events plus carried by no event on every year row]
AS
BEGIN
    EXEC test_MOD038.[Arrange S29];

    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    DECLARE @year_rows int = (SELECT COUNT(*) FROM #Actual AS a WHERE a.campaign_year IS NOT NULL);
    DECLARE @differing int =
        (SELECT COUNT(*)
         FROM #Actual AS a
         WHERE a.campaign_year IS NOT NULL
           AND (a.source_as_landed IS NULL OR a.carried_on_events IS NULL OR a.carried_by_no_event IS NULL
                OR a.source_as_landed <> a.carried_on_events + a.carried_by_no_event));

    EXEC tSQLt.AssertEquals @Expected = 2, @Actual = @year_rows, @Message = N'rows with a Campaign Year';
    EXEC tSQLt.AssertEquals @Expected = 0, @Actual = @differing, @Message = N'year rows where source_as_landed <> carried_on_events + carried_by_no_event';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD038.[test TC-038-003 after the failed run of AC-031-03 the gold-only year 2024 is visible]
AS
BEGIN
    EXEC test_MOD038.[Arrange S29];
    EXEC test_MOD038.[Spy run steps];
    -- stand-in for one run: the real S29 rows (already in gold) plus (PG7, 2024, 15.00); live bronze has no 2024 row
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_fact_paid_amount_no_event',
        @CommandToExecute = N'INSERT INTO Layercake.fact_paid_amount_no_event (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp) VALUES (N''PG7'', 2024, 15.00, 0.00);';

    BEGIN TRY
        EXEC Layercake.usp_run_daily_load;
        EXEC tSQLt.Fail 'the daily run raised no error although gold holds a year bronze does not';
    END TRY
    BEGIN CATCH
        IF ERROR_MESSAGE() NOT LIKE N'%2024%' THROW;
    END CATCH;

    DECLARE @run_status varchar(10) =
        (SELECT l.status FROM Layercake.etl_run_log AS l WHERE l.layer = 'run' AND l.step_name = 'usp_run_daily_load');
    EXEC tSQLt.AssertEquals @Expected = 'Failed', @Actual = @run_status, @Message = N'the daily run row should be Failed';

    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    SELECT v.campaign_year, v.source_as_landed, v.carried_on_events, v.carried_by_no_event, v.bad_debt_write_off
    INTO #Expected
    FROM (VALUES (2024, CAST(0.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)), CAST(15.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6))),
                 (2025, CAST(30.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)), CAST(30.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6))),
                 (2026, CAST(830.00 AS decimal(38,6)), CAST(600.00 AS decimal(38,6)), CAST(230.00 AS decimal(38,6)), CAST(120.00 AS decimal(38,6))),
                 (CAST(NULL AS int), CAST(75.00 AS decimal(38,6)), CAST(NULL AS decimal(38,6)), CAST(NULL AS decimal(38,6)), CAST(NULL AS decimal(38,6))))
         AS v(campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off);

    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#Actual';
END;
GO

CREATE PROCEDURE test_MOD038.[test TC-038-004 on the PH1 and PH2 set the reconciliation returns 2026 at 0.0002 on both sides]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (38201, N'PH1', 2026, 'Fully Paid', 0.000050, 0),
           (38202, N'PH2', 2026, 'Fully Paid', 0.000050, 0);
    INSERT INTO Layercake.fact_paid_amount_no_event (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (N'PH1', 2026, 0.0001, 0.0000),
           (N'PH2', 2026, 0.0001, 0.0000);

    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    SELECT v.campaign_year, v.source_as_landed, v.carried_on_events, v.carried_by_no_event, v.bad_debt_write_off
    INTO #Expected
    FROM (VALUES (2026, CAST(0.0002 AS decimal(38,6)), CAST(0.0000 AS decimal(38,6)), CAST(0.0002 AS decimal(38,6)), CAST(0.0000 AS decimal(38,6))))
         AS v(campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off);

    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#Actual';
END;
GO

CREATE PROCEDURE test_MOD038.[test TC-038-005 source and Bad Debt Write Off are rounded per contact-year to 4 dp before summing by year]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (38301, N'PR1', 2027, 'Bad Debt Write Off', 0.000030, 0),
           (38302, N'PR1', 2027, 'Bad Debt Write Off', 0.000030, 0),
           (38303, N'PR2', 2027, 'Bad Debt Write Off', 0.000050, 0),
           (38304, N'PR3', 2027, 'Bad Debt Write Off', 0.000050, 0),
           (38305, N'PR4', 2027, 'Fully Paid', 10.000000, 0),
           (38306, N'PR4', 2027, 'Bad Debt Write Off', 2.345678, 0),
           (38307, N'PR5', NULL, 'Bad Debt Write Off', 12.345678, 0);
    INSERT INTO Layercake.fact_paid_amount_no_event (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (N'PR1', 2027, 0.0001, 0.0001),
           (N'PR2', 2027, 0.0001, 0.0001),
           (N'PR3', 2027, 0.0001, 0.0001),
           (N'PR4', 2027, 12.3457, 2.3457);

    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    SELECT v.campaign_year, v.source_as_landed, v.carried_on_events, v.carried_by_no_event, v.bad_debt_write_off
    INTO #Expected
    FROM (VALUES (2027, CAST(12.3460 AS decimal(38,6)), CAST(0.0000 AS decimal(38,6)), CAST(12.3460 AS decimal(38,6)), CAST(2.3460 AS decimal(38,6))),
                 (CAST(NULL AS int), CAST(12.3457 AS decimal(38,6)), CAST(NULL AS decimal(38,6)), CAST(NULL AS decimal(38,6)), CAST(NULL AS decimal(38,6))))
         AS v(campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off);

    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#Actual';
END;
GO

CREATE PROCEDURE test_MOD038.[test TC-038-006 years come from live bronze or gold paid amounts only and gold-only years show 0 on the bronze side]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (38101, N'Q1', 2026, 'Fully Paid', 100.00, 0),
           (38102, N'Q2', 2026, 'Bad Debt Write Off', 999.00, 1),
           (38103, N'Q3', 2023, 'Fully Paid', NULL, 0),
           (38104, N'Q4', 2021, 'Fully Paid', 50.00, 1),
           (38105, N'Q5', NULL, 'Fully Paid', 20.00, 1);
    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_date, contact_no, campaign_year, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3701, 'Renewal', '2025-10-12', N'Q1', 2026, 2026, 100.00, 0.00),
           (3702, 'Join', '2026-08-01', N'Q7', 2026, 2027, NULL, NULL),
           (3703, 'Lapse', '2026-03-01', N'Q1', 2026, NULL, NULL, NULL),
           (3704, 'Renewal', '2021-10-05', N'Q8', 2022, 2022, 5.00, 5.00);
    INSERT INTO Layercake.fact_paid_amount_no_event (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (N'Q6', 2024, 15.00, 15.00);

    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    SELECT v.campaign_year, v.source_as_landed, v.carried_on_events, v.carried_by_no_event, v.bad_debt_write_off
    INTO #Expected
    FROM (VALUES (2022, CAST(0.00 AS decimal(38,6)), CAST(5.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6))),
                 (2023, CAST(0.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6))),
                 (2024, CAST(0.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)), CAST(15.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6))),
                 (2026, CAST(100.00 AS decimal(38,6)), CAST(100.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6))))
         AS v(campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off);

    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#Actual';
END;
GO

CREATE PROCEDURE test_MOD038.[test TC-038-007 the as-of date is ignored and a call changes no table including etl_run_log]
AS
BEGIN
    EXEC test_MOD038.[Arrange S29];
    INSERT INTO Layercake.etl_run_log (run_id, layer, step_name, status, rows_inserted, rows_updated, rows_deleted)
    VALUES ('E0000000-0000-0000-0000-000000000038', 'gold', 'gold_paid_amount_check', 'Success', 0, 0, 0);

    SELECT * INTO #before_bronze FROM Layercake.brnz_subs_payment;
    SELECT * INTO #before_events FROM Layercake.fact_membership_events;
    SELECT * INTO #before_no_event FROM Layercake.fact_paid_amount_no_event;
    SELECT * INTO #before_log FROM Layercake.etl_run_log;

    CREATE TABLE #ActualDefault
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    CREATE TABLE #ActualNull
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    CREATE TABLE #Actual2020
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    INSERT INTO #ActualDefault (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;
    INSERT INTO #ActualNull (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation @as_of_date = NULL;
    INSERT INTO #Actual2020 (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation @as_of_date = '2020-01-01';

    SELECT v.campaign_year, v.source_as_landed, v.carried_on_events, v.carried_by_no_event, v.bad_debt_write_off
    INTO #Expected
    FROM (VALUES (2025, CAST(30.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)), CAST(30.00 AS decimal(38,6)), CAST(0.00 AS decimal(38,6))),
                 (2026, CAST(830.00 AS decimal(38,6)), CAST(600.00 AS decimal(38,6)), CAST(230.00 AS decimal(38,6)), CAST(120.00 AS decimal(38,6))),
                 (CAST(NULL AS int), CAST(75.00 AS decimal(38,6)), CAST(NULL AS decimal(38,6)), CAST(NULL AS decimal(38,6)), CAST(NULL AS decimal(38,6))))
         AS v(campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off);

    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#ActualDefault', @Message = N'call with no argument';
    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#ActualNull', @Message = N'call with @as_of_date NULL';
    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#Actual2020', @Message = N'call with @as_of_date 2020-01-01';

    SELECT * INTO #after_bronze FROM Layercake.brnz_subs_payment;
    SELECT * INTO #after_events FROM Layercake.fact_membership_events;
    SELECT * INTO #after_no_event FROM Layercake.fact_paid_amount_no_event;
    SELECT * INTO #after_log FROM Layercake.etl_run_log;

    EXEC tSQLt.AssertEqualsTable @Expected = '#before_bronze', @Actual = '#after_bronze', @Message = N'brnz_subs_payment changed';
    EXEC tSQLt.AssertEqualsTable @Expected = '#before_events', @Actual = '#after_events', @Message = N'fact_membership_events changed';
    EXEC tSQLt.AssertEqualsTable @Expected = '#before_no_event', @Actual = '#after_no_event', @Message = N'fact_paid_amount_no_event changed';
    EXEC tSQLt.AssertEqualsTable @Expected = '#before_log', @Actual = '#after_log', @Message = N'etl_run_log changed';
END;
GO

CREATE PROCEDURE test_MOD038.[test TC-038-008 the definition references only Layercake objects]
AS
BEGIN
    DECLARE @object_id int = OBJECT_ID(N'Layercake.usp_report_paid_amount_reconciliation', N'P');
    DECLARE @exists int = CASE WHEN @object_id IS NULL THEN 0 ELSE 1 END;
    EXEC tSQLt.AssertEquals @Expected = 1, @Actual = @exists, @Message = N'Layercake.usp_report_paid_amount_reconciliation should exist as a procedure';

    DECLARE @outside int =
        (SELECT COUNT(*)
         FROM sys.sql_expression_dependencies AS d
         WHERE d.referencing_id = @object_id
           AND (d.referenced_server_name IS NOT NULL
                OR d.referenced_database_name IS NOT NULL
                OR (d.referenced_schema_name IS NOT NULL AND d.referenced_schema_name <> N'Layercake')));
    EXEC tSQLt.AssertEquals @Expected = 0, @Actual = @outside, @Message = N'references outside the Layercake schema';

    DECLARE @reads_no_event_fact int =
        (SELECT COUNT(*)
         FROM sys.sql_expression_dependencies AS d
         WHERE d.referencing_id = @object_id
           AND d.referenced_schema_name = N'Layercake'
           AND d.referenced_entity_name = N'fact_paid_amount_no_event');
    EXEC tSQLt.AssertEquals @Expected = 1, @Actual = @reads_no_event_fact, @Message = N'the procedure should reference Layercake.fact_paid_amount_no_event';
END;
GO

CREATE PROCEDURE test_MOD038.[test TC-038-009 the procedure takes only @as_of_date date and returns the five-column aggregate shape with no argument]
AS
BEGIN
    EXEC test_MOD038.[Arrange S29];

    SELECT CAST(p.name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS parameter_name,
           CAST(TYPE_NAME(p.user_type_id) AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS type_name,
           p.is_output
    INTO #ActualParams
    FROM sys.parameters AS p
    WHERE p.object_id = OBJECT_ID(N'Layercake.usp_report_paid_amount_reconciliation', N'P');

    SELECT CAST(N'@as_of_date' AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS parameter_name,
           CAST(N'date' AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS type_name,
           CAST(0 AS bit) AS is_output
    INTO #ExpectedParams;

    EXEC tSQLt.AssertEqualsTable @Expected = '#ExpectedParams', @Actual = '#ActualParams', @Message = N'parameters';

    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );
    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    DECLARE @rows int = (SELECT COUNT(*) FROM #Actual);
    EXEC tSQLt.AssertEquals @Expected = 3, @Actual = @rows, @Message = N'rows returned with no argument into the five-column shape';
END;
GO

CREATE PROCEDURE test_MOD038.[test TC-038-010 the gold columns the data lineage and release notes describe exist with their types]
AS
BEGIN
    SELECT CAST(PARSENAME(r.OriginalName, 1) AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS table_name,
           CAST(c.name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS column_name,
           CAST(CASE WHEN TYPE_NAME(c.user_type_id) = N'decimal'
                     THEN CONCAT(N'decimal(', c.precision, N',', c.scale, N')')
                     ELSE TYPE_NAME(c.user_type_id) END AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS type_desc,
           c.is_nullable
    INTO #Actual
    FROM tSQLt.Private_RenamedObjectLog AS r
    JOIN sys.columns AS c
      ON c.object_id = r.ObjectId
    WHERE PARSENAME(r.OriginalName, 2) = N'Layercake'
      AND PARSENAME(r.OriginalName, 1) IN (N'fact_membership_events', N'fact_paid_amount_no_event')
      AND c.name IN (N'campaign_year', N'amount_campaign_year', N'paid_amount_gbp', N'paid_bad_debt_write_off_gbp')
      AND NOT (PARSENAME(r.OriginalName, 1) = N'fact_membership_events' AND c.name = N'campaign_year');

    SELECT CAST(v.table_name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS table_name,
           CAST(v.column_name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS column_name,
           CAST(v.type_desc AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS type_desc,
           CAST(v.is_nullable AS bit) AS is_nullable
    INTO #Expected
    FROM (VALUES (N'fact_membership_events', N'amount_campaign_year', N'int', 1),
                 (N'fact_membership_events', N'paid_amount_gbp', N'decimal(19,4)', 1),
                 (N'fact_membership_events', N'paid_bad_debt_write_off_gbp', N'decimal(19,4)', 1),
                 (N'fact_paid_amount_no_event', N'campaign_year', N'int', 0),
                 (N'fact_paid_amount_no_event', N'paid_amount_gbp', N'decimal(19,4)', 0),
                 (N'fact_paid_amount_no_event', N'paid_bad_debt_write_off_gbp', N'decimal(19,4)', 0))
         AS v(table_name, column_name, type_desc, is_nullable);

    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#Actual';
END;
GO
