EXEC tSQLt.NewTestClass 'test_MOD037_dev';
GO

CREATE PROCEDURE test_MOD037_dev.[SetUp]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_event_amount';
    EXEC tSQLt.FakeTable 'Layercake.fact_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.silv_member_year_attributes';
    EXEC tSQLt.FakeTable 'Layercake.brnz_contact';
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_country';
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_local_group';
    EXEC tSQLt.FakeTable 'Layercake.silv_member_base';
    EXEC tSQLt.FakeTable 'Layercake.ref_campaign_year_config';
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_membership_grade';
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_membership_status';
    EXEC tSQLt.FakeTable 'Layercake.silv_paid_amount_no_event', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.fact_paid_amount_no_event', @Defaults = 1;

    INSERT INTO Layercake.ref_campaign_year_config (campaign_year, campaign_year_start, campaign_year_end, bulk_lapse_date)
    VALUES (2025, '2024-10-01', '2025-09-30', '2025-09-30'),
           (2026, '2025-10-01', '2026-09-30', '2026-09-30');

    INSERT INTO Layercake.silv_ref_membership_grade (id, grade_name)
    VALUES (0, 'N/A'), (1, 'Candidate'), (2, 'Qualified');

    INSERT INTO Layercake.silv_ref_membership_status (id, status_name)
    VALUES (0, 'N/A'), (1, 'Practising'), (2, 'Retired');

    INSERT INTO Layercake.silv_ref_country (id, country_id, country_name, region_name, market_reporting_region)
    VALUES (0, '00000000-0000-0000-0000-000000000000', N'N/A', N'N/A', 'N/A'),
           (1, '00000000-0000-0000-0000-000000000001', N'United Kingdom', N'UK&I', 'UK&I'),
           (2, '00000000-0000-0000-0000-000000000002', N'United Arab Emirates', N'MEA', 'MEA'),
           (3, '00000000-0000-0000-0000-000000000003', N'India', N'APAC', 'APAC');

    INSERT INTO Layercake.silv_ref_local_group
        (id, local_group_bk, local_group_name, country_id, region_name, market_reporting_region, statecode, is_reportable, dim_country_id)
    VALUES (-2, NULL, N'Not applicable', NULL, NULL, NULL, NULL, 0, NULL),
           (0, NULL, N'Unknown', NULL, NULL, NULL, NULL, 0, NULL),
           (1, '10000000-0000-0000-0000-000000000001', N'Gulf', 2, N'MEA', 'MEA', 0, 1, 2),
           (3, '10000000-0000-0000-0000-000000000003', N'Gulf India', 3, N'MEA', 'MEA', 0, 1, 1000001),
           (4, '10000000-0000-0000-0000-000000000004', N'Closed group', 3, N'APAC', 'APAC', 1, 0, 1000002);
END;
GO

