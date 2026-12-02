EXEC tSQLt.NewTestClass 'test_MOD037';
GO

CREATE PROCEDURE test_MOD037.[SetUp]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
    EXEC tSQLt.FakeTable 'Subs.vwSubsPayments';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment', @Defaults = 1;
    EXEC tSQLt.FakeTable 'Layercake.silv_event_amount';
    EXEC tSQLt.FakeTable 'Layercake.silv_membership_events';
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
    VALUES (2023, '2022-10-01', '2023-09-30', '2023-09-30'),
           (2024, '2023-10-01', '2024-09-30', '2024-09-30'),
           (2025, '2024-10-01', '2025-09-30', '2025-09-30'),
           (2026, '2025-10-01', '2026-09-30', '2026-09-30'),
           (2027, '2026-10-01', '2027-09-30', '2027-09-30');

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
           (3, '10000000-0000-0000-0000-000000000003', N'Gulf India', 3, N'MEA', 'MEA', 0, 1, 1000001);
END;
GO

CREATE PROCEDURE test_MOD037.[Arrange S29]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37001, N'PG1', 2026, 'Fully Paid', 400.000000, 0),
           (37002, N'PG2', 2026, 'Bad Debt Write Off', 120.000000, 0),
           (37003, N'PG2', 2026, 'Fully Paid', 30.000000, 0),
           (37004, N'PG3', 2026, 'Fully Paid', 80.000000, 0),
           (37005, N'PG4', 2026, 'Fully Paid', 100.000000, 0),
           (37006, N'PG4', 2026, 'No Payment', -100.000000, 0),
           (37007, N'PG5', 2026, 'Fully Paid', 50.000000, 0),
           (37008, N'PG5', 2026, 'No Payment', -50.000000, 0),
           (37009, N'PG6', 2025, 'Fully Paid', 30.000000, 0),
           (37010, N'PG6', 2026, 'Fully Paid', 200.000000, 0),
           (37011, N'PG3', NULL, 'Fully Paid', 75.000000, 0);

    INSERT INTO Layercake.brnz_contact (ContactId, Rics_contactno, rics_countryid, rics_localgroupid, _is_deleted)
    VALUES ('C0000000-0000-0000-0000-000000000002', N'PG2', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 0),
           ('C0000000-0000-0000-0000-000000000005', N'PG5', '00000000-0000-0000-0000-000000000003', NULL, 0);

    INSERT INTO Layercake.silv_member_base (contact_id, contact_no, enrolment_date, election_date, retirement_date)
    VALUES ('C0000000-0000-0000-0000-000000000002', N'PG2', NULL, '2015-01-01', NULL),
           ('C0000000-0000-0000-0000-000000000005', N'PG5', NULL, '2010-05-01', '2024-03-01');

    INSERT INTO Layercake.silv_member_year_attributes
        (contact_no, campaign_year, payment_method_id, payment_method_carried, payer_type_id, payer_type_carried,
         concession_type_id, concession_type_carried, load_id)
    VALUES (N'PG2', 2026, 1, 0, 1, 0, 1, 0, 1);

    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, event_date, amount_campaign_year, amount_status, load_id,
         paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (N'RN:PG1:2026', 3601, N'PG1', 'Renewal', '2025-10-20', 2026, 'No invoice', 1, 400.0000, 0.0000),
           (N'JN:PG2', 3602, N'PG2', 'Join', '2023-11-01', 2024, 'No invoice', 1, NULL, NULL),
           (N'RN:PG4:2026', 3604, N'PG4', 'Renewal', '2025-10-25', 2026, 'No invoice', 1, 0.0000, 0.0000),
           (N'JN:PG6', 3606, N'PG6', 'Join', '2025-09-15', 2026, 'No invoice', 1, 200.0000, 0.0000);

    INSERT INTO Layercake.silv_membership_events
        (event_id, event_nk, event_type, event_subtype, event_date, contact_no, campaign_year, campaign_quarter,
         amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3601, N'RN:PG1:2026', 'Renewal', 'Standard', '2025-10-20', N'PG1', 2026, 'Q1', 2026, 400.0000, 0.0000),
           (3602, N'JN:PG2', 'Join', 'Direct Entry', '2023-11-01', N'PG2', 2024, 'Q1', 2024, NULL, NULL),
           (3603, N'LA:PG2:2026', 'Lapse', 'Standard', '2026-02-01', N'PG2', 2026, 'Q2', NULL, NULL, NULL),
           (3604, N'RN:PG4:2026', 'Renewal', 'Standard', '2025-10-25', N'PG4', 2026, 'Q1', 2026, 0.0000, 0.0000),
           (3606, N'JN:PG6', 'Join', 'Direct Entry', '2025-09-15', N'PG6', 2025, 'Q4', 2026, 200.0000, 0.0000);

    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_subtype, event_date, contact_no, campaign_year, campaign_quarter,
         amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3601, 'Renewal', 'Standard', '2025-10-20', N'PG1', 2026, 'Q1', 2026, 400.0000, 0.0000),
           (3602, 'Join', 'Direct Entry', '2023-11-01', N'PG2', 2024, 'Q1', 2024, NULL, NULL),
           (3603, 'Lapse', 'Standard', '2026-02-01', N'PG2', 2026, 'Q2', NULL, NULL, NULL),
           (3604, 'Renewal', 'Standard', '2025-10-25', N'PG4', 2026, 'Q1', 2026, 0.0000, 0.0000),
           (3606, 'Join', 'Direct Entry', '2025-09-15', N'PG6', 2025, 'Q4', 2026, 200.0000, 0.0000);
END;
GO

CREATE PROCEDURE test_MOD037.[Arrange run spies]
    @real_bronze_payment bit = 0,
    @event_amount_cmd nvarchar(max) = NULL,
    @fact_events_cmd nvarchar(max) = NULL
