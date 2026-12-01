EXEC tSQLt.NewTestClass 'test_MOD036_dev';
GO
CREATE PROCEDURE test_MOD036_dev.[SetUp]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.silv_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.fact_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.silv_payment_events';
    EXEC tSQLt.FakeTable 'Layercake.silv_member_year_attributes';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_status';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_invoice';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_invoice_line';
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_invoice_line_type';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_event_amount', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
END;
GO
CREATE PROCEDURE test_MOD036_dev.[Add silver event]
    @event_id      int,
    @event_nk      nvarchar(220),
    @event_type    varchar(20),
    @event_date    date,
    @contact_no    nvarchar(200),
    @campaign_year int
AS
BEGIN
    INSERT INTO Layercake.silv_membership_events
        (event_id, event_nk, event_type, event_subtype, event_date, contact_no, grade_id, assessment_route_id,
         rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id, campaign_year, campaign_quarter,
         payment_method_id, payment_method_carried, payer_type_id, payer_type_carried, concession_type_id,
         concession_type_carried, local_group_id, contact_country_id)
    VALUES (@event_id, @event_nk, @event_type, 'Standard', @event_date, @contact_no, 2, 0,
            0, 0, 0, 0, 1, @campaign_year, 'Q1',
            0, 0, 0, 0, 0,
            0, 0, 0);
END;
GO
CREATE PROCEDURE test_MOD036_dev.[Add payment]
    @rec_id         bigint,
    @contact_no     nvarchar(20),
    @campaign_year  int,
    @payment_status varchar(36),
    @amount         numeric(38,6)
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted)
    VALUES (@rec_id, @contact_no, @campaign_year, @payment_status, @amount, '2026-11-01', '2026-11-01', 0);
END;
GO
-- Choice: like the paid amount (MOD-034), the Bad Debt Write Off part has no year filter, so a
-- carrier before 2022 takes it from a payment row of its year (the source has none today).
CREATE PROCEDURE test_MOD036_dev.[test a pre-2022 carrier takes its Bad Debt Write Off part and stays Before invoice data]
AS
BEGIN
    EXEC test_MOD036_dev.[Add silver event] 1201, N'RN:E4:2021', 'Renewal', '2020-10-19', N'E4', 2021;
    EXEC test_MOD036_dev.[Add payment] 9401, N'E4', 2021, 'Bad Debt Write Off', 35.00;

    EXEC Layercake.usp_load_silv_event_amount;

    SELECT a.event_nk, a.paid_amount_gbp, a.paid_bad_debt_write_off_gbp, a.amount_status
    INTO #Actual
    FROM Layercake.silv_event_amount AS a;

    SELECT CAST(N'RN:E4:2021' AS nvarchar(220)) AS event_nk,
           CAST(35.0000 AS decimal(19,4)) AS paid_amount_gbp,
           CAST(35.0000 AS decimal(19,4)) AS paid_bad_debt_write_off_gbp,
           CAST('Before invoice data' AS varchar(30)) AS amount_status
    INTO #Expected;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO
