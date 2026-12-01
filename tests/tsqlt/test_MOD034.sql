EXEC tSQLt.NewTestClass 'test_MOD034';
GO
CREATE PROCEDURE test_MOD034.[SetUp]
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
CREATE PROCEDURE test_MOD034.[Add event]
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

    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_subtype, event_date, date_id, contact_no, grade_id, assessment_route_id,
         rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id, campaign_year, campaign_quarter,
         payment_method_id, payment_method_carried, payer_type_id, payer_type_carried, concession_type_id,
         concession_type_carried, local_group_id, contact_country_id)
    VALUES (@event_id, @event_type, 'Standard', @event_date, 0, @contact_no, 2, 0,
            0, 0, 0, 0, 1, @campaign_year, 'Q1',
            0, 0, 0, 0, 0,
            0, 0, 0);
END;
GO
CREATE PROCEDURE test_MOD034.[Add status]
    @contact_no    nvarchar(200),
    @campaign_year int,
    @position      varchar(18),
    @amount        numeric(38,6)
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_status
        ([Contact No.], [Campaign Year], [Member Invoice Position], inv_total_amount, _loaded_at, _updated_at, _is_deleted)
    VALUES (@contact_no, @campaign_year, @position, @amount, '2026-11-01', '2026-11-01', 0);
END;
GO
CREATE PROCEDURE test_MOD034.[Add payment]
    @rec_id         bigint,
    @contact_no     nvarchar(20),
    @campaign_year  int,
    @amount         numeric(38,6),
    @payment_status varchar(36) = 'Fully Paid',
    @trans_date_adj date = NULL,
    @is_deleted     bit = 0
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp,
         _loaded_at, _updated_at, _is_deleted, _deleted_at)
    VALUES (@rec_id, @contact_no, @campaign_year, @trans_date_adj, @trans_date_adj, CONCAT(N'INV', @rec_id),
            @payment_status, @amount, '2026-11-01', '2026-11-01', @is_deleted,
            CASE WHEN @is_deleted = 1 THEN CAST('2026-11-02' AS datetime2(3)) END);
END;
GO
CREATE PROCEDURE test_MOD034.[Run loads]
AS
BEGIN
    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;
END;
GO
-- paid_amount_gbp is added by this module, so it is read through dynamic SQL; the suite then compiles before the build.
-- Returns one event's paid and invoiced amounts from silver ('silver') or gold ('gold').
CREATE PROCEDURE test_MOD034.[Get event amounts]
    @layer    varchar(10),
    @event_id int,
    @paid     decimal(19,4) OUTPUT,
    @invoiced decimal(19,4) OUTPUT
AS
BEGIN
    DECLARE @sql nvarchar(max) =
        CASE @layer
            WHEN 'silver' THEN N'SELECT @p = e.paid_amount_gbp, @i = e.invoiced_subtotal_gbp FROM Layercake.silv_membership_events AS e WHERE e.event_id = @id;'
            ELSE N'SELECT @p = f.paid_amount_gbp, @i = f.invoiced_subtotal_gbp FROM Layercake.fact_membership_events AS f WHERE f.event_id = @id;'
        END;
    EXEC sys.sp_executesql @sql, N'@id int, @p decimal(19,4) OUTPUT, @i decimal(19,4) OUTPUT',
         @id = @event_id, @p = @paid OUTPUT, @i = @invoiced OUTPUT;
END;
GO
-- Compares #Expected (event_id, event_nk, paid_amount_gbp, invoiced_subtotal_gbp, subs_amount_gbp, amount_status)
-- with every row of silv_membership_events and, by event_id, of fact_membership_events.
CREATE PROCEDURE test_MOD034.[Assert events]
AS
BEGIN
    CREATE TABLE #ActualSilver
    (
        event_id              int           NULL,
        event_nk              nvarchar(220) COLLATE DATABASE_DEFAULT NULL,
        paid_amount_gbp       decimal(19,4) NULL,
        invoiced_subtotal_gbp decimal(19,4) NULL,
        subs_amount_gbp       decimal(19,4) NULL,
        amount_status         varchar(30)   COLLATE DATABASE_DEFAULT NULL
    );
    EXEC sys.sp_executesql N'INSERT INTO #ActualSilver (event_id, event_nk, paid_amount_gbp, invoiced_subtotal_gbp, subs_amount_gbp, amount_status)
        SELECT e.event_id, e.event_nk, e.paid_amount_gbp, e.invoiced_subtotal_gbp, e.subs_amount_gbp, e.amount_status
        FROM Layercake.silv_membership_events AS e;';

    SELECT x.event_id, x.event_nk, x.paid_amount_gbp, x.invoiced_subtotal_gbp, x.subs_amount_gbp, x.amount_status
    INTO #ExpectedSilver
    FROM #Expected AS x;

    EXEC tSQLt.AssertEqualsTable '#ExpectedSilver', '#ActualSilver', @Message = N'silv_membership_events';

    CREATE TABLE #ActualGold
    (
        event_id              int           NULL,
        paid_amount_gbp       decimal(19,4) NULL,
        invoiced_subtotal_gbp decimal(19,4) NULL,
        subs_amount_gbp       decimal(19,4) NULL,
        amount_status         varchar(30)   COLLATE DATABASE_DEFAULT NULL
    );
    EXEC sys.sp_executesql N'INSERT INTO #ActualGold (event_id, paid_amount_gbp, invoiced_subtotal_gbp, subs_amount_gbp, amount_status)
        SELECT f.event_id, f.paid_amount_gbp, f.invoiced_subtotal_gbp, f.subs_amount_gbp, f.amount_status
        FROM Layercake.fact_membership_events AS f;';

    SELECT x.event_id, x.paid_amount_gbp, x.invoiced_subtotal_gbp, x.subs_amount_gbp, x.amount_status
    INTO #ExpectedGold
    FROM #Expected AS x;

    EXEC tSQLt.AssertEqualsTable '#ExpectedGold', '#ActualGold', @Message = N'fact_membership_events';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-001 PA1 Renewal carries paid 450 beside invoiced 450 in silver and gold]