AS
BEGIN
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_bronze';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silver';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_gold';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_daily_count',
        @CommandToExecute = N'DECLARE @l bigint; EXEC Layercake.usp_etl_log_start @run_id, ''silver'', ''daily_count_stub'', @l OUTPUT; EXEC Layercake.usp_etl_log_end @l, ''Success'';';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_fact_daily_member_count_detail',
        @CommandToExecute = N'DECLARE @l bigint; EXEC Layercake.usp_etl_log_start @run_id, ''gold'', ''daily_fact_stub'', @l OUTPUT; EXEC Layercake.usp_etl_log_end @l, ''Success'';';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_subs_invoice';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_subs_invoice_line';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_corporate_subscription';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_concession';
    IF @real_bronze_payment = 0
        EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_brnz_subs_payment';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_ref_invoice_line_type';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_ref_currency';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_ref_concession_type';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_dim_payment_method';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_dim_payer_type';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_dim_currency';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_dim_concession_type';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_member_year_attributes';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_event_amount', @CommandToExecute = @event_amount_cmd;
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_data_anomaly_segment';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_data_anomaly_invoice';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_silv_membership_events_segments';
    EXEC tSQLt.SpyProcedure @ProcedureName = N'Layercake.usp_load_fact_membership_events_segments', @CommandToExecute = @fact_events_cmd;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-001 one daily run loads the four S29 no-event contact-years in silver and gold and leaves the events unchanged]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies];

    SELECT * INTO #SilvEventsBefore FROM Layercake.silv_membership_events;
    SELECT * INTO #FactEventsBefore FROM Layercake.fact_membership_events;
    SELECT * INTO #EventAmountBefore FROM Layercake.silv_event_amount;

    EXEC Layercake.usp_run_daily_load;

    SELECT v.contact_no, v.campaign_year,
           CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.paid_bad_debt_write_off_gbp AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (N'PG2', 2026, 150.0000, 120.0000),
                 (N'PG3', 2026, 80.0000, 0.0000),
                 (N'PG5', 2026, 0.0000, 0.0000),
                 (N'PG6', 2025, 30.0000, 0.0000)) AS v(contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp);

    SELECT f.contact_no, f.campaign_year, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp
    INTO #ActualGold
    FROM Layercake.fact_paid_amount_no_event AS f;

    SELECT s.contact_no, s.campaign_year, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp
    INTO #ActualSilver
    FROM Layercake.silv_paid_amount_no_event AS s;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualSilver';

    EXEC tSQLt.AssertEqualsTable '#SilvEventsBefore', 'Layercake.silv_membership_events';
    EXEC tSQLt.AssertEqualsTable '#FactEventsBefore', 'Layercake.fact_membership_events';
    EXEC tSQLt.AssertEqualsTable '#EventAmountBefore', 'Layercake.silv_event_amount';

    DECLARE @run_id uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.layer, v.step_name, v.status
    INTO #ExpectedLog
    FROM (VALUES ('run', 'usp_run_daily_load', 'Success'),
                 ('run', 'usp_run_payment_segments', 'Success'),
                 ('silver', 'silv_paid_amount_no_event', 'Success'),
                 ('gold', 'fact_paid_amount_no_event', 'Success'),
                 ('gold', 'gold_paid_amount_check', 'Success'),
                 ('silver', 'daily_count_stub', 'Success'),
                 ('gold', 'daily_fact_stub', 'Success')) AS v(layer, step_name, status);

    SELECT l.layer, l.step_name, l.status
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id;

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-002 the no-event set is the complement of the event amount carriers whatever their amount_status]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37101, N'PN1', 2026, 'Fully Paid', 50.000000, 0),
           (37102, N'PN2', 2026, 'Fully Paid', 70.000000, 0),
           (37103, N'PN3', 2026, 'Fully Paid', 20.000000, 0),
           (37104, N'PN4', 2026, 'Fully Paid', 15.000000, 0),
           (37105, N'PN5', 2026, 'Fully Paid', 99.000000, 1),
           (37106, N'PN6', NULL, 'Fully Paid', 40.000000, 0);

    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, event_date, amount_campaign_year, amount_status, load_id,
         paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (N'RN:PN1:2026', 3701, N'PN1', 'Renewal', '2025-11-01', 2026, 'No invoice', 1, 50.0000, 0.0000),
           (N'RN:PN2:2026', 3702, N'PN2', 'Renewal', '2025-10-15', 2026, 'Counted on another event', 1, NULL, NULL),
           (N'RA:PN2:2026', 3703, N'PN2', 'Readmission', '2026-01-20', 2026, 'Invoiced', 1, 70.0000, 0.0000),
           (N'RN:PN4:2025', 3704, N'PN4', 'Renewal', '2024-10-15', 2025, 'No invoice', 1, NULL, NULL);

    INSERT INTO Layercake.silv_membership_events
        (event_id, event_nk, event_type, event_subtype, event_date, contact_no, campaign_year, campaign_quarter,
         amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3705, N'LA:PN3:2026', 'Lapse', 'Standard', '2026-02-01', N'PN3', 2026, 'Q2', NULL, NULL, NULL);

    EXEC Layercake.usp_load_silv_paid_amount_no_event;

    SELECT v.contact_no, v.campaign_year,
           CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.paid_bad_debt_write_off_gbp AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (N'PN3', 2026, 20.0000, 0.0000),
                 (N'PN4', 2026, 15.0000, 0.0000)) AS v(contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp);

    SELECT s.contact_no, s.campaign_year, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp
    INTO #Actual
    FROM Layercake.silv_paid_amount_no_event AS s;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-003 S29 no-event rows carry the attributes local group country and grade and status segments in silver and gold]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.dim_country';
    INSERT INTO Layercake.dim_country (id, country_id, country_name, region_name, market_reporting_region)
    VALUES (0, '00000000-0000-0000-0000-000000000000', N'N/A', N'N/A', 'N/A'),
           (1, '00000000-0000-0000-0000-000000000001', N'United Kingdom', N'UK&I', 'UK&I'),
           (2, '00000000-0000-0000-0000-000000000002', N'United Arab Emirates', N'MEA', 'MEA'),
           (3, '00000000-0000-0000-0000-000000000003', N'India', N'APAC', 'APAC');

    EXEC test_MOD037.[Arrange S29];

    EXEC Layercake.usp_load_silv_paid_amount_no_event;
    EXEC Layercake.usp_load_fact_paid_amount_no_event;

    SELECT v.contact_no, v.campaign_year, v.payment_method_id, v.payer_type_id, v.concession_type_id, v.country_id,
           v.local_group_id, v.contact_country_id, v.grade_id, v.membership_status_id
    INTO #Expected
    FROM (VALUES (N'PG2', 2026, 1, 1, 1, 2, 1, 1, 2, 1),
                 (N'PG3', 2026, 0, 0, 0, 0, 0, 0, 0, 0),
                 (N'PG5', 2026, 0, 0, 0, 3, 0, 3, 2, 2),
                 (N'PG6', 2025, 0, 0, 0, 0, 0, 0, 0, 0))
         AS v(contact_no, campaign_year, payment_method_id, payer_type_id, concession_type_id, country_id,
              local_group_id, contact_country_id, grade_id, membership_status_id);

    SELECT s.contact_no, s.campaign_year, s.payment_method_id, s.payer_type_id, s.concession_type_id, s.country_id,
           s.local_group_id, s.contact_country_id, s.grade_id, s.membership_status_id
    INTO #ActualSilver
    FROM Layercake.silv_paid_amount_no_event AS s;

    SELECT f.contact_no, f.campaign_year, f.payment_method_id, f.payer_type_id, f.concession_type_id, f.country_id,
           f.local_group_id, f.contact_country_id, f.grade_id, f.membership_status_id
    INTO #ActualGold
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualSilver';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold';

    DECLARE @region nvarchar(200) =
        (SELECT d.region_name
         FROM Layercake.fact_paid_amount_no_event AS f
         INNER JOIN Layercake.dim_country AS d ON d.id = f.country_id
         WHERE f.contact_no = N'PG2' AND f.campaign_year = 2026);
    EXEC tSQLt.AssertEqualsString N'MEA', @region;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-004 carried attributes count the other years do not a soft-deleted contact takes 0 and gold maps the group country]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37201, N'PS1', 2026, 'Fully Paid', 10.000000, 0),
           (37202, N'PS2', 2026, 'Fully Paid', 11.000000, 0),
           (37203, N'PS3', 2026, 'Fully Paid', 12.000000, 0),
           (37204, N'PS4', 2026, 'Fully Paid', 13.000000, 0);

    INSERT INTO Layercake.silv_member_year_attributes
        (contact_no, campaign_year, payment_method_id, payment_method_carried, payer_type_id, payer_type_carried,
         concession_type_id, concession_type_carried, load_id)
    VALUES (N'PS1', 2025, 2, 0, 1, 0, 1, 0, 1),
           (N'PS1', 2026, 2, 1, 1, 1, 1, 0, 1),
           (N'PS2', 2025, 2, 0, 1, 0, 1, 0, 1);

    INSERT INTO Layercake.brnz_contact (ContactId, Rics_contactno, rics_countryid, rics_localgroupid, _is_deleted)
    VALUES ('C0000000-0000-0000-0000-000000000203', N'PS3', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000003', 0),
           ('C0000000-0000-0000-0000-000000000204', N'PS4', '00000000-0000-0000-0000-000000000001', NULL, 1);

    EXEC Layercake.usp_load_silv_paid_amount_no_event;
    EXEC Layercake.usp_load_fact_paid_amount_no_event;

    SELECT v.contact_no, v.payment_method_id, v.payer_type_id, v.concession_type_id, v.country_id, v.local_group_id, v.contact_country_id
    INTO #ExpectedSilver
    FROM (VALUES (N'PS1', 2, 1, 1, 0, 0, 0),
                 (N'PS2', 0, 0, 0, 0, 0, 0),
                 (N'PS3', 0, 0, 0, 3, 3, 1),
                 (N'PS4', 0, 0, 0, 0, 0, 0))
         AS v(contact_no, payment_method_id, payer_type_id, concession_type_id, country_id, local_group_id, contact_country_id);

    SELECT v.contact_no, v.payment_method_id, v.payer_type_id, v.concession_type_id, v.country_id, v.local_group_id, v.contact_country_id
    INTO #ExpectedGold
    FROM (VALUES (N'PS1', 2, 1, 1, 0, 0, 0),
                 (N'PS2', 0, 0, 0, 0, 0, 0),
                 (N'PS3', 0, 0, 0, 1000001, 3, 1),
                 (N'PS4', 0, 0, 0, 0, 0, 0))
         AS v(contact_no, payment_method_id, payer_type_id, concession_type_id, country_id, local_group_id, contact_country_id);

    SELECT s.contact_no, s.payment_method_id, s.payer_type_id, s.concession_type_id, s.country_id, s.local_group_id, s.contact_country_id
    INTO #ActualSilver
    FROM Layercake.silv_paid_amount_no_event AS s;

    SELECT f.contact_no, f.payment_method_id, f.payer_type_id, f.concession_type_id, f.country_id, f.local_group_id, f.contact_country_id
    INTO #ActualGold
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#ExpectedSilver', '#ActualSilver';
    EXEC tSQLt.AssertEqualsTable '#ExpectedGold', '#ActualGold';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-005 grade and status are set as at 1 October of the Campaign Year inclusive]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37301, N'PG8', 2026, 'Fully Paid', 10.000000, 0),
           (37302, N'PG9', 2026, 'Fully Paid', 10.000000, 0),
           (37303, N'PG10', 2026, 'Fully Paid', 10.000000, 0);

    INSERT INTO Layercake.silv_member_base (contact_id, contact_no, enrolment_date, election_date, retirement_date)
    VALUES ('C0000000-0000-0000-0000-000000000308', N'PG8', NULL, '2025-10-01', '2025-10-01'),
           ('C0000000-0000-0000-0000-000000000309', N'PG9', '2020-01-01', '2025-10-02', '2025-10-02'),
           ('C0000000-0000-0000-0000-000000000310', N'PG10', NULL, '2025-09-30', '2025-10-02');

    EXEC Layercake.usp_load_silv_paid_amount_no_event;
    EXEC Layercake.usp_load_fact_paid_amount_no_event;

    SELECT v.contact_no, v.campaign_year, v.grade_id, v.membership_status_id
    INTO #Expected
    FROM (VALUES (N'PG8', 2026, 2, 2),
                 (N'PG9', 2026, 1, 0),
                 (N'PG10', 2026, 2, 1)) AS v(contact_no, campaign_year, grade_id, membership_status_id);

    SELECT s.contact_no, s.campaign_year, s.grade_id, s.membership_status_id
    INTO #ActualSilver
    FROM Layercake.silv_paid_amount_no_event AS s;

    SELECT f.contact_no, f.campaign_year, f.grade_id, f.membership_status_id
    INTO #ActualGold
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualSilver';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-006 gold paid amount by year equals bronze for 2025 and 2026 and the no-year row is in neither fact]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies];

    EXEC Layercake.usp_run_daily_load;

    SELECT v.campaign_year,
           CAST(v.on_events AS decimal(19,4)) AS on_events,
           CAST(v.no_event AS decimal(19,4)) AS no_event,
           CAST(v.bronze AS decimal(19,4)) AS bronze
    INTO #Expected
    FROM (VALUES (2025, 0.0000, 30.0000, 30.0000),
                 (2026, 600.0000, 230.0000, 830.0000)) AS v(campaign_year, on_events, no_event, bronze);

    SELECT y.campaign_year,
           CAST(ISNULL((SELECT SUM(e.paid_amount_gbp) FROM Layercake.fact_membership_events AS e
                        WHERE e.amount_campaign_year = y.campaign_year), 0) AS decimal(19,4)) AS on_events,
           CAST(ISNULL((SELECT SUM(n.paid_amount_gbp) FROM Layercake.fact_paid_amount_no_event AS n
                        WHERE n.campaign_year = y.campaign_year), 0) AS decimal(19,4)) AS no_event,
           CAST(ISNULL((SELECT SUM(p.subs_paid_gbp) FROM Layercake.brnz_subs_payment AS p
                        WHERE p.campaign_year = y.campaign_year AND p._is_deleted = 0), 0) AS decimal(19,4)) AS bronze
    INTO #Actual
    FROM (VALUES (2025), (2026)) AS y(campaign_year);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    DECLARE @all_no_event decimal(19,4) = (SELECT CAST(SUM(n.paid_amount_gbp) AS decimal(19,4)) FROM Layercake.fact_paid_amount_no_event AS n);
    EXEC tSQLt.AssertEquals 260.0000, @all_no_event;

    DECLARE @null_years int = (SELECT COUNT(*) FROM Layercake.fact_paid_amount_no_event AS n WHERE n.campaign_year IS NULL);
    EXEC tSQLt.AssertEquals 0, @null_years;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-007 a new carrier removes the row and a new payment restates it on the next daily run]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies];

    EXEC Layercake.usp_run_daily_load;

    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, event_date, amount_campaign_year, amount_status, load_id,
         paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (N'RN:PG3:2026', 3607, N'PG3', 'Renewal', '2025-11-10', 2026, 'No invoice', 1, 80.0000, 0.0000);
    INSERT INTO Layercake.silv_membership_events
        (event_id, event_nk, event_type, event_subtype, event_date, contact_no, campaign_year, campaign_quarter,
         amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3607, N'RN:PG3:2026', 'Renewal', 'Standard', '2025-11-10', N'PG3', 2026, 'Q1', 2026, 80.0000, 0.0000);
    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_subtype, event_date, contact_no, campaign_year, campaign_quarter,
         amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3607, 'Renewal', 'Standard', '2025-11-10', N'PG3', 2026, 'Q1', 2026, 80.0000, 0.0000);
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37012, N'PG5', 2026, 'Fully Paid', 25.000000, 0);

    EXEC Layercake.usp_run_daily_load;

    SELECT v.contact_no, v.campaign_year,
           CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.paid_bad_debt_write_off_gbp AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (N'PG2', 2026, 150.0000, 120.0000),
                 (N'PG5', 2026, 25.0000, 0.0000),
                 (N'PG6', 2025, 30.0000, 0.0000)) AS v(contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp);

    SELECT f.contact_no, f.campaign_year, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp
    INTO #Actual
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    DECLARE @gold_2026 decimal(19,4) =
        CAST(ISNULL((SELECT SUM(e.paid_amount_gbp) FROM Layercake.fact_membership_events AS e WHERE e.amount_campaign_year = 2026), 0)
           + ISNULL((SELECT SUM(n.paid_amount_gbp) FROM Layercake.fact_paid_amount_no_event AS n WHERE n.campaign_year = 2026), 0)
             AS decimal(19,4));
    EXEC tSQLt.AssertEquals 855.0000, @gold_2026;

    DECLARE @run_id uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.layer, v.step_name, v.status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('silver', 'silv_paid_amount_no_event', 'Success', 0, 1, 1),
                 ('gold', 'fact_paid_amount_no_event', 'Success', 0, 1, 1),
                 ('gold', 'gold_paid_amount_check', 'Success', 0, 0, 0))
         AS v(layer, step_name, status, rows_inserted, rows_updated, rows_deleted);

    SELECT l.layer, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id
      AND l.step_name IN ('silv_paid_amount_no_event', 'fact_paid_amount_no_event', 'gold_paid_amount_check');

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-008 a rerun on unchanged data leaves silver and gold untouched and logs 0 0 0]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies];

    EXEC Layercake.usp_run_daily_load;

    SELECT * INTO #SilverBefore FROM Layercake.silv_paid_amount_no_event;
    SELECT * INTO #GoldBefore FROM Layercake.fact_paid_amount_no_event;

    EXEC Layercake.usp_run_daily_load;

    EXEC tSQLt.AssertEqualsTable '#SilverBefore', 'Layercake.silv_paid_amount_no_event';
    EXEC tSQLt.AssertEqualsTable '#GoldBefore', 'Layercake.fact_paid_amount_no_event';

    DECLARE @run_id uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.layer, v.step_name, v.status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('silver', 'silv_paid_amount_no_event', 'Success', 0, 0, 0),
                 ('gold', 'fact_paid_amount_no_event', 'Success', 0, 0, 0),
                 ('gold', 'gold_paid_amount_check', 'Success', 0, 0, 0))
         AS v(layer, step_name, status, rows_inserted, rows_updated, rows_deleted);

    SELECT l.layer, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id
      AND l.step_name IN ('silv_paid_amount_no_event', 'fact_paid_amount_no_event', 'gold_paid_amount_check');

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-009 an attribute change alone restates the row in place and a new contact-year is inserted]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies];

    EXEC Layercake.usp_run_daily_load;

    DECLARE @created_before datetime2(3) =
        (SELECT f.created_at FROM Layercake.fact_paid_amount_no_event AS f WHERE f.contact_no = N'PG2' AND f.campaign_year = 2026);

    UPDATE Layercake.silv_member_year_attributes
    SET payment_method_id = 2
    WHERE contact_no = N'PG2' AND campaign_year = 2026;
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37013, N'PG11', 2027, 'Fully Paid', 5.000000, 0);

    EXEC Layercake.usp_run_daily_load;

    SELECT v.contact_no, v.campaign_year, v.payment_method_id, CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp
    INTO #Expected
    FROM (VALUES (N'PG2', 2026, 2, 150.0000),
                 (N'PG3', 2026, 0, 80.0000),
                 (N'PG5', 2026, 0, 0.0000),
                 (N'PG6', 2025, 0, 30.0000),
                 (N'PG11', 2027, 0, 5.0000)) AS v(contact_no, campaign_year, payment_method_id, paid_amount_gbp);

    SELECT f.contact_no, f.campaign_year, f.payment_method_id, f.paid_amount_gbp
    INTO #Actual
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    DECLARE @created_after datetime2(3) =
        (SELECT f.created_at FROM Layercake.fact_paid_amount_no_event AS f WHERE f.contact_no = N'PG2' AND f.campaign_year = 2026);
    EXEC tSQLt.AssertEquals @created_before, @created_after;

    DECLARE @run_id uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.layer, v.step_name, v.status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('silver', 'silv_paid_amount_no_event', 'Success', 1, 1, 0),
                 ('gold', 'fact_paid_amount_no_event', 'Success', 1, 1, 0),
                 ('gold', 'gold_paid_amount_check', 'Success', 0, 0, 0))
         AS v(layer, step_name, status, rows_inserted, rows_updated, rows_deleted);

    SELECT l.layer, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id
      AND l.step_name IN ('silv_paid_amount_no_event', 'fact_paid_amount_no_event', 'gold_paid_amount_check');

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-010 on the AC-028-15 set gold gives 980 for 2025 with 250 on no event and 730 on events]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37401, N'PB1', 2025, 'Fully Paid', 450.000000, 0),
           (37402, N'PB2', 2025, 'Fully Paid', 300.000000, 0),
           (37403, N'PB2', 2025, 'No Payment', -20.000000, 0),
           (37404, N'PB3', 2025, 'Fully Paid', 250.000000, 0),
           (37405, N'PB4', NULL, 'Fully Paid', 75.000000, 0),
           (37406, N'PB1', 2024, 'Fully Paid', 40.000000, 0);

    INSERT INTO Layercake.silv_event_amount
        (event_nk, event_id, contact_no, event_type, event_date, amount_campaign_year, amount_status, load_id,
         paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (N'RN:PB1:2025', 3801, N'PB1', 'Renewal', '2024-10-20', 2025, 'Invoiced', 1, 450.0000, 0.0000),
           (N'RA:PB2:2025', 3802, N'PB2', 'Readmission', '2025-01-15', 2025, 'Invoiced', 1, 280.0000, 0.0000);

    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_subtype, event_date, contact_no, campaign_year, campaign_quarter,
         amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3801, 'Renewal', 'Standard', '2024-10-20', N'PB1', 2025, 'Q1', 2025, 450.0000, 0.0000),
           (3802, 'Readmission', 'Standard', '2025-01-15', N'PB2', 2025, 'Q2', 2025, 280.0000, 0.0000);

    EXEC test_MOD037.[Arrange run spies];

    EXEC Layercake.usp_run_daily_load;

    SELECT v.contact_no, v.campaign_year, CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp
    INTO #Expected
    FROM (VALUES (N'PB1', 2024, 40.0000),
                 (N'PB3', 2025, 250.0000)) AS v(contact_no, campaign_year, paid_amount_gbp);

    SELECT f.contact_no, f.campaign_year, f.paid_amount_gbp
    INTO #Actual
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    DECLARE @no_event decimal(19,4) =
        CAST(ISNULL((SELECT SUM(n.paid_amount_gbp) FROM Layercake.fact_paid_amount_no_event AS n WHERE n.campaign_year = 2025), 0) AS decimal(19,4));
    DECLARE @on_events decimal(19,4) =
        CAST(ISNULL((SELECT SUM(e.paid_amount_gbp) FROM Layercake.fact_membership_events AS e WHERE e.amount_campaign_year = 2025), 0) AS decimal(19,4));
    DECLARE @bronze decimal(19,4) =
        CAST((SELECT SUM(p.subs_paid_gbp) FROM Layercake.brnz_subs_payment AS p WHERE p.campaign_year = 2025 AND p._is_deleted = 0) AS decimal(19,4));

    EXEC tSQLt.AssertEquals 250.0000, @no_event;
    EXEC tSQLt.AssertEquals 730.0000, @on_events;
    DECLARE @gold decimal(19,4) = @no_event + @on_events;
    EXEC tSQLt.AssertEquals 980.0000, @gold;
    EXEC tSQLt.AssertEquals 980.0000, @bronze;

    DECLARE @check_status varchar(10) =
        (SELECT l.status FROM Layercake.etl_run_log AS l WHERE l.step_name = 'gold_paid_amount_check');
    EXEC tSQLt.AssertEqualsString 'Success', @check_status;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-011 no-event fact rows have no null key or amount no repeated grain and 0 dimension orphans]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.dim_payment_method';
    EXEC tSQLt.FakeTable 'Layercake.dim_payer_type';
    EXEC tSQLt.FakeTable 'Layercake.dim_concession_type';
    EXEC tSQLt.FakeTable 'Layercake.dim_country';
    EXEC tSQLt.FakeTable 'Layercake.dim_local_group';
    EXEC tSQLt.FakeTable 'Layercake.dim_membership_grade';
    EXEC tSQLt.FakeTable 'Layercake.dim_membership_status';
    EXEC tSQLt.FakeTable 'Layercake.dim_campaign_year';

    INSERT INTO Layercake.dim_payment_method (id, payment_method_name)
    VALUES (-2, 'Not applicable'), (-1, 'Unrecognised'), (0, 'Unknown'), (1, 'Direct Debit'), (2, 'Card'), (5, 'Corporate');
    INSERT INTO Layercake.dim_payer_type (id, payer_type_name)
    VALUES (-2, 'Not applicable'), (-1, 'Unrecognised'), (0, 'Unknown'), (1, 'Individual'), (2, 'Corporate');
    INSERT INTO Layercake.dim_concession_type (id, concession_type_name, is_full_concession, is_perpetual)
    VALUES (-2, N'Not applicable', 0, 0), (-1, N'Unrecognised', 0, 0), (0, N'Unknown', 0, 0), (1, N'No concession', 0, 0);
    INSERT INTO Layercake.dim_country (id, country_id, country_name, region_name, market_reporting_region)
    VALUES (0, '00000000-0000-0000-0000-000000000000', N'N/A', N'N/A', 'N/A'),
           (1, '00000000-0000-0000-0000-000000000001', N'United Kingdom', N'UK&I', 'UK&I'),
           (2, '00000000-0000-0000-0000-000000000002', N'United Arab Emirates', N'MEA', 'MEA'),
           (3, '00000000-0000-0000-0000-000000000003', N'India', N'APAC', 'APAC'),
           (1000001, '00000000-0000-0000-0000-000000000003', N'India', N'MEA', 'MEA');
    INSERT INTO Layercake.dim_local_group (id, local_group_name)
    VALUES (-2, N'Not applicable'), (0, N'Unknown'), (1, N'Gulf'), (3, N'Gulf India');
    INSERT INTO Layercake.dim_membership_grade (id, grade_name) VALUES (0, 'N/A'), (1, 'Candidate'), (2, 'Qualified');
    INSERT INTO Layercake.dim_membership_status (id, status_name) VALUES (0, 'N/A'), (1, 'Practising'), (2, 'Retired');
    INSERT INTO Layercake.dim_campaign_year (campaign_year, campaign_year_start, campaign_year_end, bulk_lapse_date)
    VALUES (2023, '2022-10-01', '2023-09-30', '2023-09-30'),
           (2024, '2023-10-01', '2024-09-30', '2024-09-30'),
           (2025, '2024-10-01', '2025-09-30', '2025-09-30'),
           (2026, '2025-10-01', '2026-09-30', '2026-09-30'),
           (2027, '2026-10-01', '2027-09-30', '2027-09-30');

    EXEC test_MOD037.[Arrange S29];
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37203, N'PS3', 2026, 'Fully Paid', 12.000000, 0);
    INSERT INTO Layercake.brnz_contact (ContactId, Rics_contactno, rics_countryid, rics_localgroupid, _is_deleted)
    VALUES ('C0000000-0000-0000-0000-000000000203', N'PS3', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000003', 0);

    EXEC Layercake.usp_load_silv_paid_amount_no_event;
    EXEC Layercake.usp_load_fact_paid_amount_no_event;

    DECLARE @rows int = (SELECT COUNT(*) FROM Layercake.fact_paid_amount_no_event);
    EXEC tSQLt.AssertEquals 5, @rows;

    DECLARE @nulls int =
        (SELECT COUNT(*) FROM Layercake.fact_paid_amount_no_event AS f
         WHERE f.contact_no IS NULL OR f.campaign_year IS NULL OR f.payment_method_id IS NULL OR f.payer_type_id IS NULL
            OR f.concession_type_id IS NULL OR f.country_id IS NULL OR f.local_group_id IS NULL OR f.contact_country_id IS NULL
            OR f.grade_id IS NULL OR f.membership_status_id IS NULL OR f.paid_amount_gbp IS NULL OR f.paid_bad_debt_write_off_gbp IS NULL);
    EXEC tSQLt.AssertEquals 0, @nulls;

    DECLARE @repeated int =
        (SELECT COUNT(*) FROM (SELECT f.contact_no, f.campaign_year FROM Layercake.fact_paid_amount_no_event AS f
                               GROUP BY f.contact_no, f.campaign_year HAVING COUNT(*) > 1) AS d);
    EXEC tSQLt.AssertEquals 0, @repeated;

    DECLARE @orphans int =
        (SELECT COUNT(*) FROM Layercake.fact_paid_amount_no_event AS f
         WHERE NOT EXISTS (SELECT 1 FROM Layercake.dim_payment_method AS d WHERE d.id = f.payment_method_id)
            OR NOT EXISTS (SELECT 1 FROM Layercake.dim_payer_type AS d WHERE d.id = f.payer_type_id)
            OR NOT EXISTS (SELECT 1 FROM Layercake.dim_concession_type AS d WHERE d.id = f.concession_type_id)
            OR NOT EXISTS (SELECT 1 FROM Layercake.dim_country AS d WHERE d.id = f.country_id)
            OR NOT EXISTS (SELECT 1 FROM Layercake.dim_country AS d WHERE d.id = f.contact_country_id)
            OR NOT EXISTS (SELECT 1 FROM Layercake.dim_local_group AS d WHERE d.id = f.local_group_id)
            OR NOT EXISTS (SELECT 1 FROM Layercake.dim_membership_grade AS d WHERE d.id = f.grade_id)
            OR NOT EXISTS (SELECT 1 FROM Layercake.dim_membership_status AS d WHERE d.id = f.membership_status_id)
            OR NOT EXISTS (SELECT 1 FROM Layercake.dim_campaign_year AS d WHERE d.campaign_year = f.campaign_year));
    EXEC tSQLt.AssertEquals 0, @orphans;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-012 the silver and gold no-event tables have the designed columns types nullability and clustered key]
