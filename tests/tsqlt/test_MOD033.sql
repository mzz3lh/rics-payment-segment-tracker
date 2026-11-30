EXEC tSQLt.NewTestClass 'test_MOD033';
GO

CREATE PROCEDURE test_MOD033.[test TC-033-001 first load lands the six AC-028-01 rows 1:1 live and logs Success with 6 inserted]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();
    DECLARE @missing_audit int;

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Settle Amount GBP], [Subs Paid GBP])
    VALUES
        (8001, N'PA1',  2025, '2024-10-15', '2024-10-15', 18001, 28001, N'INV-8001', 'Fully Paid',     123.456789, 123.456789),
        (8002, N'PA1',  2025, '2024-11-01', '2024-11-01', 18002, 28002, N'INV-8001', 'Fully Paid',     300.000000, 300.000000),
        (8003, N'PA2',  2025, '2024-10-20', '2024-10-20', 18003, 28003, N'INV-8003', 'Partially Paid', 200.000000, 200.000000),
        (8004, N'PA6',  2025, '2025-01-10', '2025-01-10', 18004, 28004, N'INV-8004', 'Fully Paid',     -50.000000, -50.000000),
        (8005, N'PA8',  2025, '2024-12-01', '2024-12-01', 18005, 28005, N'INV-8005', 'Fully Credited', 300.000000, 0.000000),
        (8006, N'PA15', NULL, '2025-02-01', '2025-02-01', 18006, 28006, N'INV-8006', 'Fully Paid',      75.000000, 75.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _is_deleted, _deleted_at
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id,
           CAST(v.contact_no AS nvarchar(20)) AS contact_no,
           CAST(v.campaign_year AS int) AS campaign_year,
           CAST(v.trans_date AS date) AS trans_date,
           CAST(v.trans_date_adj AS date) AS trans_date_adj,
           CAST(v.invoice AS nvarchar(20)) AS invoice,
           CAST(v.payment_status AS varchar(36)) AS payment_status,
           CAST(v.subs_paid_gbp AS numeric(38,6)) AS subs_paid_gbp,
           CAST(v._is_deleted AS bit) AS _is_deleted,
           CAST(v._deleted_at AS datetime2(3)) AS _deleted_at
    INTO #Expected
    FROM (VALUES
        (8001, N'PA1',  2025, '2024-10-15', '2024-10-15', N'INV-8001', 'Fully Paid',     123.456789, 0, NULL),
        (8002, N'PA1',  2025, '2024-11-01', '2024-11-01', N'INV-8001', 'Fully Paid',     300.000000, 0, NULL),
        (8003, N'PA2',  2025, '2024-10-20', '2024-10-20', N'INV-8003', 'Partially Paid', 200.000000, 0, NULL),
        (8004, N'PA6',  2025, '2025-01-10', '2025-01-10', N'INV-8004', 'Fully Paid',     -50.000000, 0, NULL),
        (8005, N'PA8',  2025, '2024-12-01', '2024-12-01', N'INV-8005', 'Fully Credited',   0.000000, 0, NULL),
        (8006, N'PA15', NULL, '2025-02-01', '2025-02-01', N'INV-8006', 'Fully Paid',      75.000000, 0, NULL)
    ) AS v(rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _is_deleted, _deleted_at);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT @missing_audit = COUNT(*)
    FROM Layercake.brnz_subs_payment
    WHERE _loaded_at IS NULL OR _updated_at IS NULL;
    EXEC tSQLt.AssertEquals 0, @missing_audit, 'Every landed row must have _loaded_at and _updated_at';

    SELECT status, rows_inserted, rows_updated, rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    SELECT CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 6, 0, 0)) AS v(status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-002 second load on unchanged source changes nothing and logs 0 inserted 0 updated 0 deleted]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();
    DECLARE @r2 uniqueidentifier = NEWID();
    DECLARE @live int;

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (8001, N'PA1',  2025, '2024-10-15', '2024-10-15', 18001, 28001, N'INV-8001', 'Fully Paid',     123.456789),
        (8002, N'PA1',  2025, '2024-11-01', '2024-11-01', 18002, 28002, N'INV-8001', 'Fully Paid',     300.000000),
        (8003, N'PA2',  2025, '2024-10-20', '2024-10-20', 18003, 28003, N'INV-8003', 'Partially Paid', 200.000000),
        (8004, N'PA6',  2025, '2025-01-10', '2025-01-10', 18004, 28004, N'INV-8004', 'Fully Paid',     -50.000000),
        (8005, N'PA8',  2025, '2024-12-01', NULL,         18005, 28005, NULL,        'Fully Credited',   0.000000),
        (8006, N'PA15', NULL, '2025-02-01', '2025-02-01', 18006, 28006, N'INV-8006', NULL,              75.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT * INTO #Before FROM Layercake.brnz_subs_payment;

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r2;

    SELECT * INTO #After FROM Layercake.brnz_subs_payment;

    EXEC tSQLt.AssertEqualsTable '#Before', '#After';

    SELECT @live = COUNT(*) FROM Layercake.brnz_subs_payment WHERE _is_deleted = 0;
    EXEC tSQLt.AssertEquals 6, @live;

    SELECT status, rows_inserted, rows_updated, rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log
    WHERE run_id = @r2;

    SELECT CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0, 0, 0)) AS v(status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-003 extreme amounts and the largest Rec ID land with full precision and sign]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (8301,                N'PA31', 2025, '2024-10-01', '2024-10-01', 18301, 28301, N'INV-8301', 'Fully Paid',  12345678901234567890123456789012.123456),
        (8302,                N'PA32', 2025, '2024-10-01', '2024-10-01', 18302, 28302, N'INV-8302', 'Fully Paid',  -0.000001),
        (8303,                N'PA33', 2025, '2024-10-01', '2024-10-01', 18303, 28303, N'INV-8303', 'Fully Paid',  0.000000),
        (8304,                N'PA34', 2025, '2024-10-01', '2024-10-01', 18304, 28304, N'INV-8304', 'Fully Paid',  -99999999999999999999999999999999.999999),
        (9223372036854775807, N'PA35', 2025, '2024-10-01', '2024-10-01', 18305, 28305, N'INV-8305', 'Fully Paid',  10.500000);

    EXEC Layercake.usp_load_brnz_subs_payment;

    SELECT rec_id, contact_no, subs_paid_gbp, _is_deleted
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id,
           CAST(v.contact_no AS nvarchar(20)) AS contact_no,
           CAST(v.subs_paid_gbp AS numeric(38,6)) AS subs_paid_gbp,
           CAST(v._is_deleted AS bit) AS _is_deleted
    INTO #Expected
    FROM (VALUES
        (CAST(8301 AS bigint),                N'PA31', CAST(12345678901234567890123456789012.123456 AS numeric(38,6)), 0),
        (CAST(8302 AS bigint),                N'PA32', CAST(-0.000001 AS numeric(38,6)), 0),
        (CAST(8303 AS bigint),                N'PA33', CAST(0.000000 AS numeric(38,6)), 0),
        (CAST(8304 AS bigint),                N'PA34', CAST(-99999999999999999999999999999999.999999 AS numeric(38,6)), 0),
        (CAST(9223372036854775807 AS bigint), N'PA35', CAST(10.500000 AS numeric(38,6)), 0)
    ) AS v(rec_id, contact_no, subs_paid_gbp, _is_deleted);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-004 null optional source columns land as null and a null Subs Paid GBP is not defaulted to 0]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (8401, N'PA41', NULL, NULL,         NULL,         18401, 28401, NULL,        NULL,         NULL),
        (8402, N'PA42', 2024, '2023-10-05', '2023-10-05', 18402, 28402, N'INV-8402', 'Fully Paid', 40.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _is_deleted, _deleted_at
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id,
           CAST(v.contact_no AS nvarchar(20)) AS contact_no,
           CAST(v.campaign_year AS int) AS campaign_year,
           CAST(v.trans_date AS date) AS trans_date,
           CAST(v.trans_date_adj AS date) AS trans_date_adj,
           CAST(v.invoice AS nvarchar(20)) AS invoice,
           CAST(v.payment_status AS varchar(36)) AS payment_status,
           CAST(v.subs_paid_gbp AS numeric(38,6)) AS subs_paid_gbp,
           CAST(v._is_deleted AS bit) AS _is_deleted,
           CAST(v._deleted_at AS datetime2(3)) AS _deleted_at
    INTO #Expected
    FROM (VALUES
        (8401, N'PA41', NULL, NULL,         NULL,         NULL,        NULL,         NULL,      0, NULL),
        (8402, N'PA42', 2024, '2023-10-05', '2023-10-05', N'INV-8402', 'Fully Paid', 40.000000, 0, NULL)
    ) AS v(rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _is_deleted, _deleted_at);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT status, rows_inserted, rows_updated, rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    SELECT CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 2, 0, 0)) AS v(status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-005 string columns land byte for byte with case spaces and empty strings kept]