AS
BEGIN
    EXEC test_MOD034.[Add event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;
    EXEC test_MOD034.[Add status] N'PA1', 2025, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add payment] 8101, N'PA1', 2025, 300.00;
    EXEC test_MOD034.[Add payment] 8102, N'PA1', 2025, 150.00;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (101, N'RN:PA1:2025', 450.0000, 450.0000, 'Invoiced')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];

    CREATE TABLE #ActualAmount (event_nk nvarchar(220) COLLATE DATABASE_DEFAULT NULL, paid_amount_gbp decimal(19,4) NULL);
    EXEC sys.sp_executesql N'INSERT INTO #ActualAmount (event_nk, paid_amount_gbp)
        SELECT a.event_nk, a.paid_amount_gbp FROM Layercake.silv_event_amount AS a;';
    SELECT CAST(N'RN:PA1:2025' AS nvarchar(220)) AS event_nk, CAST(450.0000 AS decimal(19,4)) AS paid_amount_gbp
    INTO #ExpectedAmount;
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmount', '#ActualAmount', @Message = N'silv_event_amount';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-002 PA2 partially paid Renewal carries paid 200 and keeps invoiced 450]
AS
BEGIN
    EXEC test_MOD034.[Add event] 201, N'RN:PA2:2025', 'Renewal', '2024-10-20', N'PA2', 2025;
    EXEC test_MOD034.[Add status] N'PA2', 2025, 'Partially Paid', 450.00;
    EXEC test_MOD034.[Add payment] 8201, N'PA2', 2025, 200.00, 'Partially Paid';

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (201, N'RN:PA2:2025', 200.0000, 450.0000, 'Invoiced')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-003 PA3 Readmission carries paid 900 and the earlier Renewal is null and counted on another event]
AS
BEGIN
    EXEC test_MOD034.[Add event] 301, N'RN:PA3:2025', 'Renewal', '2024-11-05', N'PA3', 2025;
    EXEC test_MOD034.[Add event] 302, N'RA:PA3:2025', 'Readmission', '2025-03-10', N'PA3', 2025;
    EXEC test_MOD034.[Add status] N'PA3', 2025, 'Fully Paid', 900.00;
    EXEC test_MOD034.[Add payment] 8301, N'PA3', 2025, 500.00;
    EXEC test_MOD034.[Add payment] 8302, N'PA3', 2025, 400.00;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (301, N'RN:PA3:2025', NULL,     NULL,     'Counted on another event'),
                 (302, N'RA:PA3:2025', 900.0000, 900.0000, 'Invoiced')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-004 PA4 with no status row has paid 450 on the Readmission and both events stay No invoice]
AS
BEGIN
    EXEC test_MOD034.[Add event] 401, N'RN:PA4:2025', 'Renewal', '2024-11-05', N'PA4', 2025;
    EXEC test_MOD034.[Add event] 402, N'RA:PA4:2025', 'Readmission', '2025-03-10', N'PA4', 2025;
    EXEC test_MOD034.[Add payment] 8401, N'PA4', 2025, 450.00;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (401, N'RN:PA4:2025', NULL,     NULL, 'No invoice'),
                 (402, N'RA:PA4:2025', 450.0000, NULL, 'No invoice')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-005 PA17 with a null Inv Total Amount has paid 120 null invoiced and No invoice]
AS
BEGIN
    EXEC test_MOD034.[Add event] 1701, N'RN:PA17:2025', 'Renewal', '2024-10-12', N'PA17', 2025;
    EXEC test_MOD034.[Add status] N'PA17', 2025, 'Fully Paid', NULL;
    EXEC test_MOD034.[Add payment] 8171, N'PA17', 2025, 120.00;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (1701, N'RN:PA17:2025', 120.0000, NULL, 'No invoice')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-006 a Join takes the paid amount of its first paid position year not its own year]
AS
BEGIN
    EXEC test_MOD034.[Add event] 501, N'JN:PA5', 'Join', '2024-06-15', N'PA5', 2024;
    INSERT INTO Layercake.silv_payment_events (contact_no, campaign_year, payment_date, renewal_date_adj, invoice_position)
    VALUES (N'PA5', 2025, '2024-10-10', '2024-10-10', N'Fully Paid');
    EXEC test_MOD034.[Add status] N'PA5', 2025, 'Fully Paid', 200.00;
    EXEC test_MOD034.[Add payment] 8501, N'PA5', 2024, 30.00;
    EXEC test_MOD034.[Add payment] 8502, N'PA5', 2025, 200.00;

    -- A Join with no paid position keeps its own Campaign Year (Q-029).
    EXEC test_MOD034.[Add event] 511, N'JN:PA5B', 'Join', '2025-02-01', N'PA5B', 2025;
    EXEC test_MOD034.[Add payment] 8511, N'PA5B', 2025, 60.00;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (501, N'JN:PA5',  200.0000, 200.0000, 'Invoiced'),
                 (511, N'JN:PA5B', 60.0000,  NULL,     'No invoice')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];

    CREATE TABLE #ActualAmount
    (
        event_nk             nvarchar(220) COLLATE DATABASE_DEFAULT NULL,
        amount_campaign_year int           NULL,
        paid_amount_gbp      decimal(19,4) NULL
    );
    EXEC sys.sp_executesql N'INSERT INTO #ActualAmount (event_nk, amount_campaign_year, paid_amount_gbp)
        SELECT a.event_nk, a.amount_campaign_year, a.paid_amount_gbp FROM Layercake.silv_event_amount AS a;';
    SELECT CAST(v.event_nk AS nvarchar(220)) AS event_nk, v.amount_campaign_year, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp
    INTO #ExpectedAmount
    FROM (VALUES (N'JN:PA5', 2025, 200.0000), (N'JN:PA5B', 2025, 60.0000)) AS v(event_nk, amount_campaign_year, paid);
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmount', '#ActualAmount', @Message = N'silv_event_amount';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-007 Change and Lapse events have null paid_amount_gbp although their contact-year has payments]
AS
BEGIN
    EXEC test_MOD034.[Add event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;
    EXEC test_MOD034.[Add event] 102, N'LA:PA1:2025', 'Lapse', '2025-06-30', N'PA1', 2025;
    EXEC test_MOD034.[Add event] 201, N'RN:PA2:2025', 'Renewal', '2024-10-20', N'PA2', 2025;
    EXEC test_MOD034.[Add event] 202, N'CH:PA2:2025', 'Change', '2025-02-01', N'PA2', 2025;
    EXEC test_MOD034.[Add status] N'PA1', 2025, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add status] N'PA2', 2025, 'Partially Paid', 450.00;
    EXEC test_MOD034.[Add payment] 8101, N'PA1', 2025, 300.00;
    EXEC test_MOD034.[Add payment] 8102, N'PA1', 2025, 150.00;
    EXEC test_MOD034.[Add payment] 8201, N'PA2', 2025, 200.00, 'Partially Paid';

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (101, N'RN:PA1:2025', 450.0000, 450.0000, 'Invoiced'),
                 (102, N'LA:PA1:2025', NULL,     NULL,     NULL),
                 (201, N'RN:PA2:2025', 200.0000, 450.0000, 'Invoiced'),
                 (202, N'CH:PA2:2025', NULL,     NULL,     NULL)) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];

    DECLARE @silver_count int, @gold_count int;
    EXEC sys.sp_executesql N'SELECT @n = COUNT(*) FROM Layercake.silv_membership_events AS e
        WHERE e.event_type IN (''Change'', ''Lapse'') AND e.paid_amount_gbp IS NOT NULL;',
         N'@n int OUTPUT', @n = @silver_count OUTPUT;
    EXEC sys.sp_executesql N'SELECT @n = COUNT(*) FROM Layercake.fact_membership_events AS f
        WHERE f.event_type IN (''Change'', ''Lapse'') AND f.paid_amount_gbp IS NOT NULL;',
         N'@n int OUTPUT', @n = @gold_count OUTPUT;
    EXEC tSQLt.AssertEquals 0, @silver_count, @Message = N'Change or Lapse with a paid amount in silver';
    EXEC tSQLt.AssertEquals 0, @gold_count, @Message = N'Change or Lapse with a paid amount in gold';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-008 refunds reversals fully credited and bad debt rows are summed as the source gives them]
