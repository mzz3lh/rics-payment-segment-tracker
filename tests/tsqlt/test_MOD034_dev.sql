EXEC tSQLt.NewTestClass 'test_MOD034_dev';
GO
CREATE PROCEDURE test_MOD034_dev.[SetUp]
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
CREATE PROCEDURE test_MOD034_dev.[Add silver event]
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
CREATE PROCEDURE test_MOD034_dev.[Add payment]
    @rec_id        bigint,
    @contact_no    nvarchar(20),
    @campaign_year int,
    @amount        numeric(38,6)
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted)
    VALUES (@rec_id, @contact_no, @campaign_year, 'Fully Paid', @amount, '2026-11-01', '2026-11-01', 0);
END;
GO
-- Choice: the paid amount follows the mapping "null where no live row matches" with no year
-- filter, so a carrier before 2022 takes a payment row of its year (the source has none today)
-- while its invoiced amounts stay null and its status 'Before invoice data'.
CREATE PROCEDURE test_MOD034_dev.[test a pre-2022 carrier takes a payment row of its year and stays Before invoice data]
AS
BEGIN
    EXEC test_MOD034_dev.[Add silver event] 1201, N'RN:D4:2021', 'Renewal', '2020-10-19', N'D4', 2021;
    EXEC test_MOD034_dev.[Add payment] 9401, N'D4', 2021, 35.00;

    EXEC Layercake.usp_load_silv_event_amount;

    SELECT a.event_nk, a.paid_amount_gbp, a.invoiced_subtotal_gbp, a.amount_status
    INTO #Actual
    FROM Layercake.silv_event_amount AS a;

    SELECT CAST(N'RN:D4:2021' AS nvarchar(220)) AS event_nk, CAST(35.0000 AS decimal(19,4)) AS paid_amount_gbp,
           CAST(NULL AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST('Before invoice data' AS varchar(30)) AS amount_status
    INTO #Expected;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO
-- Choice: the 6 dp contact-year sum is cast to decimal(19,4), which rounds half away from zero.
CREATE PROCEDURE test_MOD034_dev.[test a negative paid sum is rounded half away from zero to 4 dp]
AS
BEGIN
    EXEC test_MOD034_dev.[Add silver event] 101, N'RN:D3:2025', 'Renewal', '2024-10-15', N'D3', 2025;
    EXEC test_MOD034_dev.[Add payment] 9301, N'D3', 2025, 10.00005;
    EXEC test_MOD034_dev.[Add payment] 9302, N'D3', 2025, -20.00;

    EXEC Layercake.usp_load_silv_event_amount;

    DECLARE @view_sum numeric(38,6), @paid decimal(19,4);
    SELECT @view_sum = p.paid_amount_gbp FROM Layercake.vw_silv_contact_year_paid_amount AS p WHERE p.contact_no = N'D3';
    SELECT @paid = a.paid_amount_gbp FROM Layercake.silv_event_amount AS a WHERE a.event_nk = N'RN:D3:2025';

    EXEC tSQLt.AssertEquals -9.999950, @view_sum, @Message = N'view sum at full precision';
    EXEC tSQLt.AssertEquals -10.0000, @paid, @Message = N'event paid amount';
END;
GO
CREATE PROCEDURE test_MOD034_dev.[test the event amount load logs inserts then a paid-only update and a delete]
AS
BEGIN
    EXEC test_MOD034_dev.[Add silver event] 101, N'RN:D1:2025', 'Renewal', '2024-10-15', N'D1', 2025;
    EXEC test_MOD034_dev.[Add silver event] 102, N'RN:D2:2025', 'Renewal', '2024-10-16', N'D2', 2025;
    EXEC test_MOD034_dev.[Add payment] 9101, N'D1', 2025, 100.00;
    EXEC test_MOD034_dev.[Add payment] 9201, N'D2', 2025, 200.00;

    EXEC Layercake.usp_load_silv_event_amount;

    UPDATE Layercake.brnz_subs_payment SET subs_paid_gbp = 150.00 WHERE rec_id = 9101;
    DELETE FROM Layercake.silv_membership_events WHERE event_id = 102;

    EXEC Layercake.usp_load_silv_event_amount;

    SELECT l.log_id, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #Actual
    FROM Layercake.etl_run_log AS l;

    SELECT v.log_id, CAST(v.step_name AS varchar(100)) AS step_name, CAST(v.status AS varchar(10)) AS status,
           v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #Expected
    FROM (VALUES (CAST(1 AS bigint), 'silv_event_amount', 'Success', 2, 0, 0),
                 (CAST(2 AS bigint), 'silv_event_amount', 'Success', 0, 1, 1))
         AS v(log_id, step_name, status, rows_inserted, rows_updated, rows_deleted);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT a.event_nk, a.paid_amount_gbp INTO #ActualAmount FROM Layercake.silv_event_amount AS a;
    SELECT CAST(N'RN:D1:2025' AS nvarchar(220)) AS event_nk, CAST(150.0000 AS decimal(19,4)) AS paid_amount_gbp
    INTO #ExpectedAmount;
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmount', '#ActualAmount', @Message = N'silv_event_amount';
END;
GO
-- Guard: only Join, Renewal and Readmission take amounts, even if silv_event_amount held a row for another type.
CREATE PROCEDURE test_MOD034_dev.[test the silver segments load gives a Change event no paid amount]
AS
BEGIN
    EXEC test_MOD034_dev.[Add silver event] 202, N'CH:D5:2025', 'Change', '2025-02-01', N'D5', 2025;
    INSERT INTO Layercake.silv_event_amount (event_nk, event_id, contact_no, event_type, paid_amount_gbp, amount_status)
    VALUES (N'CH:D5:2025', 202, N'D5', 'Change', 99.0000, 'Invoiced');

    EXEC Layercake.usp_load_silv_membership_events_segments;

    DECLARE @paid decimal(19,4), @status varchar(30);
    SELECT @paid = e.paid_amount_gbp, @status = e.amount_status
    FROM Layercake.silv_membership_events AS e WHERE e.event_id = 202;

    EXEC tSQLt.AssertEquals NULL, @paid, @Message = N'paid_amount_gbp';
    EXEC tSQLt.AssertEquals NULL, @status, @Message = N'amount_status';
END;
GO
CREATE PROCEDURE test_MOD034_dev.[test the silver segments load updates on a paid-only change and a rerun updates nothing]
AS
BEGIN
    EXEC test_MOD034_dev.[Add silver event] 101, N'RN:D6:2025', 'Renewal', '2024-10-15', N'D6', 2025;
    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, subs_amount_gbp, invoiced_subtotal_gbp, amount_status, paid_amount_gbp)
    VALUES (N'RN:D6:2025', 101, N'D6', 'Renewal', 10.0000, 10.0000, 'Invoiced', 10.0000);

    EXEC Layercake.usp_load_silv_membership_events_segments;
    UPDATE Layercake.silv_event_amount SET paid_amount_gbp = 12.0000 WHERE event_nk = N'RN:D6:2025';
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_silv_membership_events_segments;

    SELECT e.event_id, e.paid_amount_gbp, e.invoiced_subtotal_gbp, e.amount_status
    INTO #Actual FROM Layercake.silv_membership_events AS e;
    SELECT 101 AS event_id, CAST(12.0000 AS decimal(19,4)) AS paid_amount_gbp,
           CAST(10.0000 AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST('Invoiced' AS varchar(30)) AS amount_status
    INTO #Expected;
    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual', @Message = N'silver event';

    SELECT l.log_id, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog FROM Layercake.etl_run_log AS l;
    SELECT v.log_id, CAST(v.status AS varchar(10)) AS status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES (CAST(1 AS bigint), 'Success', 0, 1, 0),
                 (CAST(2 AS bigint), 'Success', 0, 1, 0),
                 (CAST(3 AS bigint), 'Success', 0, 0, 0)) AS v(log_id, status, rows_inserted, rows_updated, rows_deleted);
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', @Message = N'run log';
END;
GO
--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD034_dev.[test the gold check fails on a paid sum mismatch logs Failed and leaves the fact unchanged]
AS
BEGIN
    -- Counts by payment method and amount_status and the invoiced sums agree; only the paid sum differs.
    INSERT INTO Layercake.silv_membership_events (event_id, event_type, payment_method_id, amount_status, paid_amount_gbp)
    VALUES (1, 'Renewal', 0, 'Invoiced', 100.0000),
           (3, 'Renewal', 0, 'Invoiced', 50.0000);
    INSERT INTO Layercake.fact_membership_events (event_id, event_type, payment_method_id, amount_status, paid_amount_gbp)
    VALUES (2, 'Renewal', 0, 'Invoiced', NULL),
           (3, 'Renewal', 0, 'Invoiced', NULL);

    BEGIN TRY
        EXEC Layercake.usp_load_fact_membership_events_segments;
        EXEC tSQLt.Fail 'usp_load_fact_membership_events_segments raised no error for a paid sum mismatch';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 50001 THROW;
    END CATCH;

    SELECT f.event_id, f.paid_amount_gbp INTO #Actual FROM Layercake.fact_membership_events AS f;
    SELECT v.event_id, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp
    INTO #Expected
    FROM (VALUES (2, NULL), (3, NULL)) AS v(event_id, paid);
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
CREATE PROCEDURE test_MOD034_dev.[test the gold check fails when only the count of non-null paid amounts differs]
AS
BEGIN
    -- Sums agree (0.00 against NULL); only the number of events with a paid amount differs.
    INSERT INTO Layercake.silv_membership_events (event_id, event_type, payment_method_id, amount_status, paid_amount_gbp)
    VALUES (1, 'Renewal', 0, 'Invoiced', 0.0000);
    INSERT INTO Layercake.fact_membership_events (event_id, event_type, payment_method_id, amount_status, paid_amount_gbp)
    VALUES (2, 'Renewal', 0, 'Invoiced', NULL);

    BEGIN TRY
        EXEC Layercake.usp_load_fact_membership_events_segments;
        EXEC tSQLt.Fail 'usp_load_fact_membership_events_segments raised no error for a paid count mismatch';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 50001 THROW;
    END CATCH;

    DECLARE @status varchar(10), @rows int;
    SELECT @status = l.status FROM Layercake.etl_run_log AS l;
    SELECT @rows = COUNT(*) FROM Layercake.fact_membership_events AS f WHERE f.paid_amount_gbp IS NOT NULL;
    EXEC tSQLt.AssertEquals 'Failed', @status, @Message = N'log status';
    EXEC tSQLt.AssertEquals 0, @rows, @Message = N'fact unchanged';
END;
GO