AS
BEGIN
    SELECT CAST(PARSENAME(r.OriginalName, 1) AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS table_name, r.ObjectId
    INTO #Tables
    FROM tSQLt.Private_RenamedObjectLog AS r
    WHERE PARSENAME(r.OriginalName, 1) IN (N'silv_paid_amount_no_event', N'fact_paid_amount_no_event')
      AND OBJECT_SCHEMA_NAME(r.ObjectId) = N'Layercake';

    SELECT t.table_name,
           CAST(c.name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS column_name,
           CAST(CASE WHEN ty.name = N'nvarchar' THEN ty.name + N'(' + CAST(c.max_length / 2 AS nvarchar(10)) + N')'
                     WHEN ty.name IN (N'decimal', N'numeric') THEN ty.name + N'(' + CAST(c.precision AS nvarchar(3)) + N',' + CAST(c.scale AS nvarchar(3)) + N')'
                     ELSE ty.name END AS nvarchar(40)) COLLATE DATABASE_DEFAULT AS data_type,
           CAST(c.is_nullable AS int) AS is_nullable
    INTO #Actual
    FROM #Tables AS t
    INNER JOIN sys.columns AS c ON c.object_id = t.ObjectId
    INNER JOIN sys.types AS ty ON ty.user_type_id = c.user_type_id;

    SELECT x.table_name, v.column_name, v.data_type, v.is_nullable
    INTO #Expected
    FROM (VALUES (N'silv_paid_amount_no_event'), (N'fact_paid_amount_no_event')) AS x(table_name)
    CROSS JOIN (VALUES (N'contact_no', N'nvarchar(200)', 0),
                       (N'campaign_year', N'int', 0),
                       (N'paid_amount_gbp', N'decimal(19,4)', 0),
                       (N'paid_bad_debt_write_off_gbp', N'decimal(19,4)', 0),
                       (N'payment_method_id', N'int', 0),
                       (N'payer_type_id', N'int', 0),
                       (N'concession_type_id', N'int', 0),
                       (N'country_id', N'int', 0),
                       (N'local_group_id', N'int', 0),
                       (N'contact_country_id', N'int', 0),
                       (N'grade_id', N'int', 0),
                       (N'membership_status_id', N'int', 0),
                       (N'load_id', N'bigint', 0),
                       (N'created_at', N'datetime2', 0),
                       (N'updated_at', N'datetime2', 0)) AS v(column_name, data_type, is_nullable);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    SELECT t.table_name,
           CAST(c.name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS column_name,
           CAST(ic.key_ordinal AS int) AS key_ordinal,
           CAST(i.type_desc AS nvarchar(60)) COLLATE DATABASE_DEFAULT AS type_desc
    INTO #ActualPk
    FROM #Tables AS t
    INNER JOIN sys.indexes AS i ON i.object_id = t.ObjectId AND i.is_primary_key = 1
    INNER JOIN sys.index_columns AS ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
    INNER JOIN sys.columns AS c ON c.object_id = ic.object_id AND c.column_id = ic.column_id;

    SELECT x.table_name, v.column_name, v.key_ordinal, v.type_desc
    INTO #ExpectedPk
    FROM (VALUES (N'silv_paid_amount_no_event'), (N'fact_paid_amount_no_event')) AS x(table_name)
    CROSS JOIN (VALUES (N'contact_no', 1, N'CLUSTERED'),
                       (N'campaign_year', 2, N'CLUSTERED')) AS v(column_name, key_ordinal, type_desc);

    EXEC tSQLt.AssertEqualsTable '#ExpectedPk', '#ActualPk';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-013 S29 no-event rows carry their Bad Debt Write Off part and none is null]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];

    EXEC Layercake.usp_load_silv_paid_amount_no_event;
    EXEC Layercake.usp_load_fact_paid_amount_no_event;

    SELECT v.contact_no, v.campaign_year,
           CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.paid_bad_debt_write_off_gbp AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (N'PG2', 2026, 150.0000, 120.0000),
                 (N'PG3', 2026, 80.0000, 0.0000),
                 (N'PG5', 2026, 0.0000, 0.0000),
                 (N'PG6', 2025, 30.0000, 0.0000)) AS v(contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp);

    SELECT s.contact_no, s.campaign_year, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp
    INTO #ActualSilver
    FROM Layercake.silv_paid_amount_no_event AS s;

    SELECT f.contact_no, f.campaign_year, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp
    INTO #ActualGold
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualSilver';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold';

    DECLARE @null_bdwo int =
        (SELECT COUNT(*) FROM Layercake.fact_paid_amount_no_event AS f WHERE f.paid_bad_debt_write_off_gbp IS NULL)
      + (SELECT COUNT(*) FROM Layercake.silv_paid_amount_no_event AS s WHERE s.paid_bad_debt_write_off_gbp IS NULL);
    EXEC tSQLt.AssertEquals 0, @null_bdwo;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-014 both no-event amounts are rounded per contact-year to 4 dp and all-null rows give 0]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37501, N'PR1', 2026, 'Bad Debt Write Off', 12.345678, 0),
           (37502, N'PR1', 2026, 'Fully Paid', 50.000000, 0),
           (37503, N'PR2', 2026, 'Bad Debt Write Off', NULL, 0),
           (37504, N'PR2', 2026, 'Fully Paid', NULL, 0),
           (37505, N'PR3', 2026, 'Bad Debt Write Off', 0.000050, 0),
           (37506, N'PR3', 2026, 'Fully Paid', 0.000040, 0),
           (37507, N'PR4', 2026, 'Bad Debt Write Off', -20.000000, 0),
           (37508, N'PR4', 2026, 'Fully Paid', 100.000000, 0);

    EXEC Layercake.usp_load_silv_paid_amount_no_event;
    EXEC Layercake.usp_load_fact_paid_amount_no_event;

    SELECT v.contact_no, v.campaign_year,
           CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.paid_bad_debt_write_off_gbp AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (N'PR1', 2026, 62.3457, 12.3457),
                 (N'PR2', 2026, 0.0000, 0.0000),
                 (N'PR3', 2026, 0.0001, 0.0001),
                 (N'PR4', 2026, 80.0000, -20.0000)) AS v(contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp);

    SELECT s.contact_no, s.campaign_year, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp
    INTO #ActualSilver
    FROM Layercake.silv_paid_amount_no_event AS s;

    SELECT f.contact_no, f.campaign_year, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp
    INTO #ActualGold
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualSilver';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-015 gold Bad Debt Write Off for 2026 is 120 within a paid amount of 830]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies];

    EXEC Layercake.usp_run_daily_load;

    DECLARE @gold_paid decimal(19,4) =
        CAST(ISNULL((SELECT SUM(e.paid_amount_gbp) FROM Layercake.fact_membership_events AS e WHERE e.amount_campaign_year = 2026), 0)
           + ISNULL((SELECT SUM(n.paid_amount_gbp) FROM Layercake.fact_paid_amount_no_event AS n WHERE n.campaign_year = 2026), 0)
             AS decimal(19,4));
    DECLARE @gold_bdwo decimal(19,4) =
        CAST(ISNULL((SELECT SUM(e.paid_bad_debt_write_off_gbp) FROM Layercake.fact_membership_events AS e WHERE e.amount_campaign_year = 2026), 0)
           + ISNULL((SELECT SUM(n.paid_bad_debt_write_off_gbp) FROM Layercake.fact_paid_amount_no_event AS n WHERE n.campaign_year = 2026), 0)
             AS decimal(19,4));
    DECLARE @without decimal(19,4) = @gold_paid - @gold_bdwo;
    DECLARE @pg2 decimal(19,4) =
        (SELECT n.paid_amount_gbp FROM Layercake.fact_paid_amount_no_event AS n WHERE n.contact_no = N'PG2' AND n.campaign_year = 2026);

    EXEC tSQLt.AssertEquals 830.0000, @gold_paid;
    EXEC tSQLt.AssertEquals 120.0000, @gold_bdwo;
    EXEC tSQLt.AssertEquals 710.0000, @without;
    EXEC tSQLt.AssertEquals 150.0000, @pg2;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-016 a status change to Bad Debt Write Off on a carried payment leaves the no-event fact unchanged and gold still 830]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies];

    EXEC Layercake.usp_run_daily_load;

    UPDATE Layercake.brnz_subs_payment SET payment_status = 'Bad Debt Write Off' WHERE rec_id = 37001;
    UPDATE Layercake.silv_event_amount SET paid_bad_debt_write_off_gbp = 400.0000 WHERE event_id = 3601;
    UPDATE Layercake.silv_membership_events SET paid_bad_debt_write_off_gbp = 400.0000 WHERE event_id = 3601;
    UPDATE Layercake.fact_membership_events SET paid_bad_debt_write_off_gbp = 400.0000 WHERE event_id = 3601;

    SELECT * INTO #GoldBefore FROM Layercake.fact_paid_amount_no_event;

    EXEC Layercake.usp_run_daily_load;

    EXEC tSQLt.AssertEqualsTable '#GoldBefore', 'Layercake.fact_paid_amount_no_event';

    DECLARE @gold_paid decimal(19,4) =
        CAST(ISNULL((SELECT SUM(e.paid_amount_gbp) FROM Layercake.fact_membership_events AS e WHERE e.amount_campaign_year = 2026), 0)
           + ISNULL((SELECT SUM(n.paid_amount_gbp) FROM Layercake.fact_paid_amount_no_event AS n WHERE n.campaign_year = 2026), 0)
             AS decimal(19,4));
    DECLARE @gold_bdwo decimal(19,4) =
        CAST(ISNULL((SELECT SUM(e.paid_bad_debt_write_off_gbp) FROM Layercake.fact_membership_events AS e WHERE e.amount_campaign_year = 2026), 0)
           + ISNULL((SELECT SUM(n.paid_bad_debt_write_off_gbp) FROM Layercake.fact_paid_amount_no_event AS n WHERE n.campaign_year = 2026), 0)
             AS decimal(19,4));
    EXEC tSQLt.AssertEquals 830.0000, @gold_paid;
    EXEC tSQLt.AssertEquals 520.0000, @gold_bdwo;

    DECLARE @run_id uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.layer, v.step_name, v.status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('silver', 'silv_paid_amount_no_event', 'Success', 0, 0, 0),
                 ('gold', 'fact_paid_amount_no_event', 'Success', 0, 0, 0),
                 ('gold', 'gold_paid_amount_check', 'Success', 0, 0, 0))
         AS v(layer, step_name, status, rows_inserted, rows_updated, rows_deleted);

    SELECT l.layer, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id
      AND l.step_name IN ('silv_paid_amount_no_event', 'fact_paid_amount_no_event', 'gold_paid_amount_check');

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-017 on S29 the daily run ends Success and the gold paid amount check logs Success with 0 0 0]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies];

    EXEC Layercake.usp_run_daily_load;

    DECLARE @run_id uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    DECLARE @failed int = (SELECT COUNT(*) FROM Layercake.etl_run_log AS l WHERE l.run_id = @run_id AND l.status <> 'Success');
    EXEC tSQLt.AssertEquals 0, @failed;

    SELECT v.layer, v.step_name, v.status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('run', 'usp_run_daily_load', 'Success', CAST(NULL AS int), CAST(NULL AS int), CAST(NULL AS int)),
                 ('gold', 'gold_paid_amount_check', 'Success', 0, 0, 0))
         AS v(layer, step_name, status, rows_inserted, rows_updated, rows_deleted);

    SELECT l.layer, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id
      AND l.step_name IN ('usp_run_daily_load', 'gold_paid_amount_check');

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-018 the check passes over a null-paid carrier soft-deleted and no-year rows and a net-zero year]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37601, N'PG1', 2026, 'Fully Paid', 400.000000, 0),
           (37602, N'PG2', 2026, 'Bad Debt Write Off', 120.000000, 0),
           (37603, N'PG2', 2026, 'Fully Paid', 30.000000, 0),
           (37604, N'PZ1', 2023, 'Fully Paid', 99.000000, 1),
           (37605, N'PG3', NULL, 'Fully Paid', 75.000000, 0),
           (37606, N'PZ2', 2024, 'Fully Paid', 10.000000, 0),
           (37607, N'PZ2', 2024, 'No Payment', -10.000000, 0);

    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_subtype, event_date, contact_no, campaign_year, campaign_quarter,
         amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3601, 'Renewal', 'Standard', '2025-10-20', N'PG1', 2026, 'Q1', 2026, 400.0000, 0.0000),
           (3610, 'Renewal', 'Standard', '2026-10-20', N'PG1', 2027, 'Q1', 2027, NULL, NULL),
           (3611, 'Lapse', 'Standard', '2026-02-01', N'PG1', 2026, 'Q2', NULL, NULL, NULL);

    INSERT INTO Layercake.fact_paid_amount_no_event
        (contact_no, campaign_year, payment_method_id, payer_type_id, concession_type_id, country_id, local_group_id,
         contact_country_id, grade_id, membership_status_id, paid_amount_gbp, paid_bad_debt_write_off_gbp, load_id)
    VALUES (N'PG2', 2026, 0, 0, 0, 0, 0, 0, 0, 0, 150.0000, 120.0000, 1),
           (N'PZ2', 2024, 0, 0, 0, 0, 0, 0, 0, 0, 0.0000, 0.0000, 1);

    SELECT * INTO #EventsBefore FROM Layercake.fact_membership_events;
    SELECT * INTO #NoEventBefore FROM Layercake.fact_paid_amount_no_event;

    EXEC Layercake.usp_check_gold_paid_amount @run_id = 'D0000000-0000-0000-0000-000000000018';

    SELECT v.layer, v.step_name, v.status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('gold', 'gold_paid_amount_check', 'Success', 0, 0, 0))
         AS v(layer, step_name, status, rows_inserted, rows_updated, rows_deleted);

    SELECT l.layer, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = 'D0000000-0000-0000-0000-000000000018';

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
    EXEC tSQLt.AssertEqualsTable '#EventsBefore', 'Layercake.fact_membership_events';
    EXEC tSQLt.AssertEqualsTable '#NoEventBefore', 'Layercake.fact_paid_amount_no_event';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD037.[test TC-037-019 a gold no-event row written as 79.99 fails the check naming 2026 fails the run and the next run recovers]