AS
BEGIN
    EXEC test_MOD034.[Add event] 601, N'RN:PA6:2025', 'Renewal', '2024-10-21', N'PA6', 2025;
    EXEC test_MOD034.[Add status] N'PA6', 2025, 'Fully Paid', 400.00;
    EXEC test_MOD034.[Add payment] 8601, N'PA6', 2025, 450.00;
    EXEC test_MOD034.[Add payment] 8602, N'PA6', 2025, -450.00;
    EXEC test_MOD034.[Add payment] 8603, N'PA6', 2025, 400.00;

    EXEC test_MOD034.[Add event] 701, N'RN:PA7:2025', 'Renewal', '2024-10-22', N'PA7', 2025;
    EXEC test_MOD034.[Add status] N'PA7', 2025, 'Fully Paid', 100.00;
    EXEC test_MOD034.[Add payment] 8701, N'PA7', 2025, 100.00;
    EXEC test_MOD034.[Add payment] 8702, N'PA7', 2025, -150.00;

    EXEC test_MOD034.[Add event] 801, N'RN:PA8:2025', 'Renewal', '2024-10-23', N'PA8', 2025;
    EXEC test_MOD034.[Add status] N'PA8', 2025, 'Fully Paid', 420.00;
    EXEC test_MOD034.[Add payment] 8801, N'PA8', 2025, 0.00, 'Fully Credited';
    EXEC test_MOD034.[Add payment] 8802, N'PA8', 2025, 420.00;

    EXEC test_MOD034.[Add event] 901, N'RN:PA9:2025', 'Renewal', '2024-10-24', N'PA9', 2025;
    EXEC test_MOD034.[Add status] N'PA9', 2025, 'Bad Debt Write Off', 100.00;
    EXEC test_MOD034.[Add payment] 8901, N'PA9', 2025, 60.00, 'Bad Debt Write Off';
    EXEC test_MOD034.[Add payment] 8902, N'PA9', 2025, 20.00, 'Bad Debt Write Off';

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (601, N'RN:PA6:2025', 400.0000, 400.0000, 'Invoiced'),
                 (701, N'RN:PA7:2025', -50.0000, 100.0000, 'Invoiced'),
                 (801, N'RN:PA8:2025', 420.0000, 420.0000, 'Invoiced'),
                 (901, N'RN:PA9:2025', 80.0000,  100.0000, 'Invoiced')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-009 the contact-year view sums live rows at full precision and leaves out deleted rows and null years]
AS
BEGIN
    EXEC test_MOD034.[Add payment] 9001, N'V1', 2025, 123.456789;
    EXEC test_MOD034.[Add payment] 9002, N'V2', 2025, 300.00;
    EXEC test_MOD034.[Add payment] 9003, N'V2', 2025, 150.00, @is_deleted = 1;
    EXEC test_MOD034.[Add payment] 9004, N'V3', 2025, NULL;
    EXEC test_MOD034.[Add payment] 9005, N'V3', 2025, NULL;
    EXEC test_MOD034.[Add payment] 9006, N'V3', 2024, NULL;
    EXEC test_MOD034.[Add payment] 9007, N'V3', 2024, 25.00;
    EXEC test_MOD034.[Add payment] 9008, N'V4', NULL, 75.00;
    EXEC test_MOD034.[Add payment] 9009, N'V5', 2025, 40.00, @is_deleted = 1;

    SELECT p.contact_no, p.campaign_year, p.paid_amount_gbp
    INTO #Actual
    FROM Layercake.vw_silv_contact_year_paid_amount AS p;

    SELECT CAST(v.contact_no AS nvarchar(20)) AS contact_no, v.campaign_year, CAST(v.paid AS decimal(38,6)) AS paid_amount_gbp
    INTO #Expected
    FROM (VALUES (N'V1', 2025, 123.456789),
                 (N'V2', 2025, 300.000000),
                 (N'V3', 2025, 0.000000),
                 (N'V3', 2024, 25.000000)) AS v(contact_no, campaign_year, paid);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-010 the event paid amount is rounded to 4 dp and ignores soft-deleted payment rows]
AS
BEGIN
    EXEC test_MOD034.[Add event] 1801, N'RN:PA18:2025', 'Renewal', '2024-10-30', N'PA18', 2025;
    EXEC test_MOD034.[Add status] N'PA18', 2025, 'Fully Paid', 123.46;
    EXEC test_MOD034.[Add payment] 8181, N'PA18', 2025, 123.456789;

    EXEC test_MOD034.[Add event] 1901, N'RN:PA19:2025', 'Renewal', '2024-11-02', N'PA19', 2025;
    EXEC test_MOD034.[Add status] N'PA19', 2025, 'Fully Paid', 300.00;
    EXEC test_MOD034.[Add payment] 8191, N'PA19', 2025, 300.00;
    EXEC test_MOD034.[Add payment] 8192, N'PA19', 2025, 150.00, @is_deleted = 1;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (1801, N'RN:PA18:2025', 123.4568, 123.4600, 'Invoiced'),
                 (1901, N'RN:PA19:2025', 300.0000, 300.0000, 'Invoiced')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-011 no payment row gives null rows netting to zero give 0 and a 2021 Renewal stays null]
