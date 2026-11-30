EXEC tSQLt.NewTestClass 'test_MOD035_dev';
GO

CREATE PROCEDURE test_MOD035_dev.[SetUp]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.ref_campaign_year_config';
    EXEC tSQLt.FakeTable 'Layercake.silv_payment_events';
    EXEC tSQLt.FakeTable 'Layercake.silv_member_year_attributes', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.silv_event_amount', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_payment_method', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_concession_type', @Defaults = 1;

    INSERT INTO Layercake.ref_campaign_year_config (campaign_year, campaign_year_start, campaign_year_end, bulk_lapse_date)
    VALUES (2025, '2024-10-01', '2025-09-30', '2025-06-01'),
           (2026, '2025-10-01', '2026-09-30', '2026-05-01');

    INSERT INTO Layercake.silv_ref_payment_method (id, payment_method_name, source_code)
    VALUES (0, 'Unknown', NULL);

    INSERT INTO Layercake.silv_ref_concession_type (id, concession_type_bk, concession_type_name, item_code, is_full_concession, is_perpetual)
    VALUES (0, NULL, N'Unknown', NULL, 0, 0);
END;
GO

CREATE PROCEDURE test_MOD035_dev.[Capture report]
AS
BEGIN
    INSERT INTO #Report (campaign_year, measure, category, value)
    EXEC Layercake.usp_report_last_full_year_totals @as_of_date = '2026-06-15';
END;
GO