AS
BEGIN
    DECLARE @contact varbinary(40), @invoice varbinary(40), @status varbinary(36);
    DECLARE @exp_contact varbinary(40) = CAST(N'pa51 ' AS varbinary(40));
    DECLARE @exp_invoice varbinary(40) = CAST(N' inv-8501 ' AS varbinary(40));
    DECLARE @exp_status varbinary(36) = CAST('fully paid  ' AS varbinary(36));
    DECLARE @inv_len int, @status_len int;

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (8501, N'pa51 ', 2025, '2024-10-01', '2024-10-01', 18501, 28501, N' inv-8501 ', 'fully paid  ', 10.000000),
        (8502, N'PA52',  2025, '2024-10-01', '2024-10-01', 18502, 28502, N'',           '',             20.000000);

    EXEC Layercake.usp_load_brnz_subs_payment;

    SELECT @contact = CAST(contact_no AS varbinary(40)),
           @invoice = CAST(invoice AS varbinary(40)),
           @status  = CAST(payment_status AS varbinary(36))
    FROM Layercake.brnz_subs_payment
    WHERE rec_id = 8501;

    EXEC tSQLt.AssertEquals @exp_contact, @contact, 'contact_no of 8501 must keep its case and trailing space';
    EXEC tSQLt.AssertEquals @exp_invoice, @invoice, 'invoice of 8501 must keep its case and spaces';
    EXEC tSQLt.AssertEquals @exp_status, @status, 'payment_status of 8501 must keep its case and trailing spaces';

    SELECT @inv_len = DATALENGTH(invoice),
           @status_len = DATALENGTH(payment_status)
    FROM Layercake.brnz_subs_payment
    WHERE rec_id = 8502;

    EXEC tSQLt.AssertEquals 0, @inv_len, 'invoice of 8502 must be an empty string, not NULL';
    EXEC tSQLt.AssertEquals 0, @status_len, 'payment_status of 8502 must be an empty string, not NULL';
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-006 changed source row is updated in place and only it gets a new _updated_at]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (8601, N'PA2', 2025, '2024-10-20', '2024-10-20', N'INV-8601', 'Partially Paid', 200.000000, '2020-01-01', '2020-01-01', 0, NULL),
        (8602, N'PA1', 2025, '2024-10-15', '2024-10-15', N'INV-8602', 'Fully Paid',     450.000000, '2020-01-01', '2020-01-01', 0, NULL);

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (8601, N'PA2', 2025, '2024-10-20', '2024-10-20', 18601, 28601, N'INV-8601', 'Partially Paid', 250.000000),
        (8602, N'PA1', 2025, '2024-10-15', '2024-10-15', 18602, 28602, N'INV-8602', 'Fully Paid',     450.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT rec_id, subs_paid_gbp, _loaded_at, _is_deleted,
           CASE WHEN _updated_at > '2020-01-01' THEN 'refreshed' WHEN _updated_at = '2020-01-01' THEN 'kept' ELSE 'other' END AS updated_at_state
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id,
           CAST(v.subs_paid_gbp AS numeric(38,6)) AS subs_paid_gbp,
           CAST(v._loaded_at AS datetime2(3)) AS _loaded_at,
           CAST(v._is_deleted AS bit) AS _is_deleted,
           CAST(v.updated_at_state AS varchar(9)) AS updated_at_state
    INTO #Expected
    FROM (VALUES
        (8601, 250.000000, '2020-01-01', 0, 'refreshed'),
        (8602, 450.000000, '2020-01-01', 0, 'kept')
    ) AS v(rec_id, subs_paid_gbp, _loaded_at, _is_deleted, updated_at_state);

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

CREATE PROCEDURE test_MOD033.[test TC-033-007 a value that becomes null or a null that gets a value is landed as a change]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (8701, N'PA71', NULL, '2025-02-01', '2025-02-01', N'INV-8701', 'Fully Paid', 75.000000, '2020-01-01', '2020-01-01', 0, NULL),
        (8702, N'PA72', 2025, '2025-01-01', '2025-01-01', N'INV-8702', 'Fully Paid', 60.000000, '2020-01-01', '2020-01-01', 0, NULL),
        (8703, N'PA73', 2025, '2025-01-01', '2025-01-01', N'INV-8703', 'Fully Paid', NULL,      '2020-01-01', '2020-01-01', 0, NULL);

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (8701, N'PA71', 2025, '2025-02-01', '2025-02-01', 18701, 28701, N'INV-8701', 'Fully Paid', 75.000000),
        (8702, N'PA72', 2025, '2025-01-01', NULL,         18702, 28702, N'INV-8702', 'Fully Paid', 60.000000),
        (8703, N'PA73', 2025, '2025-01-01', '2025-01-01', 18703, 28703, N'INV-8703', 'Fully Paid', 30.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT rec_id, campaign_year, trans_date_adj, subs_paid_gbp, _is_deleted
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id,
           CAST(v.campaign_year AS int) AS campaign_year,
           CAST(v.trans_date_adj AS date) AS trans_date_adj,
           CAST(v.subs_paid_gbp AS numeric(38,6)) AS subs_paid_gbp,
           CAST(v._is_deleted AS bit) AS _is_deleted
    INTO #Expected
    FROM (VALUES
        (8701, 2025, '2025-02-01', 75.000000, 0),
        (8702, 2025, NULL,         60.000000, 0),
        (8703, 2025, '2025-01-01', 30.000000, 0)
    ) AS v(rec_id, campaign_year, trans_date_adj, subs_paid_gbp, _is_deleted);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT status, rows_inserted, rows_updated, rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    SELECT CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0, 3, 0)) AS v(status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-008 a case only or trailing space change in the source is landed]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();
    DECLARE @status varbinary(36), @invoice varbinary(40);
    DECLARE @exp_status varbinary(36) = CAST('FULLY PAID' AS varbinary(36));
    DECLARE @exp_invoice varbinary(40) = CAST(N'INV-8802 ' AS varbinary(40));

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (8801, N'PA81', 2025, '2025-01-01', '2025-01-01', N'INV-8801', 'Fully Paid', 80.000000, '2020-01-01', '2020-01-01', 0, NULL),
        (8802, N'PA82', 2025, '2025-01-01', '2025-01-01', N'INV-8802', 'Fully Paid', 90.000000, '2020-01-01', '2020-01-01', 0, NULL);

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (8801, N'PA81', 2025, '2025-01-01', '2025-01-01', 18801, 28801, N'INV-8801',  'FULLY PAID', 80.000000),
        (8802, N'PA82', 2025, '2025-01-01', '2025-01-01', 18802, 28802, N'INV-8802 ', 'Fully Paid', 90.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT @status = CAST(payment_status AS varbinary(36)) FROM Layercake.brnz_subs_payment WHERE rec_id = 8801;
    EXEC tSQLt.AssertEquals @exp_status, @status, 'payment_status of 8801 must take the source''s new case';

    SELECT @invoice = CAST(invoice AS varbinary(40)) FROM Layercake.brnz_subs_payment WHERE rec_id = 8802;
    EXEC tSQLt.AssertEquals @exp_invoice, @invoice, 'invoice of 8802 must take the source''s trailing space';

    SELECT status, rows_inserted, rows_updated, rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    SELECT CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0, 2, 0)) AS v(status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-009 a row gone from the source is soft deleted not removed]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (8901, N'PA91', 2025, '2025-01-01', '2025-01-01', N'INV-8901', 'Fully Paid', 100.000000, '2020-01-01', '2020-01-01', 0, NULL),
        (8902, N'PA92', 2025, '2025-01-01', '2025-01-01', N'INV-8902', 'Fully Paid',  75.000000, '2020-01-01', '2020-01-01', 0, NULL);

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (8901, N'PA91', 2025, '2025-01-01', '2025-01-01', 18901, 28901, N'INV-8901', 'Fully Paid', 100.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT rec_id, contact_no, subs_paid_gbp, _is_deleted,
           CASE WHEN _deleted_at IS NULL THEN 0 ELSE 1 END AS has_deleted_at
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id,
           CAST(v.contact_no AS nvarchar(20)) AS contact_no,
           CAST(v.subs_paid_gbp AS numeric(38,6)) AS subs_paid_gbp,
           CAST(v._is_deleted AS bit) AS _is_deleted,
           CAST(v.has_deleted_at AS int) AS has_deleted_at
    INTO #Expected
    FROM (VALUES
        (8901, N'PA91', 100.000000, 0, 0),
        (8902, N'PA92',  75.000000, 1, 1)
    ) AS v(rec_id, contact_no, subs_paid_gbp, _is_deleted, has_deleted_at);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT status, rows_inserted, rows_updated, rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    SELECT CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0, 0, 1)) AS v(status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-010 a soft deleted row that reappears is restored once and takes the source values]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();
    DECLARE @status varchar(10);

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (9001, N'PB01', 2025, '2025-01-01', '2025-01-01', N'INV-9001', 'Fully Paid', 50.000000, '2020-01-01', '2020-06-01', 1, '2020-06-01'),
        (9002, N'PB02', 2025, '2025-01-01', '2025-01-01', N'INV-9002', 'Fully Paid', 50.000000, '2020-01-01', '2020-06-01', 1, '2020-06-01');

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (9001, N'PB01', 2025, '2025-01-01', '2025-01-01', 19001, 29001, N'INV-9001', 'Fully Paid', 50.000000),
        (9002, N'PB02', 2025, '2025-01-01', '2025-01-01', 19002, 29002, N'INV-9002', 'Fully Paid', 60.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT rec_id, contact_no, subs_paid_gbp, _is_deleted, _deleted_at
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id,
           CAST(v.contact_no AS nvarchar(20)) AS contact_no,
           CAST(v.subs_paid_gbp AS numeric(38,6)) AS subs_paid_gbp,
           CAST(v._is_deleted AS bit) AS _is_deleted,
           CAST(v._deleted_at AS datetime2(3)) AS _deleted_at
    INTO #Expected
    FROM (VALUES
        (9001, N'PB01', 50.000000, 0, NULL),
        (9002, N'PB02', 60.000000, 0, NULL)
    ) AS v(rec_id, contact_no, subs_paid_gbp, _is_deleted, _deleted_at);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT @status = status FROM Layercake.etl_run_log WHERE run_id = @r1;
    EXEC tSQLt.AssertEqualsString 'Success', @status;
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-011 live rows reconcile to the source rows and amounts after inserts an update and a soft delete]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();
    DECLARE @live int, @total int, @live_sum numeric(38,6);
    DECLARE @exp_sum numeric(38,6) = 140.000000;

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (9101, N'PB11', 2025, '2025-01-01', '2025-01-01', N'INV-9101', 'Fully Paid', 100.000000, '2020-01-01', '2020-01-01', 0, NULL),
        (9102, N'PB12', 2025, '2025-01-01', '2025-01-01', N'INV-9102', 'Fully Paid',  55.000000, '2020-01-01', '2020-01-01', 0, NULL);

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (9101, N'PB11', 2025, '2025-01-01', '2025-01-01', 19101, 29101, N'INV-9101', 'Fully Paid', 110.000000),
        (9103, N'PB13', 2025, '2025-01-02', '2025-01-02', 19103, 29103, N'INV-9103', 'Fully Paid',  40.000000),
        (9104, N'PB13', NULL, '2025-01-03', '2025-01-03', 19104, 29104, N'INV-9104', 'Fully Paid', -10.000000);

    EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;

    SELECT @live = COUNT(*), @live_sum = SUM(subs_paid_gbp) FROM Layercake.brnz_subs_payment WHERE _is_deleted = 0;
    SELECT @total = COUNT(*) FROM Layercake.brnz_subs_payment;

    EXEC tSQLt.AssertEquals 3, @live, 'Live rows must equal the 3 source rows';
    EXEC tSQLt.AssertEquals 4, @total, 'The soft-deleted row must stay in the table';
    EXEC tSQLt.AssertEquals @exp_sum, @live_sum, 'Live subs_paid_gbp must sum to the source total 110 + 40 - 10';

    SELECT rec_id, _is_deleted
    INTO #Actual
    FROM Layercake.brnz_subs_payment;

    SELECT CAST(v.rec_id AS bigint) AS rec_id, CAST(v._is_deleted AS bit) AS _is_deleted
    INTO #Expected
    FROM (VALUES (9101, 0), (9102, 1), (9103, 0), (9104, 0)) AS v(rec_id, _is_deleted);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT status, rows_inserted, rows_updated, rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    SELECT CAST(v.status AS varchar(10)) AS status, CAST(v.rows_inserted AS int) AS rows_inserted,
           CAST(v.rows_updated AS int) AS rows_updated, CAST(v.rows_deleted AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 2, 1, 1)) AS v(status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD033.[test TC-033-012 a repeated Rec ID fails the load re-raises logs Failed and leaves bronze unchanged]
AS
BEGIN
    DECLARE @r1 uniqueidentifier = NEWID();
    DECLARE @raised bit = 0;
    DECLARE @log_rows int, @failed_rows int;

    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;

    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES
        (9201, N'PB21', 2025, '2025-01-01', '2025-01-01', N'INV-9201', 'Fully Paid', 100.000000, '2020-01-01', '2020-01-01', 0, NULL),
        (9203, N'PB23', 2025, '2025-01-01', '2025-01-01', N'INV-9203', 'Fully Paid',  45.000000, '2020-01-01', '2020-01-01', 0, NULL);

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Date], [Trans Date Adj], [Trans Rec ID], [Offset Rec ID], [Invoice], [Payment Status], [Subs Paid GBP])
    VALUES
        (9201, N'PB21', 2025, '2025-01-01', '2025-01-01', 19201, 29201, N'INV-9201', 'Fully Paid', 150.000000),
        (9202, N'PB22', 2025, '2025-01-05', '2025-01-05', 19202, 29202, N'INV-9202', 'Fully Paid',  20.000000),
        (9202, N'PB22', 2025, '2025-01-05', '2025-01-05', 19202, 29212, N'INV-9202', 'Fully Paid',  30.000000);

    SELECT rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at
    INTO #Before
    FROM Layercake.brnz_subs_payment;

    BEGIN TRY
        EXEC Layercake.usp_load_brnz_subs_payment @run_id = @r1;
    END TRY
    BEGIN CATCH
        SET @raised = 1;
    END CATCH;

    IF @raised = 0
        EXEC tSQLt.Fail 'usp_load_brnz_subs_payment must raise an error to the caller when the source repeats a Rec ID';

    SELECT rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted, _deleted_at
    INTO #After
    FROM Layercake.brnz_subs_payment;

    EXEC tSQLt.AssertEqualsTable '#Before', '#After', 'brnz_subs_payment must be unchanged after the failed load';

    SELECT @log_rows = COUNT(*),
           @failed_rows = SUM(CASE WHEN status = 'Failed' AND error_message IS NOT NULL THEN 1 ELSE 0 END)
    FROM Layercake.etl_run_log
    WHERE run_id = @r1;

    EXEC tSQLt.AssertEquals 1, @log_rows, 'The load must leave exactly one etl_run_log row for its run';
    EXEC tSQLt.AssertEquals 1, @failed_rows, 'The load''s etl_run_log row must end Failed with an error message';