AS
BEGIN
    EXEC test_MOD034.[Add event] 1001, N'RN:PA10:2025', 'Renewal', '2024-10-16', N'PA10', 2025;
    EXEC test_MOD034.[Add status] N'PA10', 2025, 'Fully Paid', 450.00;

    EXEC test_MOD034.[Add event] 1101, N'RN:PA11:2025', 'Renewal', '2024-10-17', N'PA11', 2025;
    EXEC test_MOD034.[Add status] N'PA11', 2025, 'Fully Paid', 100.00;
    EXEC test_MOD034.[Add payment] 8111, N'PA11', 2025, 100.00;
    EXEC test_MOD034.[Add payment] 8112, N'PA11', 2025, -100.00;

    EXEC test_MOD034.[Add event] 1201, N'RN:PA12:2021', 'Renewal', '2020-10-19', N'PA12', 2021;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (1001, N'RN:PA10:2025', NULL,   450.0000, 'Invoiced'),
                 (1101, N'RN:PA11:2025', 0.0000, 100.0000, 'Invoiced'),
                 (1201, N'RN:PA12:2021', NULL,   NULL,     'Before invoice data')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-012 a payment dated after the load date still counts in the 2027 paid amount]
AS
BEGIN
    EXEC test_MOD034.[Add event] 1301, N'RN:PA13:2027', 'Renewal', '2026-10-20', N'PA13', 2027;
    EXEC test_MOD034.[Add status] N'PA13', 2027, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add payment] 8131, N'PA13', 2027, 300.00, 'Fully Paid', '2026-10-20';
    EXEC test_MOD034.[Add payment] 8132, N'PA13', 2027, 150.00, 'Fully Paid', '2099-09-30';

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (1301, N'RN:PA13:2027', 450.0000, 450.0000, 'Invoiced')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-013 a later payment restates the same event in place on the next load]
AS
BEGIN
    EXEC test_MOD034.[Add event] 1301, N'RN:PA13:2027', 'Renewal', '2026-10-20', N'PA13', 2027;
    EXEC test_MOD034.[Add status] N'PA13', 2027, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add payment] 8131, N'PA13', 2027, 300.00, 'Fully Paid', '2026-10-20';
    EXEC test_MOD034.[Add payment] 8132, N'PA13', 2027, 150.00, 'Fully Paid', '2099-09-30';

    EXEC test_MOD034.[Run loads];

    DECLARE @first_run_last_log bigint;
    SELECT @first_run_last_log = MAX(l.log_id) FROM Layercake.etl_run_log AS l;

    EXEC test_MOD034.[Add payment] 8133, N'PA13', 2027, 50.00, 'Fully Paid', '2026-11-15';

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (1301, N'RN:PA13:2027', 500.0000, 450.0000, 'Invoiced')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];

    CREATE TABLE #ActualAmount
    (
        event_nk        nvarchar(220) COLLATE DATABASE_DEFAULT NULL,
        event_id        int           NULL,
        paid_amount_gbp decimal(19,4) NULL
    );
    EXEC sys.sp_executesql N'INSERT INTO #ActualAmount (event_nk, event_id, paid_amount_gbp)
        SELECT a.event_nk, a.event_id, a.paid_amount_gbp FROM Layercake.silv_event_amount AS a;';
    SELECT CAST(N'RN:PA13:2027' AS nvarchar(220)) AS event_nk, 1301 AS event_id, CAST(500.0000 AS decimal(19,4)) AS paid_amount_gbp
    INTO #ExpectedAmount;
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmount', '#ActualAmount', @Message = N'silv_event_amount';

    SELECT l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.log_id > @first_run_last_log;

    SELECT CAST(v.status AS varchar(10)) AS status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0, 1, 0), ('Success', 0, 1, 0), ('Success', 0, 1, 0))
         AS v(status, rows_inserted, rows_updated, rows_deleted);
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', @Message = N'second run log rows';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-014 a changed payment changes only the paid amount and a changed Inv Total Amount only the invoiced amount]
AS
BEGIN
    EXEC test_MOD034.[Add event] 201, N'RN:PA2:2025', 'Renewal', '2024-10-20', N'PA2', 2025;
    EXEC test_MOD034.[Add status] N'PA2', 2025, 'Partially Paid', 450.00;
    EXEC test_MOD034.[Add payment] 8201, N'PA2', 2025, 200.00, 'Partially Paid';

    EXEC test_MOD034.[Run loads];

    DECLARE @paid decimal(19,4), @inv decimal(19,4);

    UPDATE Layercake.brnz_subs_payment SET subs_paid_gbp = 250.00, _updated_at = '2026-11-03' WHERE rec_id = 8201;
    EXEC test_MOD034.[Run loads];

    EXEC test_MOD034.[Get event amounts] 'silver', 201, @paid OUTPUT, @inv OUTPUT;
    EXEC tSQLt.AssertEquals 250.0000, @paid, @Message = N'paid after the payment change';
    EXEC tSQLt.AssertEquals 450.0000, @inv, @Message = N'invoiced after the payment change';

    UPDATE Layercake.brnz_subs_status SET inv_total_amount = 500.00, _updated_at = '2026-11-04' WHERE [Contact No.] = N'PA2';
    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (201, N'RN:PA2:2025', 250.0000, 500.0000, 'Invoiced')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-015 the loads keep every event row and id and the invoiced amounts and amount_status as before]