CREATE PROCEDURE test_MOD035_dev.[test with no payments and no events both paid measures are returned NULL]
AS
BEGIN
    CREATE TABLE #Report
    (
        campaign_year int NULL,
        measure varchar(40) COLLATE DATABASE_DEFAULT NULL,
        category nvarchar(100) COLLATE DATABASE_DEFAULT NULL,
        value decimal(19, 4) NULL
    );
    EXEC test_MOD035_dev.[Capture report];

    SELECT r.campaign_year, r.measure, r.category, r.value
    INTO #Actual
    FROM #Report AS r
    WHERE r.measure IN ('paid_amount_gbp_total', 'paid_amount_gbp_no_event_total');

    SELECT v.campaign_year, v.measure, v.category, v.value
    INTO #Expected
    FROM (VALUES
        (2025, CAST('paid_amount_gbp_total' AS varchar(40)), CAST(NULL AS nvarchar(100)), CAST(NULL AS decimal(19, 4))),
        (2025, 'paid_amount_gbp_no_event_total', NULL, NULL)
    ) AS v (campaign_year, measure, category, value);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD035_dev.[test a no event contact year netting to zero gives 0 and a negative one reduces the no event total]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_event_amount', @Defaults = 1;

    -- Z1 nets to 0 (payment and reversal); Z2 is a net refund of -15; Z3's event is for 2024, so its 2025 payment has no event
    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (9001, N'Z1', 2025, '2024-10-15', '2024-10-15', N'INV-Z1', 'Fully Paid', 100.000000, 0),
           (9002, N'Z1', 2025, '2024-11-15', '2024-11-15', N'INV-Z1', 'Fully Paid', -100.000000, 0),
           (9003, N'Z2', 2025, '2024-12-15', '2024-12-15', N'INV-Z2', 'Fully Paid', -15.000000, 0),
           (9004, N'Z3', 2025, '2025-01-15', '2025-01-15', N'INV-Z3', 'Fully Paid', 40.005000, 0);

    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, event_date, amount_campaign_year, invoice_rec_id,
         match_outcome, subs_amount_gbp, invoiced_subtotal_gbp, amount_status, paid_amount_gbp)
    VALUES (N'RN:Z3:2024', 501, N'Z3', 'Renewal', '2023-10-15', 2024, NULL, 'No eligible invoice', NULL, NULL, 'No invoice', NULL);

    CREATE TABLE #Report
    (
        campaign_year int NULL,
        measure varchar(40) COLLATE DATABASE_DEFAULT NULL,
        category nvarchar(100) COLLATE DATABASE_DEFAULT NULL,
        value decimal(19, 4) NULL
    );
    EXEC test_MOD035_dev.[Capture report];

    DECLARE @no_event decimal(19, 4) =
        (SELECT r.value FROM #Report AS r WHERE r.measure = 'paid_amount_gbp_no_event_total');
    -- 0 - 15 + 40.005 summed at source precision, then rounded once to 4 dp
    DECLARE @expected decimal(19, 4) = 25.0050;

    EXEC tSQLt.AssertEquals @Expected = @expected, @Actual = @no_event;
END;
GO

CREATE PROCEDURE test_MOD035_dev.[test a paid no event total too large for decimal 19 4 raises 8115 instead of a wrong value]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (9101, N'Z9', 2025, '2024-10-15', '2024-10-15', N'INV-Z9', 'Fully Paid', 9999999999999999.000000, 0);

    CREATE TABLE #Report
    (
        campaign_year int NULL,
        measure varchar(40) COLLATE DATABASE_DEFAULT NULL,
        category nvarchar(100) COLLATE DATABASE_DEFAULT NULL,
        value decimal(19, 4) NULL
    );

    EXEC tSQLt.ExpectException @ExpectedErrorNumber = 8115;
    EXEC test_MOD035_dev.[Capture report];
END;
GO

CREATE PROCEDURE test_MOD035_dev.[Spy segment loads]
AS
BEGIN
    -- each stand-in records its call in order, so the run order can be checked
    DECLARE @cmd nvarchar(400) = N'INSERT INTO #calls (proc_name, run_id) VALUES (OBJECT_NAME(@@PROCID), @run_id);';

    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_subs_invoice', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_subs_invoice_line', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_corporate_subscription', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_concession', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_subs_payment', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_ref_invoice_line_type', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_ref_currency', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_ref_concession_type', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_dim_payment_method', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_dim_payer_type', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_dim_currency', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_dim_concession_type', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_member_year_attributes', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_event_amount', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_data_anomaly_segment', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_data_anomaly_invoice', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_membership_events_segments', @cmd;
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_fact_membership_events_segments', @cmd;
END;
GO

CREATE PROCEDURE test_MOD035_dev.[test the run calls the payment load after the other bronze loads and before the silver lists under its run id]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
    CREATE TABLE #calls
    (
        call_no int IDENTITY(1, 1) NOT NULL,
        proc_name nvarchar(128) COLLATE DATABASE_DEFAULT NOT NULL,
        run_id uniqueidentifier NULL
    );
    EXEC test_MOD035_dev.[Spy segment loads];

    DECLARE @run_id uniqueidentifier = 'D0000000-0000-0000-0000-000000000035';
    EXEC Layercake.usp_run_payment_segments @run_id = @run_id, @as_of_date = '2026-06-15';

    SELECT c.call_no, c.proc_name, CASE WHEN c.run_id = @run_id THEN 1 ELSE 0 END AS under_run
    INTO #Actual
    FROM #calls AS c
    WHERE c.call_no BETWEEN 4 AND 6;

    SELECT v.call_no, v.proc_name, v.under_run
    INTO #Expected
    FROM (VALUES
        (4, CAST(N'usp_load_brnz_concession' AS nvarchar(128)) COLLATE DATABASE_DEFAULT, 1),
        (5, N'usp_load_brnz_subs_payment', 1),
        (6, N'usp_load_silv_ref_invoice_line_type', 1)
    ) AS v (call_no, proc_name, under_run);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    DECLARE @calls int = (SELECT COUNT(*) FROM #calls);
    EXEC tSQLt.AssertEquals @Expected = 18, @Actual = @calls;
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD035_dev.[test a failing payment load fails the run re raises and calls no later load]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
    CREATE TABLE #calls
    (
        call_no int IDENTITY(1, 1) NOT NULL,
        proc_name nvarchar(128) COLLATE DATABASE_DEFAULT NOT NULL,
        run_id uniqueidentifier NULL
    );
    EXEC test_MOD035_dev.[Spy segment loads];
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_subs_payment', N'THROW 50999, N''payment load failed'', 1;';

    DECLARE @run_id uniqueidentifier = 'D0000000-0000-0000-0000-000000000036';

    BEGIN TRY
        EXEC Layercake.usp_run_payment_segments @run_id = @run_id, @as_of_date = '2026-06-15';
        EXEC tSQLt.Fail N'usp_run_payment_segments did not re-raise the payment load error.';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 50999 THROW;
    END CATCH;

    SELECT l.status, CASE WHEN l.error_message LIKE N'%payment load failed%' THEN 1 ELSE 0 END AS has_message
    INTO #ActualRun
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id AND l.layer = 'run' AND l.step_name = 'usp_run_payment_segments';

    SELECT v.status, v.has_message
    INTO #ExpectedRun
    FROM (VALUES (CAST('Failed' AS varchar(10)), 1)) AS v (status, has_message);

    EXEC tSQLt.AssertEqualsTable '#ExpectedRun', '#ActualRun';

    -- only the four earlier bronze loads ran
    DECLARE @calls int = (SELECT COUNT(*) FROM #calls);
    EXEC tSQLt.AssertEquals @Expected = 4, @Actual = @calls;
END;
GO