END;
GO

CREATE PROCEDURE test_MOD033.[test TC-033-013 brnz_subs_payment has the design columns types keys collation and audit defaults]
AS
BEGIN
    DECLARE @oid int = OBJECT_ID(N'Layercake.brnz_subs_payment');
    DECLARE @bad_collation int, @string_cols int;

    EXEC tSQLt.AssertObjectExists 'Layercake.brnz_subs_payment';

    SELECT c.name AS column_name, TYPE_NAME(c.user_type_id) AS type_name, c.max_length, c.precision, c.scale, c.is_nullable
    INTO #Actual
    FROM sys.columns AS c
    WHERE c.object_id = @oid;

    SELECT CAST(v.column_name AS sysname) AS column_name,
           CAST(v.type_name AS sysname) AS type_name,
           CAST(v.max_length AS smallint) AS max_length,
           CAST(v.precision AS tinyint) AS precision,
           CAST(v.scale AS tinyint) AS scale,
           CAST(v.is_nullable AS bit) AS is_nullable
    INTO #Expected
    FROM (VALUES
        (N'rec_id',         N'bigint',    8, 19, 0, 0),
        (N'contact_no',     N'nvarchar', 40,  0, 0, 0),
        (N'campaign_year',  N'int',       4, 10, 0, 1),
        (N'trans_date',     N'date',      3, 10, 0, 1),
        (N'trans_date_adj', N'date',      3, 10, 0, 1),
        (N'invoice',        N'nvarchar', 40,  0, 0, 1),
        (N'payment_status', N'varchar',  36,  0, 0, 1),
        (N'subs_paid_gbp',  N'numeric',  17, 38, 6, 1),
        (N'_loaded_at',     N'datetime2', 7, 23, 3, 0),
        (N'_updated_at',    N'datetime2', 7, 23, 3, 0),
        (N'_is_deleted',    N'bit',       1,  1, 0, 0),
        (N'_deleted_at',    N'datetime2', 7, 23, 3, 1)
    ) AS v(column_name, type_name, max_length, precision, scale, is_nullable);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual', 'brnz_subs_payment columns';

    SELECT @string_cols = COUNT(*),
           @bad_collation = SUM(CASE WHEN c.collation_name = CAST(DATABASEPROPERTYEX(DB_NAME(), 'Collation') AS sysname) THEN 0 ELSE 1 END)
    FROM sys.columns AS c
    WHERE c.object_id = @oid
      AND c.collation_name IS NOT NULL;

    EXEC tSQLt.AssertEquals 3, @string_cols, 'contact_no, invoice and payment_status are the only string columns';
    EXEC tSQLt.AssertEquals 0, @bad_collation, 'String columns take the database default collation';

    SELECT c.name AS column_name, CAST(i.type_desc AS nvarchar(60)) COLLATE DATABASE_DEFAULT AS type_desc
    INTO #ActualPk
    FROM sys.indexes AS i
    INNER JOIN sys.index_columns AS ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
    INNER JOIN sys.columns AS c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
    WHERE i.object_id = @oid
      AND i.is_primary_key = 1;

    SELECT CAST(v.column_name AS sysname) AS column_name, CAST(v.type_desc AS nvarchar(60)) AS type_desc
    INTO #ExpectedPk
    FROM (VALUES (N'rec_id', N'CLUSTERED')) AS v(column_name, type_desc);

    EXEC tSQLt.AssertEqualsTable '#ExpectedPk', '#ActualPk', 'Clustered primary key on rec_id only';

    SELECT c.name AS column_name
    INTO #ActualDefaults
    FROM sys.default_constraints AS d
    INNER JOIN sys.columns AS c ON c.object_id = d.parent_object_id AND c.column_id = d.parent_column_id
    WHERE d.parent_object_id = @oid;

    SELECT CAST(v.column_name AS sysname) AS column_name
    INTO #ExpectedDefaults
    FROM (VALUES (N'_loaded_at'), (N'_updated_at'), (N'_is_deleted')) AS v(column_name);

    EXEC tSQLt.AssertEqualsTable '#ExpectedDefaults', '#ActualDefaults', 'Audit column defaults (Q-037)';
END;
GO