AS
BEGIN
    EXEC test_MOD034.[Add event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;
    EXEC test_MOD034.[Add event] 102, N'LA:PA1:2025', 'Lapse', '2025-06-30', N'PA1', 2025;
    EXEC test_MOD034.[Add event] 201, N'RN:PA2:2025', 'Renewal', '2024-10-20', N'PA2', 2025;
    EXEC test_MOD034.[Add event] 202, N'CH:PA2:2025', 'Change', '2025-02-01', N'PA2', 2025;
    EXEC test_MOD034.[Add event] 301, N'RN:PA3:2025', 'Renewal', '2024-11-05', N'PA3', 2025;
    EXEC test_MOD034.[Add event] 302, N'RA:PA3:2025', 'Readmission', '2025-03-10', N'PA3', 2025;
    EXEC test_MOD034.[Add event] 401, N'RN:PA4:2025', 'Renewal', '2024-11-05', N'PA4', 2025;
    EXEC test_MOD034.[Add event] 402, N'RA:PA4:2025', 'Readmission', '2025-03-10', N'PA4', 2025;
    EXEC test_MOD034.[Add event] 1201, N'RN:PA12:2021', 'Renewal', '2020-10-19', N'PA12', 2021;
    EXEC test_MOD034.[Add status] N'PA1', 2025, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add status] N'PA2', 2025, 'Partially Paid', 450.00;
    EXEC test_MOD034.[Add status] N'PA3', 2025, 'Fully Paid', 900.00;
    EXEC test_MOD034.[Add payment] 8101, N'PA1', 2025, 300.00;
    EXEC test_MOD034.[Add payment] 8102, N'PA1', 2025, 150.00;
    EXEC test_MOD034.[Add payment] 8201, N'PA2', 2025, 200.00, 'Partially Paid';
    EXEC test_MOD034.[Add payment] 8301, N'PA3', 2025, 500.00;
    EXEC test_MOD034.[Add payment] 8302, N'PA3', 2025, 400.00;
    EXEC test_MOD034.[Add payment] 8401, N'PA4', 2025, 450.00;

    SELECT e.event_id, e.event_nk, e.event_type, e.event_date, e.contact_no, e.campaign_year
    INTO #BeforeSilver FROM Layercake.silv_membership_events AS e;
    SELECT f.event_id, f.event_type, f.event_date, f.contact_no, f.campaign_year
    INTO #BeforeGold FROM Layercake.fact_membership_events AS f;

    EXEC test_MOD034.[Run loads];

    SELECT e.event_id, e.event_nk, e.event_type, e.event_date, e.contact_no, e.campaign_year
    INTO #AfterSilver FROM Layercake.silv_membership_events AS e;
    SELECT f.event_id, f.event_type, f.event_date, f.contact_no, f.campaign_year
    INTO #AfterGold FROM Layercake.fact_membership_events AS f;

    EXEC tSQLt.AssertEqualsTable '#BeforeSilver', '#AfterSilver', @Message = N'silver event rows and ids';
    EXEC tSQLt.AssertEqualsTable '#BeforeGold', '#AfterGold', @Message = N'gold event rows and ids';

    SELECT e.event_nk, e.invoiced_subtotal_gbp, e.subs_amount_gbp, e.amount_status
    INTO #ActualInvoiced FROM Layercake.silv_membership_events AS e;

    SELECT CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp,
           CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp, CAST(v.st AS varchar(30)) AS amount_status
    INTO #ExpectedInvoiced
    FROM (VALUES (N'RN:PA1:2025',  450.0000, 'Invoiced'),
                 (N'LA:PA1:2025',  NULL,     NULL),
                 (N'RN:PA2:2025',  450.0000, 'Invoiced'),
                 (N'CH:PA2:2025',  NULL,     NULL),
                 (N'RN:PA3:2025',  NULL,     'Counted on another event'),
                 (N'RA:PA3:2025',  900.0000, 'Invoiced'),
                 (N'RN:PA4:2025',  NULL,     'No invoice'),
                 (N'RA:PA4:2025',  NULL,     'No invoice'),
                 (N'RN:PA12:2021', NULL,     'Before invoice data')) AS v(event_nk, inv, st);

    EXEC tSQLt.AssertEqualsTable '#ExpectedInvoiced', '#ActualInvoiced', @Message = N'silver invoiced amounts';

    SELECT f.event_id, f.invoiced_subtotal_gbp, f.subs_amount_gbp, f.amount_status
    INTO #ActualInvoicedGold FROM Layercake.fact_membership_events AS f;

    SELECT v.event_id, CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp,
           CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp, CAST(v.st AS varchar(30)) AS amount_status
    INTO #ExpectedInvoicedGold
    FROM (VALUES (101,  450.0000, 'Invoiced'),
                 (102,  NULL,     NULL),
                 (201,  450.0000, 'Invoiced'),
                 (202,  NULL,     NULL),
                 (301,  NULL,     'Counted on another event'),
                 (302,  900.0000, 'Invoiced'),
                 (401,  NULL,     'No invoice'),
                 (402,  NULL,     'No invoice'),
                 (1201, NULL,     'Before invoice data')) AS v(event_id, inv, st);

    EXEC tSQLt.AssertEqualsTable '#ExpectedInvoicedGold', '#ActualInvoicedGold', @Message = N'gold invoiced amounts';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-016 the event tables keep every column and type and gain paid_amount_gbp decimal 19 4 null]
