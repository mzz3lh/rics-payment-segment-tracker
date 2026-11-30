EXEC tSQLt.NewTestClass 'test_MOD033_dev';
GO

CREATE PROCEDURE test_MOD033_dev.[test the load logs one bronze row named brnz_subs_payment under the given run_id]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = 'D0000000-0000-0000-0000-000000000033';

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Subs.vwSubsPayments ([Rec ID], [Contact No], [Campaign Year], [Subs Paid GBP])
    VALUES (7001, N'D1', 2025, 10.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT layer, step_name, status, rows_inserted, rows_updated, rows_deleted
    INTO #Actual
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    SELECT CAST(v.layer AS varchar(12)) AS layer, CAST(v.step_name AS varchar(128)) AS step_name,
           CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #Expected
    FROM (VALUES ('bronze', 'brnz_subs_payment', 'Success', 1, 0, 0))
        AS v(layer, step_name, status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD033_dev.[test an unchanged row that reappears is restored and counted as one update with _loaded_at kept]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (7101, N'D11', 2025, '2025-01-01', '2025-01-01', N'INV-7101', 'Fully Paid', 50.000000, '2020-01-01', '2020-06-01', 1, '2020-06-01');

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (7101, N'D11', 2025, '2025-01-01', '2025-01-01', N'INV-7101', 'Fully Paid', 50.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT rec_id, _loaded_at, _is_deleted, _deleted_at,
           CASE WHEN _updated_at > '2020-06-01' THEN 'refreshed' ELSE 'kept' END AS updated_at_state
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id, CAST(v._loaded_at AS datetime2(3)) AS _loaded_at,
           CAST(v._is_deleted AS bit) AS _is_deleted, CAST(v._deleted_at AS datetime2(3)) AS _deleted_at,
           CAST(v.updated_at_state AS varchar(9)) AS updated_at_state
    INTO #Expected
    FROM (VALUES (7101, '2020-01-01', 0, NULL, 'refreshed')) AS v(rec_id, _loaded_at, _is_deleted, _deleted_at, updated_at_state);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT status, rows_inserted, rows_updated, rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    SELECT CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0, 1, 0)) AS v(status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD033_dev.[test a row already soft deleted and still absent is left untouched and not counted again]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (7201, N'D21', 2025, '2025-01-01', '2025-01-01', N'INV-7201', 'Fully Paid', 70.000000, '2020-01-01', '2020-06-01', 1, '2020-06-01');

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT rec_id, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id, CAST(v.subs_paid_gbp AS numeric(38,6)) AS subs_paid_gbp,
           CAST(v._loaded_at AS datetime2(3)) AS _loaded_at, CAST(v._updated_at AS datetime2(3)) AS _updated_at,
           CAST(v._is_deleted AS bit) AS _is_deleted, CAST(v._deleted_at AS datetime2(3)) AS _deleted_at
    INTO #Expected
    FROM (VALUES (7201, 70.000000, '2020-01-01', '2020-06-01', 1, '2020-06-01'))
        AS v(rec_id, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT status, rows_inserted, rows_updated, rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    SELECT CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0, 0, 0)) AS v(status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD033_dev.[test a null Contact No fails with 515 logs Failed and leaves bronze unchanged]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();
    DECLARE @log_rows int, @failed_rows int;

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (7301, N'D31', 2025, '2025-01-01', '2025-01-01', N'INV-7301', 'Fully Paid', 30.000000, '2020-01-01', '2020-01-01', 0, NULL);

    INSERT INTO Subs.vwSubsPayments ([Rec ID], [Contact No], [Campaign Year], [Subs Paid GBP])
    VALUES (7301, N'D31', 2025, 35.000000),
           (7302, NULL,   2025, 20.000000);

    SELECT rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at
    INTO #Before
    FROM Layercake.brnz_subs_payment;

    BEGIN TRY
        EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;
        EXEC tSQLt.Fail 'usp_load_brnz_subs_payment must fail on a NULL Contact No';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 515 THROW;
    END CATCH;

    SELECT rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at
    INTO #After
    FROM Layercake.brnz_subs_payment;

    EXEC tSQLt.AssertEqualsTable '#Before', '#After', 'brnz_subs_payment must be unchanged after the failed load';

    SELECT @log_rows = COUNT(*),
           @failed_rows = SUM(CASE WHEN status = 'Failed' AND error_message LIKE N'%(error 515,%' THEN 1 ELSE 0 END)
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    EXEC tSQLt.AssertEquals 1, @log_rows, 'The load must leave exactly one etl_run_log row for its run';
    EXEC tSQLt.AssertEquals 1, @failed_rows, 'The load''s row must end Failed with the 515 error in its message';
END;
GO