-- Choice: the 6 dp contact-year Bad Debt Write Off sum is cast to decimal(19,4), which rounds
-- half away from zero, the same way as the paid amount.
CREATE PROCEDURE test_MOD036_dev.[test a negative Bad Debt Write Off part is rounded half away from zero to 4 dp]
AS
BEGIN
    EXEC test_MOD036_dev.[Add silver event] 101, N'RN:E3:2025', 'Renewal', '2024-10-15', N'E3', 2025;
    EXEC test_MOD036_dev.[Add payment] 9301, N'E3', 2025, 'Bad Debt Write Off', 10.00005;
    EXEC test_MOD036_dev.[Add payment] 9302, N'E3', 2025, 'Bad Debt Write Off', -20.00;
    EXEC test_MOD036_dev.[Add payment] 9303, N'E3', 2025, 'Fully Paid', 30.00;

    EXEC Layercake.usp_load_silv_event_amount;

    DECLARE @view_bdwo numeric(38,6), @view_paid numeric(38,6), @bdwo decimal(19,4), @paid decimal(19,4);
    SELECT @view_bdwo = p.paid_bad_debt_write_off_gbp, @view_paid = p.paid_amount_gbp
    FROM Layercake.vw_silv_contact_year_paid_amount AS p
    WHERE p.contact_no = N'E3';
    SELECT @bdwo = a.paid_bad_debt_write_off_gbp, @paid = a.paid_amount_gbp
    FROM Layercake.silv_event_amount AS a
    WHERE a.event_nk = N'RN:E3:2025';

    EXEC tSQLt.AssertEquals -9.999950, @view_bdwo, @Message = N'view Bad Debt Write Off at full precision';
    EXEC tSQLt.AssertEquals 20.000050, @view_paid, @Message = N'view paid amount at full precision';
    EXEC tSQLt.AssertEquals -10.0000, @bdwo, @Message = N'event Bad Debt Write Off amount';
    EXEC tSQLt.AssertEquals 20.0001, @paid, @Message = N'event paid amount';
END;
GO
CREATE PROCEDURE test_MOD036_dev.[test the event amount load logs inserts then one Bad Debt Write Off only update]
AS
BEGIN
    EXEC test_MOD036_dev.[Add silver event] 101, N'RN:E1:2025', 'Renewal', '2024-10-15', N'E1', 2025;
    EXEC test_MOD036_dev.[Add silver event] 102, N'RN:E2:2025', 'Renewal', '2024-10-16', N'E2', 2025;
    EXEC test_MOD036_dev.[Add payment] 9101, N'E1', 2025, 'Fully Paid', 100.00;
    EXEC test_MOD036_dev.[Add payment] 9201, N'E2', 2025, 'Fully Paid', 200.00;

    EXEC Layercake.usp_load_silv_event_amount;

    UPDATE Layercake.brnz_subs_payment SET payment_status = 'Bad Debt Write Off' WHERE rec_id = 9101;

    EXEC Layercake.usp_load_silv_event_amount;

    SELECT l.log_id, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #Actual
    FROM Layercake.etl_run_log AS l;

    SELECT v.log_id, CAST(v.step_name AS varchar(100)) AS step_name, CAST(v.status AS varchar(10)) AS status,
           v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #Expected
    FROM (VALUES (CAST(1 AS bigint), 'silv_event_amount', 'Success', 2, 0, 0),
                 (CAST(2 AS bigint), 'silv_event_amount', 'Success', 0, 1, 0))
         AS v(log_id, step_name, status, rows_inserted, rows_updated, rows_deleted);
    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual', @Message = N'run log';

    SELECT a.event_nk, a.paid_amount_gbp, a.paid_bad_debt_write_off_gbp
    INTO #ActualAmount
    FROM Layercake.silv_event_amount AS a;
    SELECT CAST(v.event_nk AS nvarchar(220)) AS event_nk,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #ExpectedAmount
    FROM (VALUES (N'RN:E1:2025', 100.0000, 100.0000),
                 (N'RN:E2:2025', 200.0000, 0.0000)) AS v(event_nk, paid, bdwo);
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmount', '#ActualAmount', @Message = N'silv_event_amount';
END;
GO
-- Guard: amount_campaign_year is copied from silv_event_amount, not derived from the event's own
-- year, and a Change gets nulls even if silv_event_amount held a row for it.
CREATE PROCEDURE test_MOD036_dev.[test the silver segments load copies amount_campaign_year and gives a Change event nulls]
AS
BEGIN
    EXEC test_MOD036_dev.[Add silver event] 101, N'RN:E5:2025', 'Renewal', '2024-10-15', N'E5', 2025;
    EXEC test_MOD036_dev.[Add silver event] 202, N'CH:E5:2025', 'Change', '2025-02-01', N'E5', 2025;
    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, amount_campaign_year, amount_status, paid_amount_gbp,
         paid_bad_debt_write_off_gbp)
    VALUES (N'RN:E5:2025', 101, N'E5', 'Renewal', 2026, 'No invoice', 40.0000, 15.0000),
           (N'CH:E5:2025', 202, N'E5', 'Change', 2025, 'Invoiced', 99.0000, 99.0000);

    EXEC Layercake.usp_load_silv_membership_events_segments;

    SELECT e.event_id, e.amount_campaign_year, e.paid_amount_gbp, e.paid_bad_debt_write_off_gbp
    INTO #Actual
    FROM Layercake.silv_membership_events AS e;
    SELECT v.event_id, v.amount_campaign_year,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (101, 2026, 40.0000, 15.0000),
                 (202, NULL, NULL, NULL)) AS v(event_id, amount_campaign_year, paid, bdwo);
    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO
CREATE PROCEDURE test_MOD036_dev.[test the silver segments load updates on an amount_campaign_year only change and a rerun updates nothing]
AS
BEGIN
    EXEC test_MOD036_dev.[Add silver event] 101, N'JN:E6', 'Join', '2025-03-01', N'E6', 2025;
    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, amount_campaign_year, amount_status)
    VALUES (N'JN:E6', 101, N'E6', 'Join', 2025, 'No invoice');

    EXEC Layercake.usp_load_silv_membership_events_segments;
    UPDATE Layercake.silv_event_amount SET amount_campaign_year = 2026 WHERE event_nk = N'JN:E6';
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_silv_membership_events_segments;

    DECLARE @year int;
    SELECT @year = e.amount_campaign_year FROM Layercake.silv_membership_events AS e WHERE e.event_id = 101;
    EXEC tSQLt.AssertEquals 2026, @year, @Message = N'amount_campaign_year';

    SELECT l.log_id, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l;
    SELECT v.log_id, CAST(v.status AS varchar(10)) AS status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES (CAST(1 AS bigint), 'Success', 0, 1, 0),
                 (CAST(2 AS bigint), 'Success', 0, 1, 0),
                 (CAST(3 AS bigint), 'Success', 0, 0, 0)) AS v(log_id, status, rows_inserted, rows_updated, rows_deleted);
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', @Message = N'run log';
END;
GO
-- Choice: amount_campaign_year is copied to gold but is not a check measure (the design names
-- only the Bad Debt Write Off sum and count), so a year-only difference updates gold and passes.
CREATE PROCEDURE test_MOD036_dev.[test the gold load copies an amount_campaign_year only change and logs one update]
AS
BEGIN
    INSERT INTO Layercake.silv_membership_events
        (event_id, event_type, payment_method_id, amount_status, paid_amount_gbp, paid_bad_debt_write_off_gbp,
         amount_campaign_year)
    VALUES (1, 'Join', 0, 'No invoice', 10.0000, 0.0000, 2026);
    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, payment_method_id, amount_status, paid_amount_gbp, paid_bad_debt_write_off_gbp,
         amount_campaign_year)
    VALUES (1, 'Join', 0, 'No invoice', 10.0000, 0.0000, 2025);

    EXEC Layercake.usp_load_fact_membership_events_segments;

    DECLARE @year int;
    SELECT @year = f.amount_campaign_year FROM Layercake.fact_membership_events AS f WHERE f.event_id = 1;
    EXEC tSQLt.AssertEquals 2026, @year, @Message = N'gold amount_campaign_year';

    SELECT l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l;
    SELECT CAST('fact_membership_events_segments' AS varchar(100)) AS step_name,
           CAST('Success' AS varchar(10)) AS status, 0 AS rows_inserted, 1 AS rows_updated, 0 AS rows_deleted
    INTO #ExpectedLog;
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', @Message = N'run log';
END;
GO
--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD036_dev.[test the gold check fails when only the count of non-null Bad Debt Write Off amounts differs]
AS
BEGIN
    -- Every other measure agrees and the Bad Debt Write Off sums agree (0.00 against NULL);
    -- only the number of events with a Bad Debt Write Off amount differs.
    INSERT INTO Layercake.silv_membership_events
        (event_id, event_type, payment_method_id, amount_status, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (1, 'Renewal', 0, 'Invoiced', 0.0000, 0.0000);
    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, payment_method_id, amount_status, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (2, 'Renewal', 0, 'Invoiced', 0.0000, NULL);

    BEGIN TRY
        EXEC Layercake.usp_load_fact_membership_events_segments;
        EXEC tSQLt.Fail 'usp_load_fact_membership_events_segments raised no error for a Bad Debt Write Off count mismatch';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 50001 THROW;
    END CATCH;

    SELECT f.event_id, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp
    INTO #Actual
    FROM Layercake.fact_membership_events AS f;
    SELECT 2 AS event_id, CAST(0.0000 AS decimal(19,4)) AS paid_amount_gbp,
           CAST(NULL AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected;
    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual', @Message = N'fact unchanged';

    DECLARE @status varchar(10), @has_message int;
    SELECT @status = l.status,
           @has_message = CASE WHEN l.error_message LIKE N'Silver-to-gold check failed%' THEN 1 ELSE 0 END
    FROM Layercake.etl_run_log AS l;
    EXEC tSQLt.AssertEquals 'Failed', @status, @Message = N'log status';
    EXEC tSQLt.AssertEquals 1, @has_message, @Message = N'log error message';
END;
GO
--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD036_dev.[test a negative overflowing Bad Debt Write Off part fails the event amount load and changes nothing]
AS
BEGIN
    EXEC test_MOD036_dev.[Add silver event] 101, N'RN:E1:2025', 'Renewal', '2024-10-15', N'E1', 2025;
    EXEC test_MOD036_dev.[Add payment] 9101, N'E1', 2025, 'Fully Paid', 100.00;

    EXEC Layercake.usp_load_silv_event_amount;

    -- E9's paid amount nets to 0 and fits; its Bad Debt Write Off part overflows decimal(19,4).
    EXEC test_MOD036_dev.[Add silver event] 109, N'RN:E9:2026', 'Renewal', '2025-10-15', N'E9', 2026;
    EXEC test_MOD036_dev.[Add payment] 9901, N'E9', 2026, 'Bad Debt Write Off', -1000000000000000.000000;
    EXEC test_MOD036_dev.[Add payment] 9902, N'E9', 2026, 'Fully Paid', 1000000000000000.000000;
    UPDATE Layercake.brnz_subs_payment SET subs_paid_gbp = 150.00 WHERE rec_id = 9101;

    BEGIN TRY
        EXEC Layercake.usp_load_silv_event_amount;
        EXEC tSQLt.Fail 'usp_load_silv_event_amount raised no error for an overflowing Bad Debt Write Off amount';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 8115 THROW;
    END CATCH;

    SELECT a.event_nk, a.paid_amount_gbp, a.paid_bad_debt_write_off_gbp
    INTO #Actual
    FROM Layercake.silv_event_amount AS a;
    SELECT CAST(N'RN:E1:2025' AS nvarchar(220)) AS event_nk,
           CAST(100.0000 AS decimal(19,4)) AS paid_amount_gbp,
           CAST(0.0000 AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected;
    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual', @Message = N'silv_event_amount unchanged';

    SELECT l.log_id, l.status,
           CASE WHEN l.error_message LIKE N'%(error 8115,%' THEN 1 ELSE 0 END AS has_error
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l;
    SELECT v.log_id, CAST(v.status AS varchar(10)) AS status, v.has_error
    INTO #ExpectedLog
    FROM (VALUES (CAST(1 AS bigint), 'Success', 0),
                 (CAST(2 AS bigint), 'Failed', 1)) AS v(log_id, status, has_error);
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', @Message = N'run log';
END;
GO