AS
BEGIN
    SELECT CAST(PARSENAME(r.OriginalName, 1) AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS table_name,
           CAST(c.name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS column_name,
           CAST(CASE WHEN t.name IN ('varchar', 'char') THEN CONCAT(t.name, '(', c.max_length, ')')
                     WHEN t.name IN ('nvarchar', 'nchar') THEN CONCAT(t.name, '(', c.max_length / 2, ')')
                     WHEN t.name IN ('decimal', 'numeric') THEN CONCAT(t.name, '(', c.precision, ',', c.scale, ')')
                     ELSE t.name
                END AS nvarchar(60)) COLLATE DATABASE_DEFAULT AS type_text,
           c.is_nullable
    INTO #Actual
    FROM tSQLt.Private_RenamedObjectLog AS r
    INNER JOIN sys.columns AS c
        ON c.object_id = r.ObjectId
    INNER JOIN sys.types AS t
        ON t.user_type_id = c.user_type_id
    WHERE OBJECT_SCHEMA_NAME(r.ObjectId) = 'Layercake'
      AND PARSENAME(r.OriginalName, 1) IN ('silv_membership_events', 'fact_membership_events', 'silv_event_amount');

    SELECT CAST(v.table_name AS nvarchar(128)) AS table_name, CAST(v.column_name AS nvarchar(128)) AS column_name,
           CAST(v.type_text AS nvarchar(60)) AS type_text, CAST(v.is_nullable AS bit) AS is_nullable
    INTO #Expected
    FROM (VALUES
        (N'silv_membership_events', N'event_id', N'int', 0),
        (N'silv_membership_events', N'event_nk', N'nvarchar(220)', 0),
        (N'silv_membership_events', N'event_type', N'varchar(20)', 0),
        (N'silv_membership_events', N'event_subtype', N'varchar(20)', 0),
        (N'silv_membership_events', N'event_date', N'date', 0),
        (N'silv_membership_events', N'source_enr_id', N'uniqueidentifier', 1),
        (N'silv_membership_events', N'contact_no', N'nvarchar(200)', 0),
        (N'silv_membership_events', N'grade_id', N'int', 0),
        (N'silv_membership_events', N'assessment_route_id', N'int', 0),
        (N'silv_membership_events', N'rpq_variant_id', N'int', 0),
        (N'silv_membership_events', N'hpb_id', N'int', 0),
        (N'silv_membership_events', N'country_id', N'int', 0),
        (N'silv_membership_events', N'gender_id', N'int', 0),
        (N'silv_membership_events', N'membership_status_id', N'int', 0),
        (N'silv_membership_events', N'campaign_year', N'int', 0),
        (N'silv_membership_events', N'campaign_quarter', N'char(2)', 0),
        (N'silv_membership_events', N'payment_method_id', N'int', 0),
        (N'silv_membership_events', N'payment_method_carried', N'bit', 0),
        (N'silv_membership_events', N'payer_type_id', N'int', 0),
        (N'silv_membership_events', N'payer_type_carried', N'bit', 0),
        (N'silv_membership_events', N'concession_type_id', N'int', 0),
        (N'silv_membership_events', N'concession_type_carried', N'bit', 0),
        (N'silv_membership_events', N'subs_amount_gbp', N'decimal(19,4)', 1),
        (N'silv_membership_events', N'invoiced_subtotal_gbp', N'decimal(19,4)', 1),
        (N'silv_membership_events', N'amount_status', N'varchar(30)', 1),
        (N'silv_membership_events', N'local_group_id', N'int', 0),
        (N'silv_membership_events', N'contact_country_id', N'int', 0),
        (N'silv_membership_events', N'paid_amount_gbp', N'decimal(19,4)', 1),
        (N'silv_membership_events', N'paid_bad_debt_write_off_gbp', N'decimal(19,4)', 1),
        (N'silv_membership_events', N'amount_campaign_year', N'int', 1),
        (N'fact_membership_events', N'event_id', N'int', 0),
        (N'fact_membership_events', N'event_type', N'varchar(20)', 0),
        (N'fact_membership_events', N'event_subtype', N'varchar(20)', 0),
        (N'fact_membership_events', N'event_date', N'date', 0),
        (N'fact_membership_events', N'date_id', N'int', 0),
        (N'fact_membership_events', N'contact_no', N'nvarchar(200)', 0),
        (N'fact_membership_events', N'grade_id', N'int', 0),
        (N'fact_membership_events', N'assessment_route_id', N'int', 0),
        (N'fact_membership_events', N'rpq_variant_id', N'int', 0),
        (N'fact_membership_events', N'hpb_id', N'int', 0),
        (N'fact_membership_events', N'country_id', N'int', 0),
        (N'fact_membership_events', N'gender_id', N'int', 0),
        (N'fact_membership_events', N'membership_status_id', N'int', 0),
        (N'fact_membership_events', N'campaign_year', N'int', 0),
        (N'fact_membership_events', N'campaign_quarter', N'char(2)', 0),
        (N'fact_membership_events', N'payment_method_id', N'int', 0),
        (N'fact_membership_events', N'payment_method_carried', N'bit', 0),
        (N'fact_membership_events', N'payer_type_id', N'int', 0),
        (N'fact_membership_events', N'payer_type_carried', N'bit', 0),
        (N'fact_membership_events', N'concession_type_id', N'int', 0),
        (N'fact_membership_events', N'concession_type_carried', N'bit', 0),
        (N'fact_membership_events', N'subs_amount_gbp', N'decimal(19,4)', 1),
        (N'fact_membership_events', N'invoiced_subtotal_gbp', N'decimal(19,4)', 1),
        (N'fact_membership_events', N'amount_status', N'varchar(30)', 1),
        (N'fact_membership_events', N'local_group_id', N'int', 0),
        (N'fact_membership_events', N'contact_country_id', N'int', 0),
        (N'fact_membership_events', N'paid_amount_gbp', N'decimal(19,4)', 1),
        (N'fact_membership_events', N'paid_bad_debt_write_off_gbp', N'decimal(19,4)', 1),
        (N'fact_membership_events', N'amount_campaign_year', N'int', 1),
        (N'silv_event_amount', N'event_nk', N'nvarchar(220)', 0),
        (N'silv_event_amount', N'event_id', N'int', 0),
        (N'silv_event_amount', N'contact_no', N'nvarchar(200)', 0),
        (N'silv_event_amount', N'event_type', N'varchar(20)', 0),
        (N'silv_event_amount', N'event_date', N'date', 0),
        (N'silv_event_amount', N'amount_campaign_year', N'int', 0),
        (N'silv_event_amount', N'invoice_rec_id', N'bigint', 1),
        (N'silv_event_amount', N'match_outcome', N'varchar(30)', 0),
        (N'silv_event_amount', N'subs_amount_gbp', N'decimal(19,4)', 1),
        (N'silv_event_amount', N'invoiced_subtotal_gbp', N'decimal(19,4)', 1),
        (N'silv_event_amount', N'amount_status', N'varchar(30)', 0),
        (N'silv_event_amount', N'load_id', N'bigint', 0),
        (N'silv_event_amount', N'created_at', N'datetime2', 0),
        (N'silv_event_amount', N'updated_at', N'datetime2', 0),
        (N'silv_event_amount', N'paid_amount_gbp', N'decimal(19,4)', 1),
        (N'silv_event_amount', N'paid_bad_debt_write_off_gbp', N'decimal(19,4)', 1)
    ) AS v(table_name, column_name, type_text, is_nullable);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-017 invoice and payment line amounts never reach the paid amount]
AS
BEGIN
    EXEC test_MOD034.[Add event] 1601, N'RN:PA16:2025', 'Renewal', '2024-10-18', N'PA16', 2025;
    EXEC test_MOD034.[Add status] N'PA16', 2025, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add payment] 8161, N'PA16', 2025, 260.00;
    EXEC test_MOD034.[Add payment] 8162, N'PA16', 2025, 150.00;

    INSERT INTO Layercake.brnz_subs_invoice
        (rec_id, account_num, campaign_year, invoice, voucher, trans_date, inv_payment_method, inv_currency,
         full_invoice_amount_cur, invoice_amount_cur, invoice_amount_gbp, fully_credited, payment_status,
         _loaded_at, _updated_at, _is_deleted)
    VALUES (16001, N'PA16', 2025, N'INV16', N'V16', '2024-10-01', N'DD', N'GBP',
            500.00, 500.00, 500.00, N'N', N'Fully Paid',
            '2026-11-01', '2026-11-01', 0);

    INSERT INTO Layercake.brnz_subs_invoice_line
        (line_id, recid, postingtype, accountdisplayvalue, accountnum, invoice, voucher, lastsettlevoucher, transdate,
         transtype, amountcur, amountmst, settleamountcur, currencycode, paymmode, _loaded_at, _updated_at, _is_deleted)
    VALUES (1, 16101, 1, N'PAY-16', N'PA16', NULL, N'P16', N'V16', '2024-10-05',
            8, -520.00, -520.00, 520.00, N'GBP', N'DD', '2026-11-01', '2026-11-01', 0);

    EXEC test_MOD034.[Run loads];

    DECLARE @paid decimal(19,4), @inv decimal(19,4);
    EXEC test_MOD034.[Get event amounts] 'silver', 1601, @paid OUTPUT, @inv OUTPUT;
    EXEC tSQLt.AssertEquals 410.0000, @paid, @Message = N'paid before the invoice change';

    UPDATE Layercake.brnz_subs_invoice
    SET full_invoice_amount_cur = 900.00, invoice_amount_cur = 900.00, invoice_amount_gbp = 900.00
    WHERE rec_id = 16001;
    UPDATE Layercake.brnz_subs_invoice_line
    SET amountcur = -950.00, amountmst = -950.00, settleamountcur = 950.00
    WHERE recid = 16101;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (1601, N'RN:PA16:2025', 410.0000, 450.0000, 'Invoiced')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-018 gold paid amounts equal silver event by event in sum and in non-null count]