AS
BEGIN
    DECLARE @raised bit = 0;

    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies]
        @fact_events_cmd = N'IF OBJECT_ID(''tempdb..#standin'') IS NOT NULL UPDATE Layercake.silv_paid_amount_no_event SET paid_amount_gbp = 79.9900 WHERE contact_no = N''PG3'' AND campaign_year = 2026;';

    CREATE TABLE #standin (x int NULL);

    BEGIN TRY
        EXEC Layercake.usp_run_daily_load;
    END TRY
    BEGIN CATCH
        SET @raised = 1;
    END CATCH;
    IF @raised = 0
        EXEC tSQLt.Fail 'usp_run_daily_load did not raise an error when the gold paid amount differs from bronze';

    DECLARE @run1 uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.layer, v.step_name, v.status
    INTO #ExpectedLog
    FROM (VALUES ('run', 'usp_run_daily_load', 'Failed'),
                 ('run', 'usp_run_payment_segments', 'Failed'),
                 ('silver', 'silv_paid_amount_no_event', 'Success'),
                 ('gold', 'fact_paid_amount_no_event', 'Success'),
                 ('gold', 'gold_paid_amount_check', 'Failed')) AS v(layer, step_name, status);

    SELECT l.layer, l.step_name, l.status
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run1;

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';

    DECLARE @check_msg nvarchar(4000) =
        (SELECT l.error_message FROM Layercake.etl_run_log AS l WHERE l.run_id = @run1 AND l.step_name = 'gold_paid_amount_check');
    EXEC tSQLt.AssertLike N'%2026%', @check_msg;

    DECLARE @pg3_failed_run decimal(19,4) =
        (SELECT f.paid_amount_gbp FROM Layercake.fact_paid_amount_no_event AS f WHERE f.contact_no = N'PG3' AND f.campaign_year = 2026);
    EXEC tSQLt.AssertEquals 79.9900, @pg3_failed_run;

    DROP TABLE #standin;

    EXEC Layercake.usp_run_daily_load;

    DECLARE @run2_status varchar(10) =
        (SELECT TOP (1) l.status FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);
    EXEC tSQLt.AssertEqualsString 'Success', @run2_status;

    DECLARE @pg3_after decimal(19,4) =
        (SELECT f.paid_amount_gbp FROM Layercake.fact_paid_amount_no_event AS f WHERE f.contact_no = N'PG3' AND f.campaign_year = 2026);
    EXEC tSQLt.AssertEquals 80.0000, @pg3_after;
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD037.[test TC-037-020 a gold-only no-event year 2024 fails the check naming 2024 and fails the run]
AS
BEGIN
    DECLARE @raised bit = 0;

    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies]
        @fact_events_cmd = N'IF OBJECT_ID(''tempdb..#standin'') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM Layercake.silv_paid_amount_no_event WHERE contact_no = N''PG7'') INSERT INTO Layercake.silv_paid_amount_no_event (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, payment_method_id, payer_type_id, concession_type_id, country_id, local_group_id, contact_country_id, grade_id, membership_status_id, load_id) VALUES (N''PG7'', 2024, 15.0000, 0.0000, 0, 0, 0, 0, 0, 0, 0, 0, 1);';

    CREATE TABLE #standin (x int NULL);

    BEGIN TRY
        EXEC Layercake.usp_run_daily_load;
    END TRY
    BEGIN CATCH
        SET @raised = 1;
    END CATCH;
    IF @raised = 0
        EXEC tSQLt.Fail 'usp_run_daily_load did not raise an error for a Campaign Year held only in gold';

    DECLARE @run1 uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.layer, v.step_name, v.status
    INTO #ExpectedLog
    FROM (VALUES ('run', 'usp_run_daily_load', 'Failed'),
                 ('run', 'usp_run_payment_segments', 'Failed'),
                 ('silver', 'silv_paid_amount_no_event', 'Success'),
                 ('gold', 'fact_paid_amount_no_event', 'Success'),
                 ('gold', 'gold_paid_amount_check', 'Failed')) AS v(layer, step_name, status);

    SELECT l.layer, l.step_name, l.status
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run1;

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';

    DECLARE @check_msg nvarchar(4000) =
        (SELECT l.error_message FROM Layercake.etl_run_log AS l WHERE l.run_id = @run1 AND l.step_name = 'gold_paid_amount_check');
    EXEC tSQLt.AssertLike N'%2024%', @check_msg;

    DECLARE @pg7 decimal(19,4) =
        (SELECT f.paid_amount_gbp FROM Layercake.fact_paid_amount_no_event AS f WHERE f.contact_no = N'PG7' AND f.campaign_year = 2024);
    EXEC tSQLt.AssertEquals 15.0000, @pg7;

    DROP TABLE #standin;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-021 a source payment that arrives after the bronze load does not fail the check and lands on the next run]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];

    INSERT INTO Subs.vwSubsPayments
        ([Rec ID], [Contact No], [Campaign Year], [Trans Rec ID], [Offset Rec ID], [Payment Status], [Exch Adj.], [Settle Amount CUR], [Subs Paid GBP])
    VALUES (37001, N'PG1', 2026, 1, 1, 'Fully Paid', 0, 400.000000, 400.000000),
           (37002, N'PG2', 2026, 1, 1, 'Bad Debt Write Off', 0, 120.000000, 120.000000),
           (37003, N'PG2', 2026, 1, 1, 'Fully Paid', 0, 30.000000, 30.000000),
           (37004, N'PG3', 2026, 1, 1, 'Fully Paid', 0, 80.000000, 80.000000),
           (37005, N'PG4', 2026, 1, 1, 'Fully Paid', 0, 100.000000, 100.000000),
           (37006, N'PG4', 2026, 1, 1, 'No Payment', 0, -100.000000, -100.000000),
           (37007, N'PG5', 2026, 1, 1, 'Fully Paid', 0, 50.000000, 50.000000),
           (37008, N'PG5', 2026, 1, 1, 'No Payment', 0, -50.000000, -50.000000),
           (37009, N'PG6', 2025, 1, 1, 'Fully Paid', 0, 30.000000, 30.000000),
           (37010, N'PG6', 2026, 1, 1, 'Fully Paid', 0, 200.000000, 200.000000),
           (37011, N'PG3', NULL, 1, 1, 'Fully Paid', 0, 75.000000, 75.000000);

    EXEC test_MOD037.[Arrange run spies]
        @real_bronze_payment = 1,
        @event_amount_cmd = N'IF NOT EXISTS (SELECT 1 FROM Subs.vwSubsPayments WHERE [Rec ID] = 37020) INSERT INTO Subs.vwSubsPayments ([Rec ID], [Contact No], [Campaign Year], [Trans Rec ID], [Offset Rec ID], [Payment Status], [Exch Adj.], [Settle Amount CUR], [Subs Paid GBP]) VALUES (37020, N''PG3'', 2026, 1, 1, ''Fully Paid'', 0, 60.000000, 60.000000);';

    EXEC Layercake.usp_run_daily_load;

    DECLARE @run1_status varchar(10) =
        (SELECT TOP (1) l.status FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);
    EXEC tSQLt.AssertEqualsString 'Success', @run1_status;
    DECLARE @pg3_run1 decimal(19,4) =
        (SELECT f.paid_amount_gbp FROM Layercake.fact_paid_amount_no_event AS f WHERE f.contact_no = N'PG3' AND f.campaign_year = 2026);
    EXEC tSQLt.AssertEquals 80.0000, @pg3_run1;
    DECLARE @late_in_bronze int = (SELECT COUNT(*) FROM Layercake.brnz_subs_payment AS p WHERE p.rec_id = 37020);
    EXEC tSQLt.AssertEquals 0, @late_in_bronze;

    EXEC Layercake.usp_run_daily_load;

    DECLARE @run2_status varchar(10) =
        (SELECT TOP (1) l.status FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);
    EXEC tSQLt.AssertEqualsString 'Success', @run2_status;
    DECLARE @pg3_run2 decimal(19,4) =
        (SELECT f.paid_amount_gbp FROM Layercake.fact_paid_amount_no_event AS f WHERE f.contact_no = N'PG3' AND f.campaign_year = 2026);
    EXEC tSQLt.AssertEquals 140.0000, @pg3_run2;

    DECLARE @gold_2026 decimal(19,4) =
        CAST(ISNULL((SELECT SUM(e.paid_amount_gbp) FROM Layercake.fact_membership_events AS e WHERE e.amount_campaign_year = 2026), 0)
           + ISNULL((SELECT SUM(n.paid_amount_gbp) FROM Layercake.fact_paid_amount_no_event AS n WHERE n.campaign_year = 2026), 0)
             AS decimal(19,4));
    EXEC tSQLt.AssertEquals 890.0000, @gold_2026;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-022 sub-4dp payments are rounded per contact-year and the check compares 0.0002 with 0.0002]
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37701, N'PH1', 2026, 'Fully Paid', 0.000050, 0),
           (37702, N'PH2', 2026, 'Fully Paid', 0.000050, 0);

    EXEC test_MOD037.[Arrange run spies];

    EXEC Layercake.usp_run_daily_load;

    SELECT v.contact_no, v.campaign_year, CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp
    INTO #Expected
    FROM (VALUES (N'PH1', 2026, 0.0001),
                 (N'PH2', 2026, 0.0001)) AS v(contact_no, campaign_year, paid_amount_gbp);

    SELECT f.contact_no, f.campaign_year, f.paid_amount_gbp
    INTO #Actual
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    DECLARE @gold_2026 decimal(19,4) =
        CAST(ISNULL((SELECT SUM(n.paid_amount_gbp) FROM Layercake.fact_paid_amount_no_event AS n WHERE n.campaign_year = 2026), 0) AS decimal(19,4));
    EXEC tSQLt.AssertEquals 0.0002, @gold_2026;

    DECLARE @run_id uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.step_name, v.status
    INTO #ExpectedLog
    FROM (VALUES ('usp_run_daily_load', 'Success'), ('gold_paid_amount_check', 'Success')) AS v(step_name, status);

    SELECT l.step_name, l.status
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id AND l.step_name IN ('usp_run_daily_load', 'gold_paid_amount_check');

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD037.[test TC-037-023 a failed check holds back the daily count and the gold daily fact until the next successful run]
AS
BEGIN
    DECLARE @raised bit = 0;

    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies]
        @fact_events_cmd = N'IF OBJECT_ID(''tempdb..#standin'') IS NOT NULL UPDATE Layercake.silv_paid_amount_no_event SET paid_amount_gbp = 79.9900 WHERE contact_no = N''PG3'' AND campaign_year = 2026;';

    CREATE TABLE #standin (x int NULL);

    BEGIN TRY
        EXEC Layercake.usp_run_daily_load;
    END TRY
    BEGIN CATCH
        SET @raised = 1;
    END CATCH;
    IF @raised = 0
        EXEC tSQLt.Fail 'usp_run_daily_load did not raise an error when the gold paid amount check failed';

    DECLARE @run1 uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);
    DECLARE @held_back int =
        (SELECT COUNT(*) FROM Layercake.etl_run_log AS l
         WHERE l.run_id = @run1 AND l.step_name IN ('daily_count_stub', 'daily_fact_stub'));
    EXEC tSQLt.AssertEquals 0, @held_back;

    DROP TABLE #standin;

    EXEC Layercake.usp_run_daily_load;

    DECLARE @run2 uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.step_name, v.status
    INTO #ExpectedLog
    FROM (VALUES ('daily_count_stub', 'Success'), ('daily_fact_stub', 'Success')) AS v(step_name, status);

    SELECT l.step_name, l.status
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.step_name IN ('daily_count_stub', 'daily_fact_stub');

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';

    DECLARE @in_run2 int =
        (SELECT COUNT(*) FROM Layercake.etl_run_log AS l
         WHERE l.run_id = @run2 AND l.step_name IN ('daily_count_stub', 'daily_fact_stub'));
    EXEC tSQLt.AssertEquals 2, @in_run2;
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD037.[test TC-037-024 the check called directly names every differing year raises and writes no data]
AS
BEGIN
    DECLARE @raised bit = 0;

    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37801, N'PG1', 2026, 'Fully Paid', 400.000000, 0),
           (37802, N'PG2', 2026, 'Bad Debt Write Off', 120.000000, 0),
           (37803, N'PG2', 2026, 'Fully Paid', 30.000000, 0),
           (37804, N'PG6', 2025, 'Fully Paid', 30.000000, 0);

    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_subtype, event_date, contact_no, campaign_year, campaign_quarter,
         amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
    VALUES (3601, 'Renewal', 'Standard', '2025-10-20', N'PG1', 2026, 'Q1', 2026, 400.0000, 0.0000),
           (3620, 'Renewal', 'Standard', '2022-10-20', N'PG9', 2023, 'Q1', 2023, 5.0000, 0.0000);

    INSERT INTO Layercake.fact_paid_amount_no_event
        (contact_no, campaign_year, payment_method_id, payer_type_id, concession_type_id, country_id, local_group_id,
         contact_country_id, grade_id, membership_status_id, paid_amount_gbp, paid_bad_debt_write_off_gbp, load_id)
    VALUES (N'PG2', 2026, 0, 0, 0, 0, 0, 0, 0, 0, 140.0000, 120.0000, 1),
           (N'PG6', 2025, 0, 0, 0, 0, 0, 0, 0, 0, 30.0000, 0.0000, 1);

    SELECT * INTO #EventsBefore FROM Layercake.fact_membership_events;
    SELECT * INTO #NoEventBefore FROM Layercake.fact_paid_amount_no_event;

    BEGIN TRY
        EXEC Layercake.usp_check_gold_paid_amount @run_id = 'D0000000-0000-0000-0000-000000000024';
    END TRY
    BEGIN CATCH
        SET @raised = 1;
    END CATCH;
    IF @raised = 0
        EXEC tSQLt.Fail 'usp_check_gold_paid_amount did not raise an error for differing years';

    SELECT v.layer, v.step_name, v.status
    INTO #ExpectedLog
    FROM (VALUES ('gold', 'gold_paid_amount_check', 'Failed')) AS v(layer, step_name, status);

    SELECT l.layer, l.step_name, l.status
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = 'D0000000-0000-0000-0000-000000000024';

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';

    DECLARE @msg nvarchar(4000) =
        (SELECT l.error_message FROM Layercake.etl_run_log AS l WHERE l.run_id = 'D0000000-0000-0000-0000-000000000024');
    EXEC tSQLt.AssertLike N'%2023%', @msg;
    EXEC tSQLt.AssertLike N'%2026%', @msg;

    EXEC tSQLt.AssertEqualsTable '#EventsBefore', 'Layercake.fact_membership_events';
    EXEC tSQLt.AssertEqualsTable '#NoEventBefore', 'Layercake.fact_paid_amount_no_event';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD037.[test TC-037-025 a Campaign Year with no config row fails the silver load logs Failed naming the year and changes nothing]