CREATE PROCEDURE test_MOD037_dev.[test silver takes the lowest ContactId of a repeated contact number and never enrolled nor elected is N/A N/A]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (90001, N'D1', 2026, 'Fully Paid', 10.000000, 0);

    INSERT INTO Layercake.brnz_contact (ContactId, Rics_contactno, rics_countryid, rics_localgroupid, _is_deleted)
    VALUES ('C9000000-0000-0000-0000-000000000009', N'D1', '00000000-0000-0000-0000-000000000003', NULL, 0),
           ('C9000000-0000-0000-0000-000000000001', N'D1', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 0);

    -- The lowest contact id's base row has no enrolment and no election: Phase 1 gives grade N/A, status N/A (ASM-020).
    INSERT INTO Layercake.silv_member_base (contact_id, contact_no, enrolment_date, election_date, retirement_date)
    VALUES ('C9000000-0000-0000-0000-000000000009', N'D1', '1999-01-01', '2000-01-01', '2001-01-01'),
           ('C9000000-0000-0000-0000-000000000001', N'D1', NULL, NULL, NULL);

    EXEC Layercake.usp_load_silv_paid_amount_no_event;

    SELECT v.contact_no, v.campaign_year, v.country_id, v.local_group_id, v.contact_country_id, v.grade_id, v.membership_status_id
    INTO #Expected
    FROM (VALUES (N'D1', 2026, 2, 1, 1, 0, 0))
         AS v(contact_no, campaign_year, country_id, local_group_id, contact_country_id, grade_id, membership_status_id);

    SELECT s.contact_no, s.campaign_year, s.country_id, s.local_group_id, s.contact_country_id, s.grade_id, s.membership_status_id
    INTO #Actual
    FROM Layercake.silv_paid_amount_no_event AS s;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD037_dev.[test silver grade and status follow the Phase 1 events rule as at 1 October]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (90101, N'J1', 2026, 'Fully Paid', 10.000000, 0),
           (90102, N'J2', 2026, 'Fully Paid', 10.000000, 0),
           (90103, N'J3', 2026, 'Fully Paid', 10.000000, 0),
           (90104, N'J4', 2026, 'Fully Paid', 10.000000, 0),
           (90105, N'J5', 2026, 'Fully Paid', 10.000000, 0);

    -- Campaign Year 2026 starts 2025-10-01.
    INSERT INTO Layercake.silv_member_base (contact_id, contact_no, enrolment_date, election_date, retirement_date)
    VALUES ('C9100000-0000-0000-0000-000000000001', N'J1', '2020-01-01', NULL, '2020-01-01'),          -- enrolled, never elected: Candidate, N/A
           ('C9100000-0000-0000-0000-000000000002', N'J2', NULL, '2025-10-01', '2025-10-02'),          -- elected on d, retired after: Qualified, Practising
           ('C9100000-0000-0000-0000-000000000003', N'J3', NULL, '2025-10-02', NULL),                  -- elected after d, no enrolment: N/A, N/A
           ('C9100000-0000-0000-0000-000000000004', N'J4', '2019-01-01', '2025-09-30', '2025-10-01'),  -- elected before, retired on d: Qualified, Retired
           ('C9100000-0000-0000-0000-000000000005', N'J5', '2019-01-01', '2026-01-01', '2024-01-01');  -- retired date but not elected by d: Candidate, N/A

    EXEC Layercake.usp_load_silv_paid_amount_no_event;

    SELECT v.contact_no, v.grade_id, v.membership_status_id
    INTO #Expected
    FROM (VALUES (N'J1', 1, 0), (N'J2', 2, 1), (N'J3', 0, 0), (N'J4', 2, 2), (N'J5', 1, 0))
         AS v(contact_no, grade_id, membership_status_id);

    SELECT s.contact_no, s.grade_id, s.membership_status_id
    INTO #Actual
    FROM Layercake.silv_paid_amount_no_event AS s;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD037_dev.[test silver lands a case-only contact number change as one update and keeps created_at]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (90011, N'd2', 2026, 'Fully Paid', 10.000000, 0);

    INSERT INTO Layercake.silv_paid_amount_no_event
        (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, payment_method_id, payer_type_id,
         concession_type_id, country_id, local_group_id, contact_country_id, grade_id, membership_status_id,
         load_id, created_at, updated_at)
    VALUES (N'D2', 2026, 10.0000, 0.0000, 0, 0, 0, 0, 0, 0, 0, 0, 7, '2026-01-01 00:00:00.000', '2026-01-01 00:00:00.000');

    EXEC Layercake.usp_load_silv_paid_amount_no_event @run_id = 'E9000000-0000-0000-0000-000000000011';

    SELECT CAST(s.contact_no AS varbinary(400)) AS contact_bytes, s.created_at
    INTO #Actual
    FROM Layercake.silv_paid_amount_no_event AS s;

    SELECT CAST(N'd2' AS varbinary(400)) AS contact_bytes, CAST('2026-01-01 00:00:00.000' AS datetime2(3)) AS created_at
    INTO #Expected;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = 'E9000000-0000-0000-0000-000000000011';

    SELECT CAST('Success' AS varchar(10)) AS status, 0 AS rows_inserted, 1 AS rows_updated, 0 AS rows_deleted
    INTO #ExpectedLog;

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD037_dev.[test silver load fails on an amount that overflows decimal 19 4 logs Failed and leaves the target unchanged]
AS
BEGIN
    INSERT INTO Layercake.silv_paid_amount_no_event
        (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, payment_method_id, payer_type_id,
         concession_type_id, country_id, local_group_id, contact_country_id, grade_id, membership_status_id, load_id)
    VALUES (N'E0', 2025, 5.0000, 0.0000, 0, 0, 0, 0, 0, 0, 0, 0, 1);

    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (90021, N'E1', 2026, 'Fully Paid', 10000000000000000.000000, 0);

    SELECT s.contact_no, s.campaign_year, s.paid_amount_gbp, s.load_id INTO #Before FROM Layercake.silv_paid_amount_no_event AS s;

    BEGIN TRY
        EXEC Layercake.usp_load_silv_paid_amount_no_event @run_id = 'E9000000-0000-0000-0000-000000000021';
        EXEC tSQLt.Fail 'usp_load_silv_paid_amount_no_event did not fail on an overflowing amount';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 8115 THROW;
    END CATCH;

    SELECT s.contact_no, s.campaign_year, s.paid_amount_gbp, s.load_id INTO #After FROM Layercake.silv_paid_amount_no_event AS s;
    EXEC tSQLt.AssertEqualsTable '#Before', '#After';

    DECLARE @status varchar(10), @msg nvarchar(4000);
    SELECT @status = l.status, @msg = l.error_message
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = 'E9000000-0000-0000-0000-000000000021' AND l.step_name = 'silv_paid_amount_no_event';

    EXEC tSQLt.AssertEqualsString 'Failed', @status;
    EXEC tSQLt.AssertLike N'%(error 8115%', @msg;