AS
BEGIN
    EXEC test_MOD034.[Add event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;
    EXEC test_MOD034.[Add event] 102, N'LA:PA1:2025', 'Lapse', '2025-06-30', N'PA1', 2025;
    EXEC test_MOD034.[Add event] 201, N'RN:PA2:2025', 'Renewal', '2024-10-20', N'PA2', 2025;
    EXEC test_MOD034.[Add event] 202, N'CH:PA2:2025', 'Change', '2025-02-01', N'PA2', 2025;
    EXEC test_MOD034.[Add event] 301, N'RN:PA3:2025', 'Renewal', '2024-11-05', N'PA3', 2025;
    EXEC test_MOD034.[Add event] 302, N'RA:PA3:2025', 'Readmission', '2025-03-10', N'PA3', 2025;
    EXEC test_MOD034.[Add event] 701, N'RN:PA7:2025', 'Renewal', '2024-10-22', N'PA7', 2025;
    EXEC test_MOD034.[Add event] 1001, N'RN:PA10:2025', 'Renewal', '2024-10-16', N'PA10', 2025;
    EXEC test_MOD034.[Add status] N'PA1', 2025, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add status] N'PA2', 2025, 'Partially Paid', 450.00;
    EXEC test_MOD034.[Add status] N'PA3', 2025, 'Fully Paid', 900.00;
    EXEC test_MOD034.[Add status] N'PA7', 2025, 'Fully Paid', 100.00;
    EXEC test_MOD034.[Add status] N'PA10', 2025, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add payment] 8101, N'PA1', 2025, 300.00;
    EXEC test_MOD034.[Add payment] 8102, N'PA1', 2025, 150.00;
    EXEC test_MOD034.[Add payment] 8201, N'PA2', 2025, 200.00, 'Partially Paid';
    EXEC test_MOD034.[Add payment] 8301, N'PA3', 2025, 500.00;
    EXEC test_MOD034.[Add payment] 8302, N'PA3', 2025, 400.00;
    EXEC test_MOD034.[Add payment] 8701, N'PA7', 2025, 100.00;
    EXEC test_MOD034.[Add payment] 8702, N'PA7', 2025, -150.00;

    EXEC test_MOD034.[Run loads];

    CREATE TABLE #ActualGold (event_id int NULL, paid_amount_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualSilver (event_id int NULL, paid_amount_gbp decimal(19,4) NULL);
    EXEC sys.sp_executesql N'INSERT INTO #ActualGold (event_id, paid_amount_gbp)
        SELECT f.event_id, f.paid_amount_gbp FROM Layercake.fact_membership_events AS f;
        INSERT INTO #ActualSilver (event_id, paid_amount_gbp)
        SELECT e.event_id, e.paid_amount_gbp FROM Layercake.silv_membership_events AS e;';

    SELECT v.event_id, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp
    INTO #Expected
    FROM (VALUES (101, 450.0000), (102, NULL), (201, 200.0000), (202, NULL),
                 (301, NULL), (302, 900.0000), (701, -50.0000), (1001, NULL)) AS v(event_id, paid);

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold', @Message = N'gold paid amounts';
    EXEC tSQLt.AssertEqualsTable '#ActualSilver', '#ActualGold', @Message = N'gold against silver by event_id';

    DECLARE @silver_sum decimal(19,4), @gold_sum decimal(19,4), @silver_count int, @gold_count int;
    SELECT @silver_sum = SUM(s.paid_amount_gbp), @silver_count = COUNT(s.paid_amount_gbp) FROM #ActualSilver AS s;
    SELECT @gold_sum = SUM(g.paid_amount_gbp), @gold_count = COUNT(g.paid_amount_gbp) FROM #ActualGold AS g;
    EXEC tSQLt.AssertEquals 1500.0000, @silver_sum, @Message = N'silver sum';
    EXEC tSQLt.AssertEquals 1500.0000, @gold_sum, @Message = N'gold sum';
    EXEC tSQLt.AssertEquals 4, @silver_count, @Message = N'silver non-null count';
    EXEC tSQLt.AssertEquals 4, @gold_count, @Message = N'gold non-null count';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-019 payments with no event in their year or with no Campaign Year are carried by no event and raise no anomaly]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.silv_data_anomaly';

    EXEC test_MOD034.[Add event] 1401, N'RN:PA14:2024', 'Renewal', '2023-10-20', N'PA14', 2024;
    EXEC test_MOD034.[Add payment] 8141, N'PA14', 2025, 250.00;

    EXEC test_MOD034.[Add event] 1501, N'RN:PA15:2025', 'Renewal', '2024-10-25', N'PA15', 2025;
    EXEC test_MOD034.[Add payment] 8006, N'PA15', NULL, 75.00;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (1401, N'RN:PA14:2024', NULL, NULL, 'No invoice'),
                 (1501, N'RN:PA15:2025', NULL, NULL, 'No invoice')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];

    DECLARE @carried int;
    EXEC sys.sp_executesql N'SELECT @n = COUNT(*) FROM Layercake.silv_event_amount AS a WHERE a.paid_amount_gbp IS NOT NULL;',
         N'@n int OUTPUT', @n = @carried OUTPUT;
    EXEC tSQLt.AssertEquals 0, @carried, @Message = N'silv_event_amount rows with a paid amount';

    EXEC tSQLt.AssertEmptyTable 'Layercake.silv_data_anomaly';
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-020 the carrier follows type then earliest date then lowest event_id even with no status row]
AS
BEGIN
    -- Type order: the later Renewal beats the earlier Join with the lower id.
    EXEC test_MOD034.[Add event] 351, N'JN:PA3B', 'Join', '2024-10-01', N'PA3B', 2025;
    EXEC test_MOD034.[Add event] 352, N'RN:PA3B:2025', 'Renewal', '2025-01-15', N'PA3B', 2025;
    EXEC test_MOD034.[Add status] N'PA3B', 2025, 'Fully Paid', 300.00;
    EXEC test_MOD034.[Add payment] 8351, N'PA3B', 2025, 300.00;

    -- Same type and date: the lowest event_id wins, whatever the event_nk order.
    EXEC test_MOD034.[Add event] 362, N'RA:PA3C:2025:A', 'Readmission', '2025-02-10', N'PA3C', 2025;
    EXEC test_MOD034.[Add event] 361, N'RA:PA3C:2025:B', 'Readmission', '2025-02-10', N'PA3C', 2025;
    EXEC test_MOD034.[Add payment] 8361, N'PA3C', 2025, 200.00;

    -- Same type: the earliest event_date wins over the lower event_id.
    EXEC test_MOD034.[Add event] 372, N'RN:PA3D:2025:1', 'Renewal', '2024-12-01', N'PA3D', 2025;
    EXEC test_MOD034.[Add event] 373, N'RN:PA3D:2025:2', 'Renewal', '2024-10-10', N'PA3D', 2025;
    EXEC test_MOD034.[Add payment] 8371, N'PA3D', 2025, 100.00;

    EXEC test_MOD034.[Run loads];

    SELECT v.event_id, CAST(v.event_nk AS nvarchar(220)) AS event_nk, CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp, CAST(v.inv AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.st AS varchar(30)) AS amount_status
    INTO #Expected
    FROM (VALUES (351, N'JN:PA3B',        NULL,     NULL,     'Counted on another event'),
                 (352, N'RN:PA3B:2025',   300.0000, 300.0000, 'Invoiced'),
                 (361, N'RA:PA3C:2025:B', 200.0000, NULL,     'No invoice'),
                 (362, N'RA:PA3C:2025:A', NULL,     NULL,     'No invoice'),
                 (372, N'RN:PA3D:2025:1', NULL,     NULL,     'No invoice'),
                 (373, N'RN:PA3D:2025:2', 100.0000, NULL,     'No invoice')) AS v(event_id, event_nk, paid, inv, st);

    EXEC test_MOD034.[Assert events];