AS
BEGIN
    DECLARE @raised bit = 0;

    EXEC test_MOD037.[Arrange S29];

    EXEC Layercake.usp_load_silv_paid_amount_no_event @run_id = 'D0000000-0000-0000-0000-000000000251';

    SELECT * INTO #SilverBefore FROM Layercake.silv_paid_amount_no_event;

    INSERT INTO Layercake.brnz_subs_payment (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _is_deleted)
    VALUES (37901, N'PG3', 2030, 'Fully Paid', 10.000000, 0);
    UPDATE Layercake.brnz_subs_payment SET subs_paid_gbp = 75.000000 WHERE rec_id = 37007;

    BEGIN TRY
        EXEC Layercake.usp_load_silv_paid_amount_no_event @run_id = 'D0000000-0000-0000-0000-000000000252';
    END TRY
    BEGIN CATCH
        SET @raised = 1;
    END CATCH;
    IF @raised = 0
        EXEC tSQLt.Fail 'usp_load_silv_paid_amount_no_event did not raise an error for a Campaign Year with no config row';

    EXEC tSQLt.AssertEqualsTable '#SilverBefore', 'Layercake.silv_paid_amount_no_event';

    SELECT v.layer, v.step_name, v.status
    INTO #ExpectedLog
    FROM (VALUES ('silver', 'silv_paid_amount_no_event', 'Failed')) AS v(layer, step_name, status);

    SELECT l.layer, l.step_name, l.status
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = 'D0000000-0000-0000-0000-000000000252';

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';

    DECLARE @msg nvarchar(4000) =
        (SELECT l.error_message FROM Layercake.etl_run_log AS l WHERE l.run_id = 'D0000000-0000-0000-0000-000000000252');
    EXEC tSQLt.AssertLike N'%2030%', @msg;
