EXEC tSQLt.NewTestClass 'test_MOD038_dev';
GO

CREATE PROCEDURE test_MOD038_dev.[SetUp]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment';
    EXEC tSQLt.FakeTable 'Layercake.fact_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.fact_paid_amount_no_event';
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
END;
GO

CREATE PROCEDURE test_MOD038_dev.[test a no-year row whose live amounts are all NULL shows 0 and only live no-year rows count]
AS
BEGIN
    -- chosen: the no-year row appears whenever a live no-year row exists, its source 0 when every amount is NULL
    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );

    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (1, N'D1', NULL, 'Fully Paid', NULL, 0),
           (2, N'D2', NULL, 'Fully Paid', 500.00, 1);

    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    SELECT v.campaign_year, v.source_as_landed, v.carried_on_events, v.carried_by_no_event, v.bad_debt_write_off
    INTO #Expected
    FROM (VALUES (CAST(NULL AS int), CAST(0.00 AS decimal(38,6)), CAST(NULL AS decimal(38,6)),
                  CAST(NULL AS decimal(38,6)), CAST(NULL AS decimal(38,6))))
         AS v(campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off);

    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#Actual';
END;
GO

CREATE PROCEDURE test_MOD038_dev.[test negative contact-years round away from zero and Bad Debt Write Off matches its status ignoring case]
AS
BEGIN
    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );

    -- N1 nets to -0.00005, which the event amount load's decimal(19,4) cast stores as -0.0001;
    -- N2's status differs from 'Bad Debt Write Off' only in case and trailing space
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (1, N'N1', 2026, 'Fully Paid', 10.000000, 0),
           (2, N'N1', 2026, 'No Payment', -10.000050, 0),
           (3, N'N2', 2026, 'bad debt write off ', 40.000000, 0);
    INSERT INTO Layercake.fact_paid_amount_no_event (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (N'N1', 2026, -0.0001, 0.0000),
           (N'N2', 2026, 40.0000, 40.0000);

    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    SELECT v.campaign_year, v.source_as_landed, v.carried_on_events, v.carried_by_no_event, v.bad_debt_write_off
    INTO #Expected
    FROM (VALUES (2026, CAST(39.9999 AS decimal(38,6)), CAST(0.00 AS decimal(38,6)),
                  CAST(39.9999 AS decimal(38,6)), CAST(40.00 AS decimal(38,6))))
         AS v(campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off);

    EXEC tSQLt.AssertEqualsTable @Expected = '#Expected', @Actual = '#Actual';
END;
GO

CREATE PROCEDURE test_MOD038_dev.[test the five result columns are int and decimal(19,4) in order]
AS
BEGIN
    SELECT CAST(d.column_ordinal AS int) AS column_ordinal,
           CAST(d.name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS column_name,
           CAST(d.system_type_name AS nvarchar(256)) COLLATE DATABASE_DEFAULT AS system_type_name
    INTO #ActualShape
    FROM sys.dm_exec_describe_first_result_set_for_object(OBJECT_ID(N'Layercake.usp_report_paid_amount_reconciliation'), 0) AS d;

    SELECT CAST(v.column_ordinal AS int) AS column_ordinal,
           CAST(v.column_name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS column_name,
           CAST(v.system_type_name AS nvarchar(256)) COLLATE DATABASE_DEFAULT AS system_type_name
    INTO #ExpectedShape
    FROM (VALUES (1, N'campaign_year', N'int'),
                 (2, N'source_as_landed', N'decimal(19,4)'),
                 (3, N'carried_on_events', N'decimal(19,4)'),
                 (4, N'carried_by_no_event', N'decimal(19,4)'),
                 (5, N'bad_debt_write_off', N'decimal(19,4)'))
         AS v(column_ordinal, column_name, system_type_name);

    EXEC tSQLt.AssertEqualsTable @Expected = '#ExpectedShape', @Actual = '#ActualShape';
END;
GO

CREATE PROCEDURE test_MOD038_dev.[test with no bronze and no gold paid amount the report returns no rows]
AS
BEGIN
    CREATE TABLE #Actual
    (
        campaign_year       int NULL,
        source_as_landed    decimal(38,6) NULL,
        carried_on_events   decimal(38,6) NULL,
        carried_by_no_event decimal(38,6) NULL,
        bad_debt_write_off  decimal(38,6) NULL
    );

    -- a Lapse and a carrier with no payment rows put no year in gold
    INSERT INTO Layercake.fact_membership_events (event_id, event_type, contact_no, campaign_year, amount_campaign_year, paid_amount_gbp)
    VALUES (1, 'Lapse', N'E1', 2026, NULL, NULL),
           (2, 'Renewal', N'E2', 2026, 2026, NULL);

    INSERT INTO #Actual (campaign_year, source_as_landed, carried_on_events, carried_by_no_event, bad_debt_write_off)
    EXEC Layercake.usp_report_paid_amount_reconciliation;

    DECLARE @rows int = (SELECT COUNT(*) FROM #Actual);
    EXEC tSQLt.AssertEquals @Expected = 0, @Actual = @rows, @Message = N'rows returned';
END;
GO