END;
GO
CREATE PROCEDURE test_MOD034.[test TC-034-021 a rerun on unchanged data changes no row and logs no change]
AS
BEGIN
    EXEC test_MOD034.[Add event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;
    EXEC test_MOD034.[Add event] 102, N'LA:PA1:2025', 'Lapse', '2025-06-30', N'PA1', 2025;
    EXEC test_MOD034.[Add event] 201, N'RN:PA2:2025', 'Renewal', '2024-10-20', N'PA2', 2025;
    EXEC test_MOD034.[Add event] 301, N'RN:PA3:2025', 'Renewal', '2024-11-05', N'PA3', 2025;
    EXEC test_MOD034.[Add event] 302, N'RA:PA3:2025', 'Readmission', '2025-03-10', N'PA3', 2025;
    EXEC test_MOD034.[Add status] N'PA1', 2025, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add status] N'PA2', 2025, 'Partially Paid', 450.00;
    EXEC test_MOD034.[Add status] N'PA3', 2025, 'Fully Paid', 900.00;
    EXEC test_MOD034.[Add payment] 8101, N'PA1', 2025, 300.00;
    EXEC test_MOD034.[Add payment] 8102, N'PA1', 2025, 150.00;
    EXEC test_MOD034.[Add payment] 8201, N'PA2', 2025, 200.00, 'Partially Paid';
    EXEC test_MOD034.[Add payment] 8301, N'PA3', 2025, 500.00;
    EXEC test_MOD034.[Add payment] 8302, N'PA3', 2025, 400.00;

    EXEC test_MOD034.[Run loads];

    DECLARE @first_run_last_log bigint;
    SELECT @first_run_last_log = MAX(l.log_id) FROM Layercake.etl_run_log AS l;

    SELECT * INTO #BeforeAmount FROM Layercake.silv_event_amount;
    SELECT * INTO #BeforeSilver FROM Layercake.silv_membership_events;
    SELECT * INTO #BeforeGold FROM Layercake.fact_membership_events;

    EXEC test_MOD034.[Run loads];

    SELECT * INTO #AfterAmount FROM Layercake.silv_event_amount;
    SELECT * INTO #AfterSilver FROM Layercake.silv_membership_events;
    SELECT * INTO #AfterGold FROM Layercake.fact_membership_events;

    EXEC tSQLt.AssertEqualsTable '#BeforeAmount', '#AfterAmount', @Message = N'silv_event_amount';
    EXEC tSQLt.AssertEqualsTable '#BeforeSilver', '#AfterSilver', @Message = N'silv_membership_events';
    EXEC tSQLt.AssertEqualsTable '#BeforeGold', '#AfterGold', @Message = N'fact_membership_events';

    SELECT l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.log_id > @first_run_last_log;

    SELECT CAST(v.status AS varchar(10)) AS status, v.rows_inserted, v.rows_updated, v.rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0, 0, 0), ('Success', 0, 0, 0), ('Success', 0, 0, 0))
         AS v(status, rows_inserted, rows_updated, rows_deleted);
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', @Message = N'rerun log rows';
END;
GO
--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD034.[test TC-034-022 a paid amount that overflows decimal 19 4 fails the event amount load logs Failed and changes nothing]
AS
BEGIN
    EXEC test_MOD034.[Add event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;
    EXEC test_MOD034.[Add status] N'PA1', 2025, 'Fully Paid', 450.00;
    EXEC test_MOD034.[Add payment] 8101, N'PA1', 2025, 300.00;
    EXEC test_MOD034.[Add payment] 8102, N'PA1', 2025, 150.00;

    EXEC Layercake.usp_load_silv_event_amount;

    SELECT * INTO #Before FROM Layercake.silv_event_amount;

    -- A change that would show if any part of the failed load were kept.
    UPDATE Layercake.brnz_subs_payment SET subs_paid_gbp = 250.00 WHERE rec_id = 8102;
    EXEC test_MOD034.[Add event] 2001, N'RN:PA20:2025', 'Renewal', '2024-10-18', N'PA20', 2025;
    EXEC test_MOD034.[Add payment] 8999, N'PA20', 2025, 1000000000000000.000000;

    BEGIN TRY
        EXEC Layercake.usp_load_silv_event_amount;
        EXEC tSQLt.Fail 'usp_load_silv_event_amount raised no error for a paid amount of 1000000000000000.00';
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 8115 THROW;
    END CATCH;

    SELECT * INTO #After FROM Layercake.silv_event_amount;
    EXEC tSQLt.AssertEqualsTable '#Before', '#After', @Message = N'silv_event_amount unchanged';

    SELECT l.status, CASE WHEN l.error_message IS NULL THEN 0 ELSE 1 END AS has_error_message
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l;

    SELECT CAST(v.status AS varchar(10)) AS status, v.has_error_message
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0), ('Failed', 1)) AS v(status, has_error_message);
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', @Message = N'run log';
END;
GO