END;
GO

CREATE PROCEDURE test_MOD037.[test TC-037-026 in one run the no-event load sees the new carrier and the check runs after the gold loads]
AS
BEGIN
    EXEC test_MOD037.[Arrange S29];
    EXEC test_MOD037.[Arrange run spies]
        @event_amount_cmd = N'IF NOT EXISTS (SELECT 1 FROM Layercake.silv_event_amount WHERE event_id = 3607) INSERT INTO Layercake.silv_event_amount (event_nk, event_id, contact_no, event_type, event_date, amount_campaign_year, amount_status, load_id, paid_amount_gbp, paid_bad_debt_write_off_gbp) VALUES (N''RN:PG3:2026'', 3607, N''PG3'', ''Renewal'', ''2025-11-10'', 2026, ''No invoice'', 1, 80.0000, 0.0000);',
        @fact_events_cmd = N'IF NOT EXISTS (SELECT 1 FROM Layercake.fact_membership_events WHERE event_id = 3607) INSERT INTO Layercake.fact_membership_events (event_id, event_type, event_subtype, event_date, contact_no, campaign_year, campaign_quarter, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp) VALUES (3607, ''Renewal'', ''Standard'', ''2025-11-10'', N''PG3'', 2026, ''Q1'', 2026, 80.0000, 0.0000);';

    EXEC Layercake.usp_run_daily_load;

    SELECT v.contact_no, v.campaign_year, CAST(v.paid_amount_gbp AS decimal(19,4)) AS paid_amount_gbp
    INTO #Expected
    FROM (VALUES (N'PG2', 2026, 150.0000),
                 (N'PG5', 2026, 0.0000),
                 (N'PG6', 2025, 30.0000)) AS v(contact_no, campaign_year, paid_amount_gbp);

    SELECT f.contact_no, f.campaign_year, f.paid_amount_gbp
    INTO #Actual
    FROM Layercake.fact_paid_amount_no_event AS f;

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';

    DECLARE @run_id uniqueidentifier =
        (SELECT TOP (1) l.run_id FROM Layercake.etl_run_log AS l WHERE l.step_name = 'usp_run_daily_load' ORDER BY l.log_id DESC);

    SELECT v.step_name, v.status
    INTO #ExpectedLog
    FROM (VALUES ('usp_run_daily_load', 'Success'), ('gold_paid_amount_check', 'Success')) AS v(step_name, status);

    SELECT l.step_name, l.status
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id AND l.step_name IN ('usp_run_daily_load', 'gold_paid_amount_check');

    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog';
END;
GO