END;
GO

CREATE PROCEDURE test_MOD037_dev.[test gold maps only a reportable local group to its dim country and copies the rest]
AS
BEGIN
    INSERT INTO Layercake.silv_paid_amount_no_event
        (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, payment_method_id, payer_type_id,
         concession_type_id, country_id, local_group_id, contact_country_id, grade_id, membership_status_id, load_id)
    VALUES (N'F1', 2026, 12.5000, 2.5000, 1, 1, 1, 3, 3, 1, 2, 1, 1),
           (N'F2', 2026, 7.0000, 0.0000, 2, 1, 1, 3, 4, 3, 1, 0, 1);

    EXEC Layercake.usp_load_fact_paid_amount_no_event;

    SELECT v.contact_no, v.campaign_year, v.payment_method_id, v.payer_type_id, v.concession_type_id, v.country_id,
           v.local_group_id, v.contact_country_id, v.grade_id, v.membership_status_id,
           CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.paid_bad_debt_write_off_gbp AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (N'F1', 2026, 1, 1, 1, 1000001, 3, 1, 2, 1, 12.5000, 2.5000),
                 (N'F2', 2026, 2, 1, 1, 3, 4, 3, 1, 0, 7.0000, 0.0000))
         AS v(contact_no, campaign_year, payment_method_id, payer_type_id, concession_type_id, country_id,
              local_group_id, contact_country_id, grade_id, membership_status_id, paid_amount_gbp, paid_bad_debt_write_off_gbp);

    SELECT f.contact_no, f.campaign_year, f.payment_method_id, f.payer_type_id, f.concession_type_id, f.country_id,
           f.local_group_id, f.contact_country_id, f.grade_id, f.membership_status_id, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp
    INTO #Actual
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD037_dev.[test gold load fails on a duplicate key logs Failed and leaves the fact unchanged]
AS
BEGIN
    EXEC tSQLt.ApplyConstraint 'Layercake.fact_paid_amount_no_event', 'PK_Layercake_fact_paid_amount_no_event';

    INSERT INTO Layercake.fact_paid_amount_no_event
        (contact_no, campaign_year, payment_method_id, payer_type_id, concession_type_id, country_id, local_group_id,
         contact_country_id, grade_id, membership_status_id, paid_amount_gbp, paid_bad_debt_write_off_gbp, load_id)
    VALUES (N'G0', 2025, 0, 0, 0, 0, 0, 0, 0, 0, 5.0000, 0.0000, 1);

    INSERT INTO Layercake.silv_paid_amount_no_event
        (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, payment_method_id, payer_type_id,
         concession_type_id, country_id, local_group_id, contact_country_id, grade_id, membership_status_id, load_id)
    VALUES (N'G0', 2025, 5.0000, 0.0000, 0, 0, 0, 0, 0, 0, 0, 0, 1),
           (N'G1', 2026, 1.0000, 0.0000, 0, 0, 0, 0, 0, 0, 0, 0, 1),
           (N'g1', 2026, 2.0000, 0.0000, 0, 0, 0, 0, 0, 0, 0, 0, 1);

    SELECT f.contact_no, f.campaign_year, f.paid_amount_gbp INTO #Before FROM Layercake.fact_paid_amount_no_event AS f;

    BEGIN TRY
        EXEC Layercake.usp_load_fact_paid_amount_no_event @run_id = 'E9000000-0000-0000-0000-000000000031';
        EXEC tSQLt.Fail 'usp_load_fact_paid_amount_no_event did not fail on a duplicate key';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2627 THROW;
    END CATCH;

    SELECT f.contact_no, f.campaign_year, f.paid_amount_gbp INTO #After FROM Layercake.fact_paid_amount_no_event AS f;
    EXEC tSQLt.AssertEqualsTable '#Before', '#After';

    DECLARE @status varchar(10), @msg nvarchar(4000);
    SELECT @status = l.status, @msg = l.error_message
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = 'E9000000-0000-0000-0000-000000000031' AND l.step_name = 'fact_paid_amount_no_event';

    EXEC tSQLt.AssertEqualsString 'Failed', @status;
    EXEC tSQLt.AssertLike N'%(error 2627%', @msg;
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD037_dev.[test the check fails on a year held only in bronze and names both totals at 4 dp]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (90041, N'H1', 2025, 'Fully Paid', 12.345678, 0),
           (90042, N'H2', 2026, 'Fully Paid', 3.000000, 0);

    INSERT INTO Layercake.fact_paid_amount_no_event
        (contact_no, campaign_year, payment_method_id, payer_type_id, concession_type_id, country_id, local_group_id,
         contact_country_id, grade_id, membership_status_id, paid_amount_gbp, paid_bad_debt_write_off_gbp, load_id)
    VALUES (N'H2', 2026, 0, 0, 0, 0, 0, 0, 0, 0, 3.0000, 0.0000, 1);

    BEGIN TRY
        EXEC Layercake.usp_check_gold_paid_amount @run_id = 'E9000000-0000-0000-0000-000000000041';
        EXEC tSQLt.Fail 'usp_check_gold_paid_amount did not fail on a year held only in bronze';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 50373 THROW;
    END CATCH;

    DECLARE @status varchar(10), @msg nvarchar(4000);
    SELECT @status = l.status, @msg = l.error_message
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = 'E9000000-0000-0000-0000-000000000041' AND l.step_name = 'gold_paid_amount_check';

    EXEC tSQLt.AssertEqualsString 'Failed', @status;
    EXEC tSQLt.AssertLike N'%Campaign Year 2025 gold 0.0000 bronze 12.3457%', @msg;
    DECLARE @names_2026 int = CASE WHEN @msg LIKE N'%Campaign Year 2026%' THEN 1 ELSE 0 END;
    EXEC tSQLt.AssertEquals 0, @names_2026;
END;
GO

CREATE PROCEDURE test_MOD037_dev.[test the run loads no-event silver after event amounts gold after gold event columns and checks last]
AS
BEGIN
    CREATE TABLE #calls (call_no int IDENTITY(1,1) NOT NULL, proc_name varchar(60) COLLATE DATABASE_DEFAULT NOT NULL);

    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_subs_invoice';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_subs_invoice_line';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_corporate_subscription';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_concession';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_brnz_subs_payment';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_ref_invoice_line_type';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_ref_currency';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_ref_concession_type';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_dim_payment_method';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_dim_payer_type';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_dim_currency';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_dim_concession_type';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_member_year_attributes';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_event_amount',
        @CommandToExecute = N'INSERT INTO #calls (proc_name) VALUES (''silv_event_amount'');';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_paid_amount_no_event',
        @CommandToExecute = N'INSERT INTO #calls (proc_name) VALUES (''silv_paid_amount_no_event'');';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_data_anomaly_segment',
        @CommandToExecute = N'INSERT INTO #calls (proc_name) VALUES (''anomaly_segment'');';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_data_anomaly_invoice';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_silv_membership_events_segments';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_fact_membership_events_segments',
        @CommandToExecute = N'INSERT INTO #calls (proc_name) VALUES (''fact_membership_events_segments'');';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_load_fact_paid_amount_no_event',
        @CommandToExecute = N'INSERT INTO #calls (proc_name) VALUES (''fact_paid_amount_no_event'');';
    EXEC tSQLt.SpyProcedure N'Layercake.usp_check_gold_paid_amount',
        @CommandToExecute = N'INSERT INTO #calls (proc_name) VALUES (''gold_paid_amount_check'');';

    EXEC Layercake.usp_run_payment_segments @run_id = 'E9000000-0000-0000-0000-000000000051';

    SELECT v.call_no, CAST(v.proc_name AS varchar(60)) COLLATE DATABASE_DEFAULT AS proc_name
    INTO #Expected
    FROM (VALUES (1, 'silv_event_amount'),
                 (2, 'silv_paid_amount_no_event'),
                 (3, 'anomaly_segment'),
                 (4, 'fact_membership_events_segments'),
                 (5, 'fact_paid_amount_no_event'),
                 (6, 'gold_paid_amount_check')) AS v(call_no, proc_name);

    SELECT c.call_no, c.proc_name INTO #Actual FROM #calls AS c;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    DECLARE @same_run int =
        (SELECT COUNT(*) FROM Layercake.usp_check_gold_paid_amount_SpyProcedureLog AS s
         WHERE s.run_id = 'E9000000-0000-0000-0000-000000000051');
    EXEC tSQLt.AssertEquals 1, @same_run;
END;
GO
