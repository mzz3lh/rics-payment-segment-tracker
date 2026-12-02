EXEC tSQLt.NewTestClass 'test_MOD036';
GO

CREATE PROCEDURE test_MOD036.[SetUp]
AS
BEGIN
    EXEC tSQLt.FakeTable 'Layercake.silv_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.fact_membership_events';
    EXEC tSQLt.FakeTable 'Layercake.silv_event_amount';
    EXEC tSQLt.FakeTable 'Layercake.silv_payment_events';
    EXEC tSQLt.FakeTable 'Layercake.silv_member_year_attributes';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_status';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_payment';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_invoice';
    EXEC tSQLt.FakeTable 'Layercake.brnz_subs_invoice_line';
    EXEC tSQLt.FakeTable 'Layercake.silv_ref_invoice_line_type';
    EXEC tSQLt.FakeTable 'Layercake.etl_run_log', @Identity = 1, @Defaults = 1;
END;
GO

CREATE PROCEDURE test_MOD036.[Arrange event]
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

CREATE PROCEDURE test_MOD036.[Arrange payment]
    @rec_id         bigint,
    @contact_no     nvarchar(20),
    @campaign_year  int,
    @payment_status varchar(36),
    @subs_paid_gbp  numeric(38,6),
    @is_deleted     bit = 0
AS
BEGIN
    INSERT INTO Layercake.brnz_subs_payment
        (rec_id, contact_no, campaign_year, payment_status, subs_paid_gbp, _loaded_at, _updated_at, _is_deleted)
    VALUES (@rec_id, @contact_no, @campaign_year, @payment_status, @subs_paid_gbp, SYSDATETIME(), SYSDATETIME(), @is_deleted);
END;
GO

CREATE PROCEDURE test_MOD036.[Arrange S29]
AS
BEGIN
    EXEC test_MOD036.[Arrange event] 3601, N'RN:PG1:2026', 'Renewal', '2025-10-20', N'PG1', 2026;
    EXEC test_MOD036.[Arrange event] 3602, N'JN:PG2', 'Join', '2023-11-01', N'PG2', 2024;
    EXEC test_MOD036.[Arrange event] 3603, N'LA:PG2:2026', 'Lapse', '2026-02-01', N'PG2', 2026;
    EXEC test_MOD036.[Arrange event] 3604, N'RN:PG4:2026', 'Renewal', '2025-10-25', N'PG4', 2026;
    EXEC test_MOD036.[Arrange event] 3605, N'CH:PG1:2026', 'Change', '2026-01-10', N'PG1', 2026;
    EXEC test_MOD036.[Arrange event] 3606, N'JN:PG6', 'Join', '2025-09-15', N'PG6', 2025;

    INSERT INTO Layercake.silv_payment_events (contact_no, campaign_year, payment_date, renewal_date_adj, invoice_position)
    VALUES (N'PG1', 2026, '2025-10-20', '2025-10-20', N'Fully Paid'),
           (N'PG2', 2024, '2023-11-01', '2023-11-01', N'Fully Paid'),
           (N'PG4', 2026, '2025-10-25', '2025-10-25', N'Fully Paid'),
           (N'PG6', 2026, '2025-10-05', '2025-10-05', N'Fully Paid');

    EXEC test_MOD036.[Arrange payment] 36001, N'PG1', 2026, 'Fully Paid', 400.00;
    EXEC test_MOD036.[Arrange payment] 36002, N'PG2', 2026, 'Bad Debt Write Off', 120.00;
    EXEC test_MOD036.[Arrange payment] 36003, N'PG2', 2026, 'Fully Paid', 30.00;
    EXEC test_MOD036.[Arrange payment] 36004, N'PG3', 2026, 'Fully Paid', 80.00;
    EXEC test_MOD036.[Arrange payment] 36005, N'PG4', 2026, 'Fully Paid', 100.00;
    EXEC test_MOD036.[Arrange payment] 36006, N'PG4', 2026, 'No Payment', -100.00;
    EXEC test_MOD036.[Arrange payment] 36007, N'PG5', 2026, 'Fully Paid', 50.00;
    EXEC test_MOD036.[Arrange payment] 36008, N'PG5', 2026, 'No Payment', -50.00;
    EXEC test_MOD036.[Arrange payment] 36009, N'PG6', 2025, 'Fully Paid', 30.00;
    EXEC test_MOD036.[Arrange payment] 36010, N'PG6', 2026, 'Fully Paid', 200.00;
    EXEC test_MOD036.[Arrange payment] 36011, N'PG3', NULL, 'Fully Paid', 75.00;
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-001 S29 events carry their amount Campaign Year in silver and gold and Change and Lapse have none]
AS
BEGIN
    EXEC test_MOD036.[Arrange S29];

    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.campaign_year AS int) AS campaign_year,
           CAST(v.amount_campaign_year AS int) AS amount_campaign_year,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (3601, 2026, 2026, 400.00, 0.00),
                 (3602, 2024, 2024, NULL, NULL),
                 (3603, 2026, NULL, NULL, NULL),
                 (3604, 2026, 2026, 0.00, 0.00),
                 (3605, 2026, NULL, NULL, NULL),
                 (3606, 2025, 2026, 200.00, 0.00)) AS v(event_id, campaign_year, amount_campaign_year, paid, bdwo);

    CREATE TABLE #ActualGold (event_id int NULL, campaign_year int NULL, amount_campaign_year int NULL,
                              paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualSilver (event_id int NULL, campaign_year int NULL, amount_campaign_year int NULL,
                                paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualAmount (event_nk nvarchar(220) COLLATE DATABASE_DEFAULT NULL, amount_campaign_year int NULL,
                                paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);

    EXEC (N'INSERT INTO #ActualGold (event_id, campaign_year, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT f.event_id, f.campaign_year, f.amount_campaign_year, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp
            FROM Layercake.fact_membership_events AS f;
            INSERT INTO #ActualSilver (event_id, campaign_year, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT s.event_id, s.campaign_year, s.amount_campaign_year, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp
            FROM Layercake.silv_membership_events AS s;
            INSERT INTO #ActualAmount (event_nk, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT a.event_nk, a.amount_campaign_year, a.paid_amount_gbp, a.paid_bad_debt_write_off_gbp
            FROM Layercake.silv_event_amount AS a;');

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold', 'fact_membership_events';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualSilver', 'silv_membership_events';

    SELECT CAST(v.event_nk AS nvarchar(220)) AS event_nk,
           CAST(v.amount_campaign_year AS int) AS amount_campaign_year,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #ExpectedAmount
    FROM (VALUES (N'RN:PG1:2026', 2026, 400.00, 0.00),
                 (N'JN:PG2', 2024, NULL, NULL),
                 (N'RN:PG4:2026', 2026, 0.00, 0.00),
                 (N'JN:PG6', 2026, 200.00, 0.00)) AS v(event_nk, amount_campaign_year, paid, bdwo);
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmount', '#ActualAmount', 'silv_event_amount';

    DECLARE @mismatches int;
    EXEC sp_executesql
        N'SELECT @n = COUNT(*)
          FROM Layercake.fact_membership_events AS f
          LEFT JOIN Layercake.silv_event_amount AS a
              ON a.event_id = f.event_id
          WHERE (f.event_type IN (''Join'', ''Renewal'', ''Readmission'')
                 AND (a.event_id IS NULL OR f.amount_campaign_year IS NULL OR f.amount_campaign_year <> a.amount_campaign_year))
             OR (f.event_type IN (''Change'', ''Lapse'') AND f.amount_campaign_year IS NOT NULL);',
        N'@n int OUTPUT', @n = @mismatches OUTPUT;
    EXEC tSQLt.AssertEquals 0, @mismatches, 'gold amount_campaign_year mismatches against silv_event_amount';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-002 one usp_run_daily_load fills amount_campaign_year and the Bad Debt Write Off amount on the gold events]
AS
BEGIN
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_bronze';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_silver';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_gold';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_brnz_subs_invoice';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_brnz_subs_invoice_line';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_brnz_corporate_subscription';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_brnz_concession';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_brnz_subs_payment';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_silv_ref_invoice_line_type';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_silv_ref_currency';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_silv_ref_concession_type';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_dim_payment_method';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_dim_payer_type';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_dim_currency';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_dim_concession_type';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_silv_member_year_attributes';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_silv_data_anomaly_segment';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_silv_data_anomaly_invoice';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_silv_daily_count';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_fact_daily_member_count_detail';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_silv_paid_amount_no_event';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_load_fact_paid_amount_no_event';
    EXEC tSQLt.SpyProcedure 'Layercake.usp_check_gold_paid_amount';

    EXEC test_MOD036.[Arrange S29];

    EXEC Layercake.usp_run_daily_load;

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.campaign_year AS int) AS campaign_year,
           CAST(v.amount_campaign_year AS int) AS amount_campaign_year,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (3601, 2026, 2026, 400.00, 0.00),
                 (3602, 2024, 2024, NULL, NULL),
                 (3603, 2026, NULL, NULL, NULL),
                 (3604, 2026, 2026, 0.00, 0.00),
                 (3605, 2026, NULL, NULL, NULL),
                 (3606, 2025, 2026, 200.00, 0.00)) AS v(event_id, campaign_year, amount_campaign_year, paid, bdwo);

    CREATE TABLE #ActualGold (event_id int NULL, campaign_year int NULL, amount_campaign_year int NULL,
                              paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    EXEC (N'INSERT INTO #ActualGold (event_id, campaign_year, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT f.event_id, f.campaign_year, f.amount_campaign_year, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp
            FROM Layercake.fact_membership_events AS f;');
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold', 'fact_membership_events';

    DECLARE @run_id uniqueidentifier;
    SELECT @run_id = l.run_id
    FROM Layercake.etl_run_log AS l
    WHERE l.step_name = 'usp_run_daily_load';

    SELECT CAST(v.step_name AS varchar(128)) AS step_name,
           CAST(v.status AS varchar(10)) AS status
    INTO #ExpectedLog
    FROM (VALUES ('usp_run_daily_load', 'Success'),
                 ('usp_run_payment_segments', 'Success'),
                 ('silv_event_amount', 'Success'),
                 ('silv_membership_events_segments', 'Success'),
                 ('fact_membership_events_segments', 'Success')) AS v(step_name, status);

    SELECT l.step_name, l.status
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @run_id
      AND l.step_name IN ('usp_run_daily_load', 'usp_run_payment_segments', 'silv_event_amount',
                          'silv_membership_events_segments', 'fact_membership_events_segments');
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', 'daily run log';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-003 a Join with no paid position takes its own year and a change of amount Campaign Year alone restates the event]
AS
BEGIN
    EXEC test_MOD036.[Arrange event] 3611, N'JN:PJ1', 'Join', '2025-03-01', N'PJ1', 2025;

    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.amount_campaign_year AS int) AS amount_campaign_year,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp,
           CAST(v.amount_status AS varchar(30)) AS amount_status
    INTO #ExpectedFirst
    FROM (VALUES (3611, 2025, NULL, NULL, 'No invoice')) AS v(event_id, amount_campaign_year, paid, bdwo, amount_status);

    CREATE TABLE #FirstSilver (event_id int NULL, amount_campaign_year int NULL, paid_amount_gbp decimal(19,4) NULL,
                               paid_bad_debt_write_off_gbp decimal(19,4) NULL, amount_status varchar(30) COLLATE DATABASE_DEFAULT NULL);
    CREATE TABLE #FirstGold (event_id int NULL, amount_campaign_year int NULL, paid_amount_gbp decimal(19,4) NULL,
                             paid_bad_debt_write_off_gbp decimal(19,4) NULL, amount_status varchar(30) COLLATE DATABASE_DEFAULT NULL);
    EXEC (N'INSERT INTO #FirstSilver (event_id, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, amount_status)
            SELECT s.event_id, s.amount_campaign_year, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp, s.amount_status
            FROM Layercake.silv_membership_events AS s;
            INSERT INTO #FirstGold (event_id, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, amount_status)
            SELECT f.event_id, f.amount_campaign_year, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp, f.amount_status
            FROM Layercake.fact_membership_events AS f;');
    EXEC tSQLt.AssertEqualsTable '#ExpectedFirst', '#FirstSilver', 'silver after first run';
    EXEC tSQLt.AssertEqualsTable '#ExpectedFirst', '#FirstGold', 'gold after first run';

    INSERT INTO Layercake.silv_payment_events (contact_no, campaign_year, payment_date, renewal_date_adj, invoice_position)
    VALUES (N'PJ1', 2026, '2025-10-05', '2025-10-05', N'Fully Paid');

    DECLARE @r2 uniqueidentifier = 'D0360000-0000-0000-0000-000000000003';
    EXEC Layercake.usp_load_silv_event_amount @run_id = @r2;
    EXEC Layercake.usp_load_silv_membership_events_segments @run_id = @r2;
    EXEC Layercake.usp_load_fact_membership_events_segments @run_id = @r2;

    SELECT CAST(v.event_nk AS nvarchar(220)) AS event_nk,
           CAST(v.event_id AS int) AS event_id,
           CAST(v.amount_campaign_year AS int) AS amount_campaign_year
    INTO #ExpectedAmount
    FROM (VALUES (N'JN:PJ1', 3611, 2026)) AS v(event_nk, event_id, amount_campaign_year);

    SELECT a.event_nk, a.event_id, a.amount_campaign_year
    INTO #ActualAmount
    FROM Layercake.silv_event_amount AS a;
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmount', '#ActualAmount', 'silv_event_amount after second run';

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.amount_campaign_year AS int) AS amount_campaign_year,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp,
           CAST(v.amount_status AS varchar(30)) AS amount_status
    INTO #ExpectedSecond
    FROM (VALUES (3611, 2026, NULL, NULL, 'No invoice')) AS v(event_id, amount_campaign_year, paid, bdwo, amount_status);

    CREATE TABLE #SecondSilver (event_id int NULL, amount_campaign_year int NULL, paid_amount_gbp decimal(19,4) NULL,
                                paid_bad_debt_write_off_gbp decimal(19,4) NULL, amount_status varchar(30) COLLATE DATABASE_DEFAULT NULL);
    CREATE TABLE #SecondGold (event_id int NULL, amount_campaign_year int NULL, paid_amount_gbp decimal(19,4) NULL,
                              paid_bad_debt_write_off_gbp decimal(19,4) NULL, amount_status varchar(30) COLLATE DATABASE_DEFAULT NULL);
    EXEC (N'INSERT INTO #SecondSilver (event_id, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, amount_status)
            SELECT s.event_id, s.amount_campaign_year, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp, s.amount_status
            FROM Layercake.silv_membership_events AS s;
            INSERT INTO #SecondGold (event_id, amount_campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, amount_status)
            SELECT f.event_id, f.amount_campaign_year, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp, f.amount_status
            FROM Layercake.fact_membership_events AS f;');
    EXEC tSQLt.AssertEqualsTable '#ExpectedSecond', '#SecondSilver', 'silver after second run';
    EXEC tSQLt.AssertEqualsTable '#ExpectedSecond', '#SecondGold', 'gold after second run';

    SELECT CAST(v.layer AS varchar(12)) AS layer,
           CAST(v.step_name AS varchar(128)) AS step_name,
           CAST(v.status AS varchar(10)) AS status,
           CAST(v.ins AS int) AS rows_inserted,
           CAST(v.upd AS int) AS rows_updated,
           CAST(v.del AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('silver', 'silv_event_amount', 'Success', 0, 1, 0),
                 ('silver', 'silv_membership_events_segments', 'Success', 0, 1, 0),
                 ('gold', 'fact_membership_events_segments', 'Success', 0, 1, 0)) AS v(layer, step_name, status, ins, upd, del);

    SELECT l.layer, l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @r2;
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', 'second run log';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-004 the event tables keep every column and type and gain only the MOD-036 columns]
AS
BEGIN
    SELECT CAST(v.table_name AS nvarchar(128)) AS table_name,
           CAST(v.column_name AS nvarchar(128)) AS column_name,
           CAST(v.data_type AS nvarchar(60)) AS data_type,
           CAST(v.is_nullable AS bit) AS is_nullable
    INTO #Expected
    FROM (VALUES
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
        (N'silv_event_amount', N'paid_bad_debt_write_off_gbp', N'decimal(19,4)', 1),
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
        (N'fact_membership_events', N'amount_campaign_year', N'int', 1)
    ) AS v(table_name, column_name, data_type, is_nullable);

    SELECT CAST(PARSENAME(r.OriginalName, 1) AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS table_name,
           CAST(c.name AS nvarchar(128)) COLLATE DATABASE_DEFAULT AS column_name,
           CAST(CASE WHEN TYPE_NAME(c.user_type_id) IN ('decimal', 'numeric')
                          THEN CONCAT(TYPE_NAME(c.user_type_id), '(', c.precision, ',', c.scale, ')')
                     WHEN TYPE_NAME(c.user_type_id) IN ('varchar', 'char')
                          THEN CONCAT(TYPE_NAME(c.user_type_id), '(', c.max_length, ')')
                     WHEN TYPE_NAME(c.user_type_id) IN ('nvarchar', 'nchar')
                          THEN CONCAT(TYPE_NAME(c.user_type_id), '(', c.max_length / 2, ')')
                     ELSE TYPE_NAME(c.user_type_id)
                END AS nvarchar(60)) COLLATE DATABASE_DEFAULT AS data_type,
           c.is_nullable
    INTO #Actual
    FROM tSQLt.Private_RenamedObjectLog AS r
    INNER JOIN sys.columns AS c
        ON c.object_id = r.ObjectId
    WHERE PARSENAME(r.OriginalName, 1) IN (N'silv_event_amount', N'silv_membership_events', N'fact_membership_events');

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual', 'event table columns';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-005 the changed loads keep every event row and id and the invoiced and paid amounts and amount_status as before]
AS
BEGIN
    EXEC test_MOD036.[Arrange event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;
    EXEC test_MOD036.[Arrange event] 102, N'LA:PA1:2025', 'Lapse', '2025-06-30', N'PA1', 2025;
    EXEC test_MOD036.[Arrange event] 201, N'RN:PA2:2025', 'Renewal', '2024-10-20', N'PA2', 2025;
    EXEC test_MOD036.[Arrange event] 202, N'CH:PA2:2025', 'Change', '2025-02-01', N'PA2', 2025;
    EXEC test_MOD036.[Arrange event] 301, N'RN:PA3:2025', 'Renewal', '2024-11-05', N'PA3', 2025;
    EXEC test_MOD036.[Arrange event] 302, N'RA:PA3:2025', 'Readmission', '2025-03-10', N'PA3', 2025;
    EXEC test_MOD036.[Arrange event] 401, N'RN:PA4:2025', 'Renewal', '2024-11-05', N'PA4', 2025;
    EXEC test_MOD036.[Arrange event] 402, N'RA:PA4:2025', 'Readmission', '2025-03-10', N'PA4', 2025;
    EXEC test_MOD036.[Arrange event] 501, N'JN:PA5', 'Join', '2024-06-15', N'PA5', 2024;
    EXEC test_MOD036.[Arrange event] 901, N'RN:PA9:2025', 'Renewal', '2024-10-12', N'PA9', 2025;
    EXEC test_MOD036.[Arrange event] 1001, N'RN:PA10:2025', 'Renewal', '2024-10-18', N'PA10', 2025;
    EXEC test_MOD036.[Arrange event] 1201, N'RN:PA12:2021', 'Renewal', '2020-10-19', N'PA12', 2021;

    INSERT INTO Layercake.silv_payment_events (contact_no, campaign_year, payment_date, renewal_date_adj, invoice_position)
    VALUES (N'PA5', 2025, '2024-10-10', '2024-10-10', N'Fully Paid');

    INSERT INTO Layercake.brnz_subs_status ([Contact No.], [Campaign Year], [Member Invoice Position], inv_total_amount, _is_deleted)
    VALUES (N'PA1', 2025, 'Fully Paid', 450.00, 0),
           (N'PA2', 2025, 'Partially Paid', 450.00, 0),
           (N'PA3', 2025, 'Fully Paid', 900.00, 0),
           (N'PA5', 2025, 'Fully Paid', 200.00, 0),
           (N'PA9', 2025, 'Bad Debt Write Off', 100.00, 0),
           (N'PA10', 2025, 'Fully Paid', 450.00, 0);

    EXEC test_MOD036.[Arrange payment] 50101, N'PA1', 2025, 'Fully Paid', 300.00;
    EXEC test_MOD036.[Arrange payment] 50102, N'PA1', 2025, 'Fully Paid', 150.00;
    EXEC test_MOD036.[Arrange payment] 50201, N'PA2', 2025, 'Partially Paid', 200.00;
    EXEC test_MOD036.[Arrange payment] 50301, N'PA3', 2025, 'Fully Paid', 500.00;
    EXEC test_MOD036.[Arrange payment] 50302, N'PA3', 2025, 'Fully Paid', 400.00;
    EXEC test_MOD036.[Arrange payment] 50401, N'PA4', 2025, 'Fully Paid', 450.00;
    EXEC test_MOD036.[Arrange payment] 50501, N'PA5', 2024, 'Fully Paid', 30.00;
    EXEC test_MOD036.[Arrange payment] 50502, N'PA5', 2025, 'Fully Paid', 200.00;
    EXEC test_MOD036.[Arrange payment] 50901, N'PA9', 2025, 'Bad Debt Write Off', 60.00;
    EXEC test_MOD036.[Arrange payment] 50902, N'PA9', 2025, 'Bad Debt Write Off', 20.00;

    SELECT s.event_id, s.event_nk, s.event_type, s.event_subtype, s.event_date, s.contact_no, s.grade_id,
           s.country_id, s.gender_id, s.membership_status_id, s.campaign_year, s.campaign_quarter,
           s.local_group_id, s.contact_country_id
    INTO #SilverBefore
    FROM Layercake.silv_membership_events AS s;

    SELECT f.event_id, f.event_type, f.event_subtype, f.event_date, f.date_id, f.contact_no, f.grade_id,
           f.country_id, f.gender_id, f.membership_status_id, f.campaign_year, f.campaign_quarter,
           f.local_group_id, f.contact_country_id
    INTO #GoldBefore
    FROM Layercake.fact_membership_events AS f;

    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;

    SELECT s.event_id, s.event_nk, s.event_type, s.event_subtype, s.event_date, s.contact_no, s.grade_id,
           s.country_id, s.gender_id, s.membership_status_id, s.campaign_year, s.campaign_quarter,
           s.local_group_id, s.contact_country_id
    INTO #SilverAfter
    FROM Layercake.silv_membership_events AS s;
    EXEC tSQLt.AssertEqualsTable '#SilverBefore', '#SilverAfter', 'silver Phase 1 columns and rows';

    SELECT f.event_id, f.event_type, f.event_subtype, f.event_date, f.date_id, f.contact_no, f.grade_id,
           f.country_id, f.gender_id, f.membership_status_id, f.campaign_year, f.campaign_quarter,
           f.local_group_id, f.contact_country_id
    INTO #GoldAfter
    FROM Layercake.fact_membership_events AS f;
    EXEC tSQLt.AssertEqualsTable '#GoldBefore', '#GoldAfter', 'gold Phase 1 columns and rows';

    SELECT CAST(v.event_type AS varchar(20)) AS event_type, CAST(v.events AS int) AS events
    INTO #ExpectedCounts
    FROM (VALUES ('Change', 1), ('Join', 1), ('Lapse', 1), ('Readmission', 2), ('Renewal', 7)) AS v(event_type, events);

    SELECT s.event_type, COUNT(*) AS events
    INTO #ActualSilverCounts
    FROM Layercake.silv_membership_events AS s
    GROUP BY s.event_type;
    EXEC tSQLt.AssertEqualsTable '#ExpectedCounts', '#ActualSilverCounts', 'silver counts by event_type';

    SELECT f.event_type, COUNT(*) AS events
    INTO #ActualGoldCounts
    FROM Layercake.fact_membership_events AS f
    GROUP BY f.event_type;
    EXEC tSQLt.AssertEqualsTable '#ExpectedCounts', '#ActualGoldCounts', 'gold counts by event_type';

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.subs AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp,
           CAST(v.amount_status AS varchar(30)) AS amount_status,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp
    INTO #ExpectedAmounts
    FROM (VALUES (101, 450.00, 450.00, 'Invoiced', 450.00),
                 (102, NULL, NULL, NULL, NULL),
                 (201, 450.00, 450.00, 'Invoiced', 200.00),
                 (202, NULL, NULL, NULL, NULL),
                 (301, NULL, NULL, 'Counted on another event', NULL),
                 (302, 900.00, 900.00, 'Invoiced', 900.00),
                 (401, NULL, NULL, 'No invoice', NULL),
                 (402, NULL, NULL, 'No invoice', 450.00),
                 (501, 200.00, 200.00, 'Invoiced', 200.00),
                 (901, 100.00, 100.00, 'Invoiced', 80.00),
                 (1001, 450.00, 450.00, 'Invoiced', NULL),
                 (1201, NULL, NULL, 'Before invoice data', NULL)) AS v(event_id, subs, inv, amount_status, paid);

    SELECT s.event_id, s.subs_amount_gbp, s.invoiced_subtotal_gbp, s.amount_status, s.paid_amount_gbp
    INTO #ActualSilverAmounts
    FROM Layercake.silv_membership_events AS s;
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmounts', '#ActualSilverAmounts', 'silver amounts';

    SELECT f.event_id, f.subs_amount_gbp, f.invoiced_subtotal_gbp, f.amount_status, f.paid_amount_gbp
    INTO #ActualGoldAmounts
    FROM Layercake.fact_membership_events AS f;
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmounts', '#ActualGoldAmounts', 'gold amounts';

    SELECT CAST(v.event_nk AS nvarchar(220)) AS event_nk,
           CAST(v.event_id AS int) AS event_id,
           CAST(v.amount_campaign_year AS int) AS amount_campaign_year,
           CAST(v.subs AS decimal(19,4)) AS subs_amount_gbp,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp,
           CAST(v.amount_status AS varchar(30)) AS amount_status,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp
    INTO #ExpectedEventAmount
    FROM (VALUES (N'RN:PA1:2025', 101, 2025, 450.00, 450.00, 'Invoiced', 450.00),
                 (N'RN:PA2:2025', 201, 2025, 450.00, 450.00, 'Invoiced', 200.00),
                 (N'RN:PA3:2025', 301, 2025, NULL, NULL, 'Counted on another event', NULL),
                 (N'RA:PA3:2025', 302, 2025, 900.00, 900.00, 'Invoiced', 900.00),
                 (N'RN:PA4:2025', 401, 2025, NULL, NULL, 'No invoice', NULL),
                 (N'RA:PA4:2025', 402, 2025, NULL, NULL, 'No invoice', 450.00),
                 (N'JN:PA5', 501, 2025, 200.00, 200.00, 'Invoiced', 200.00),
                 (N'RN:PA9:2025', 901, 2025, 100.00, 100.00, 'Invoiced', 80.00),
                 (N'RN:PA10:2025', 1001, 2025, 450.00, 450.00, 'Invoiced', NULL),
                 (N'RN:PA12:2021', 1201, 2021, NULL, NULL, 'Before invoice data', NULL))
         AS v(event_nk, event_id, amount_campaign_year, subs, inv, amount_status, paid);

    SELECT a.event_nk, a.event_id, a.amount_campaign_year, a.subs_amount_gbp, a.invoiced_subtotal_gbp,
           a.amount_status, a.paid_amount_gbp
    INTO #ActualEventAmount
    FROM Layercake.silv_event_amount AS a;
    EXEC tSQLt.AssertEqualsTable '#ExpectedEventAmount', '#ActualEventAmount', 'silv_event_amount';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-006 PA9 PD1 and PG1 carry their Bad Debt Write Off part beside the paid amount in all three tables]
AS
BEGIN
    EXEC test_MOD036.[Arrange event] 901, N'RN:PA9:2025', 'Renewal', '2024-10-12', N'PA9', 2025;
    EXEC test_MOD036.[Arrange event] 3621, N'RN:PD1:2026', 'Renewal', '2025-10-15', N'PD1', 2026;
    EXEC test_MOD036.[Arrange event] 3601, N'RN:PG1:2026', 'Renewal', '2025-10-20', N'PG1', 2026;

    INSERT INTO Layercake.brnz_subs_status ([Contact No.], [Campaign Year], [Member Invoice Position], inv_total_amount, _is_deleted)
    VALUES (N'PA9', 2025, 'Bad Debt Write Off', 100.00, 0);

    EXEC test_MOD036.[Arrange payment] 50901, N'PA9', 2025, 'Bad Debt Write Off', 60.00;
    EXEC test_MOD036.[Arrange payment] 50902, N'PA9', 2025, 'Bad Debt Write Off', 20.00;
    EXEC test_MOD036.[Arrange payment] 36211, N'PD1', 2026, 'Partially Paid', 200.00;
    EXEC test_MOD036.[Arrange payment] 36212, N'PD1', 2026, 'Bad Debt Write Off', 150.00;
    EXEC test_MOD036.[Arrange payment] 36213, N'PD1', 2026, 'Bad Debt Write Off', -10.00;
    EXEC test_MOD036.[Arrange payment] 36001, N'PG1', 2026, 'Fully Paid', 400.00;

    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.inv AS decimal(19,4)) AS invoiced_subtotal_gbp,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (901, 100.00, 80.00, 80.00),
                 (3621, NULL, 340.00, 140.00),
                 (3601, NULL, 400.00, 0.00)) AS v(event_id, inv, paid, bdwo);

    CREATE TABLE #ActualAmount (event_id int NULL, invoiced_subtotal_gbp decimal(19,4) NULL,
                                paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualSilver (event_id int NULL, invoiced_subtotal_gbp decimal(19,4) NULL,
                                paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualGold (event_id int NULL, invoiced_subtotal_gbp decimal(19,4) NULL,
                              paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    EXEC (N'INSERT INTO #ActualAmount (event_id, invoiced_subtotal_gbp, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT a.event_id, a.invoiced_subtotal_gbp, a.paid_amount_gbp, a.paid_bad_debt_write_off_gbp
            FROM Layercake.silv_event_amount AS a;
            INSERT INTO #ActualSilver (event_id, invoiced_subtotal_gbp, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT s.event_id, s.invoiced_subtotal_gbp, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp
            FROM Layercake.silv_membership_events AS s;
            INSERT INTO #ActualGold (event_id, invoiced_subtotal_gbp, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT f.event_id, f.invoiced_subtotal_gbp, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp
            FROM Layercake.fact_membership_events AS f;');

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualAmount', 'silv_event_amount';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualSilver', 'silv_membership_events';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold', 'fact_membership_events';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-007 the Bad Debt Write Off amount is null wherever the paid amount is null and on every Change and Lapse]
AS
BEGIN
    EXEC test_MOD036.[Arrange event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;
    EXEC test_MOD036.[Arrange event] 102, N'LA:PA1:2025', 'Lapse', '2025-06-30', N'PA1', 2025;
    EXEC test_MOD036.[Arrange event] 201, N'RN:PA2:2025', 'Renewal', '2024-10-20', N'PA2', 2025;
    EXEC test_MOD036.[Arrange event] 202, N'CH:PA2:2025', 'Change', '2025-02-01', N'PA2', 2025;
    EXEC test_MOD036.[Arrange event] 301, N'RN:PA3:2025', 'Renewal', '2024-11-05', N'PA3', 2025;
    EXEC test_MOD036.[Arrange event] 302, N'RA:PA3:2025', 'Readmission', '2025-03-10', N'PA3', 2025;
    EXEC test_MOD036.[Arrange event] 1001, N'RN:PA10:2025', 'Renewal', '2024-10-18', N'PA10', 2025;

    INSERT INTO Layercake.brnz_subs_status ([Contact No.], [Campaign Year], [Member Invoice Position], inv_total_amount, _is_deleted)
    VALUES (N'PA1', 2025, 'Fully Paid', 450.00, 0),
           (N'PA2', 2025, 'Partially Paid', 450.00, 0),
           (N'PA3', 2025, 'Fully Paid', 900.00, 0),
           (N'PA10', 2025, 'Fully Paid', 450.00, 0);

    EXEC test_MOD036.[Arrange payment] 50101, N'PA1', 2025, 'Fully Paid', 300.00;
    EXEC test_MOD036.[Arrange payment] 50102, N'PA1', 2025, 'Bad Debt Write Off', 150.00;
    EXEC test_MOD036.[Arrange payment] 50201, N'PA2', 2025, 'Bad Debt Write Off', 200.00;
    EXEC test_MOD036.[Arrange payment] 50301, N'PA3', 2025, 'Fully Paid', 500.00;
    EXEC test_MOD036.[Arrange payment] 50302, N'PA3', 2025, 'Bad Debt Write Off', 400.00;
    EXEC test_MOD036.[Arrange payment] 51001, N'PA10', 2024, 'Bad Debt Write Off', 90.00;

    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #ExpectedEvents
    FROM (VALUES (101, 450.00, 150.00),
                 (102, NULL, NULL),
                 (201, 200.00, 200.00),
                 (202, NULL, NULL),
                 (301, NULL, NULL),
                 (302, 900.00, 400.00),
                 (1001, NULL, NULL)) AS v(event_id, paid, bdwo);

    SELECT e.event_id, e.paid_amount_gbp, e.paid_bad_debt_write_off_gbp
    INTO #ExpectedAmount
    FROM #ExpectedEvents AS e
    WHERE e.event_id NOT IN (102, 202);

    CREATE TABLE #ActualAmount (event_id int NULL, paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualSilver (event_id int NULL, paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualGold (event_id int NULL, paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    EXEC (N'INSERT INTO #ActualAmount (event_id, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT a.event_id, a.paid_amount_gbp, a.paid_bad_debt_write_off_gbp FROM Layercake.silv_event_amount AS a;
            INSERT INTO #ActualSilver (event_id, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT s.event_id, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp FROM Layercake.silv_membership_events AS s;
            INSERT INTO #ActualGold (event_id, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT f.event_id, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp FROM Layercake.fact_membership_events AS f;');

    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualSilver', 'silv_membership_events';
    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualGold', 'fact_membership_events';
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmount', '#ActualAmount', 'silv_event_amount';

    DECLARE @orphans int, @change_lapse int;
    EXEC sp_executesql
        N'SELECT @o = (SELECT COUNT(*) FROM Layercake.silv_event_amount AS a
                       WHERE a.paid_bad_debt_write_off_gbp IS NOT NULL AND a.paid_amount_gbp IS NULL)
                    + (SELECT COUNT(*) FROM Layercake.silv_membership_events AS s
                       WHERE s.paid_bad_debt_write_off_gbp IS NOT NULL AND s.paid_amount_gbp IS NULL)
                    + (SELECT COUNT(*) FROM Layercake.fact_membership_events AS f
                       WHERE f.paid_bad_debt_write_off_gbp IS NOT NULL AND f.paid_amount_gbp IS NULL);
          SELECT @c = (SELECT COUNT(*) FROM Layercake.silv_membership_events AS s
                       WHERE s.event_type IN (''Change'', ''Lapse'') AND s.paid_bad_debt_write_off_gbp IS NOT NULL)
                    + (SELECT COUNT(*) FROM Layercake.fact_membership_events AS f
                       WHERE f.event_type IN (''Change'', ''Lapse'') AND f.paid_bad_debt_write_off_gbp IS NOT NULL);',
        N'@o int OUTPUT, @c int OUTPUT', @o = @orphans OUTPUT, @c = @change_lapse OUTPUT;

    EXEC tSQLt.AssertEquals 0, @orphans, 'events with a Bad Debt Write Off amount but no paid amount';
    EXEC tSQLt.AssertEquals 0, @change_lapse, 'Change or Lapse events with a Bad Debt Write Off amount';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-008 the contact-year view adds the Bad Debt Write Off part of the live rows at full precision]
AS
BEGIN
    EXEC test_MOD036.[Arrange payment] 1, N'V1', 2026, 'Bad Debt Write Off', 12.345678;
    EXEC test_MOD036.[Arrange payment] 2, N'V1', 2026, 'Fully Paid', 50.000000;
    EXEC test_MOD036.[Arrange payment] 3, N'V2', 2026, 'bad debt write off', 30.000000;
    EXEC test_MOD036.[Arrange payment] 4, N'V2', 2026, 'BAD DEBT WRITE OFF ', 5.000000;
    EXEC test_MOD036.[Arrange payment] 5, N'V3', 2026, 'Bad Debt Write Off', 40.000000, 1;
    EXEC test_MOD036.[Arrange payment] 6, N'V3', 2026, 'Fully Paid', 10.000000;
    EXEC test_MOD036.[Arrange payment] 7, N'V4', 2026, 'Bad Debt Write Off', NULL;
    EXEC test_MOD036.[Arrange payment] 8, N'V4', 2026, 'Fully Paid', 25.000000;
    EXEC test_MOD036.[Arrange payment] 9, N'V5', NULL, 'Bad Debt Write Off', 75.000000;
    EXEC test_MOD036.[Arrange payment] 10, N'V6', 2026, NULL, 15.000000;
    EXEC test_MOD036.[Arrange payment] 11, N'V7', 2025, 'Bad Debt Write Off', -20.000000;
    EXEC test_MOD036.[Arrange payment] 12, N'V7', 2025, 'Fully Paid', 100.000000;

    SELECT CAST(v.contact_no AS nvarchar(20)) AS contact_no,
           CAST(v.campaign_year AS int) AS campaign_year,
           CAST(v.paid AS numeric(38,6)) AS paid_amount_gbp,
           CAST(v.bdwo AS numeric(38,6)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (N'V1', 2026, 62.345678, 12.345678),
                 (N'V2', 2026, 35.000000, 35.000000),
                 (N'V3', 2026, 10.000000, 0.000000),
                 (N'V4', 2026, 25.000000, 0.000000),
                 (N'V6', 2026, 15.000000, 0.000000),
                 (N'V7', 2025, 80.000000, -20.000000)) AS v(contact_no, campaign_year, paid, bdwo);

    CREATE TABLE #Actual (contact_no nvarchar(20) COLLATE DATABASE_DEFAULT NULL, campaign_year int NULL,
                          paid_amount_gbp numeric(38,6) NULL, paid_bad_debt_write_off_gbp numeric(38,6) NULL);
    EXEC (N'INSERT INTO #Actual (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT p.contact_no, p.campaign_year, p.paid_amount_gbp, p.paid_bad_debt_write_off_gbp
            FROM Layercake.vw_silv_contact_year_paid_amount AS p;');

    EXEC tSQLt.AssertEqualsTable '#Expected', '#Actual', 'vw_silv_contact_year_paid_amount';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-009 the event Bad Debt Write Off amount is rounded to 4 dp and a negative part stays negative]
AS
BEGIN
    EXEC test_MOD036.[Arrange event] 3631, N'RN:V1:2026', 'Renewal', '2025-10-12', N'V1', 2026;
    EXEC test_MOD036.[Arrange event] 3637, N'RN:V7:2025', 'Renewal', '2024-10-12', N'V7', 2025;

    EXEC test_MOD036.[Arrange payment] 1, N'V1', 2026, 'Bad Debt Write Off', 12.345678;
    EXEC test_MOD036.[Arrange payment] 2, N'V1', 2026, 'Fully Paid', 50.000000;
    EXEC test_MOD036.[Arrange payment] 11, N'V7', 2025, 'Bad Debt Write Off', -20.000000;
    EXEC test_MOD036.[Arrange payment] 12, N'V7', 2025, 'Fully Paid', 100.000000;

    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (3631, 62.3457, 12.3457),
                 (3637, 80.0000, -20.0000)) AS v(event_id, paid, bdwo);

    CREATE TABLE #ActualAmount (event_id int NULL, paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualSilver (event_id int NULL, paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualGold (event_id int NULL, paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    EXEC (N'INSERT INTO #ActualAmount (event_id, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT a.event_id, a.paid_amount_gbp, a.paid_bad_debt_write_off_gbp FROM Layercake.silv_event_amount AS a;
            INSERT INTO #ActualSilver (event_id, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT s.event_id, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp FROM Layercake.silv_membership_events AS s;
            INSERT INTO #ActualGold (event_id, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT f.event_id, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp FROM Layercake.fact_membership_events AS f;');

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualAmount', 'silv_event_amount';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualSilver', 'silv_membership_events';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualGold', 'fact_membership_events';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-010 a payment status change to Bad Debt Write Off restates the same event in place]
AS
BEGIN
    EXEC test_MOD036.[Arrange event] 3601, N'RN:PG1:2026', 'Renewal', '2025-10-20', N'PG1', 2026;
    EXEC test_MOD036.[Arrange payment] 36001, N'PG1', 2026, 'Fully Paid', 400.00;

    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;

    UPDATE Layercake.brnz_subs_payment
    SET payment_status = 'Bad Debt Write Off'
    WHERE rec_id = 36001;

    DECLARE @r2 uniqueidentifier = 'D0360000-0000-0000-0000-000000000010';
    EXEC Layercake.usp_load_silv_event_amount @run_id = @r2;
    EXEC Layercake.usp_load_silv_membership_events_segments @run_id = @r2;
    EXEC Layercake.usp_load_fact_membership_events_segments @run_id = @r2;

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.event_nk AS nvarchar(220)) AS event_nk,
           CAST(v.paid AS decimal(19,4)) AS paid_amount_gbp,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #Expected
    FROM (VALUES (3601, N'RN:PG1:2026', 400.00, 400.00)) AS v(event_id, event_nk, paid, bdwo);

    SELECT e.event_id, e.paid_amount_gbp, e.paid_bad_debt_write_off_gbp
    INTO #ExpectedGold
    FROM #Expected AS e;

    CREATE TABLE #ActualAmount (event_id int NULL, event_nk nvarchar(220) COLLATE DATABASE_DEFAULT NULL,
                                paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualSilver (event_id int NULL, event_nk nvarchar(220) COLLATE DATABASE_DEFAULT NULL,
                                paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualGold (event_id int NULL, paid_amount_gbp decimal(19,4) NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    EXEC (N'INSERT INTO #ActualAmount (event_id, event_nk, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT a.event_id, a.event_nk, a.paid_amount_gbp, a.paid_bad_debt_write_off_gbp FROM Layercake.silv_event_amount AS a;
            INSERT INTO #ActualSilver (event_id, event_nk, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT s.event_id, s.event_nk, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp FROM Layercake.silv_membership_events AS s;
            INSERT INTO #ActualGold (event_id, paid_amount_gbp, paid_bad_debt_write_off_gbp)
            SELECT f.event_id, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp FROM Layercake.fact_membership_events AS f;');

    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualAmount', 'silv_event_amount';
    EXEC tSQLt.AssertEqualsTable '#Expected', '#ActualSilver', 'silv_membership_events';
    EXEC tSQLt.AssertEqualsTable '#ExpectedGold', '#ActualGold', 'fact_membership_events';

    SELECT CAST(v.step_name AS varchar(128)) AS step_name,
           CAST(v.status AS varchar(10)) AS status,
           CAST(v.ins AS int) AS rows_inserted,
           CAST(v.upd AS int) AS rows_updated,
           CAST(v.del AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('silv_event_amount', 'Success', 0, 1, 0),
                 ('silv_membership_events_segments', 'Success', 0, 1, 0),
                 ('fact_membership_events_segments', 'Success', 0, 1, 0)) AS v(step_name, status, ins, upd, del);

    SELECT l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @r2;
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', 'second run log';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-011 a rerun on unchanged data changes no row and logs no change]
AS
BEGIN
    EXEC test_MOD036.[Arrange S29];

    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;

    SELECT * INTO #AmountBefore FROM Layercake.silv_event_amount;
    SELECT * INTO #SilverBefore FROM Layercake.silv_membership_events;
    SELECT * INTO #GoldBefore FROM Layercake.fact_membership_events;

    DECLARE @r2 uniqueidentifier = 'D0360000-0000-0000-0000-000000000011';
    EXEC Layercake.usp_load_silv_event_amount @run_id = @r2;
    EXEC Layercake.usp_load_silv_membership_events_segments @run_id = @r2;
    EXEC Layercake.usp_load_fact_membership_events_segments @run_id = @r2;

    SELECT * INTO #AmountAfter FROM Layercake.silv_event_amount;
    SELECT * INTO #SilverAfter FROM Layercake.silv_membership_events;
    SELECT * INTO #GoldAfter FROM Layercake.fact_membership_events;

    EXEC tSQLt.AssertEqualsTable '#AmountBefore', '#AmountAfter', 'silv_event_amount';
    EXEC tSQLt.AssertEqualsTable '#SilverBefore', '#SilverAfter', 'silv_membership_events';
    EXEC tSQLt.AssertEqualsTable '#GoldBefore', '#GoldAfter', 'fact_membership_events';

    SELECT CAST(v.step_name AS varchar(128)) AS step_name,
           CAST(v.status AS varchar(10)) AS status,
           CAST(v.ins AS int) AS rows_inserted,
           CAST(v.upd AS int) AS rows_updated,
           CAST(v.del AS int) AS rows_deleted
    INTO #ExpectedLog
    FROM (VALUES ('silv_event_amount', 'Success', 0, 0, 0),
                 ('silv_membership_events_segments', 'Success', 0, 0, 0),
                 ('fact_membership_events_segments', 'Success', 0, 0, 0)) AS v(step_name, status, ins, upd, del);

    SELECT l.step_name, l.status, l.rows_inserted, l.rows_updated, l.rows_deleted
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.run_id = @r2;
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', 'rerun log';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD036.[test TC-036-012 an overflowing Bad Debt Write Off amount fails the event amount load logs Failed and changes nothing]
AS
BEGIN
    EXEC test_MOD036.[Arrange event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;

    INSERT INTO Layercake.brnz_subs_status ([Contact No.], [Campaign Year], [Member Invoice Position], inv_total_amount, _is_deleted)
    VALUES (N'PA1', 2025, 'Fully Paid', 450.00, 0);

    EXEC test_MOD036.[Arrange payment] 50101, N'PA1', 2025, 'Fully Paid', 300.00;
    EXEC test_MOD036.[Arrange payment] 50102, N'PA1', 2025, 'Fully Paid', 150.00;

    EXEC Layercake.usp_load_silv_event_amount;

    SELECT * INTO #Before FROM Layercake.silv_event_amount;

    UPDATE Layercake.brnz_subs_payment
    SET subs_paid_gbp = 250.00
    WHERE rec_id = 50102;

    EXEC test_MOD036.[Arrange event] 3641, N'RN:PO1:2026', 'Renewal', '2025-10-12', N'PO1', 2026;
    EXEC test_MOD036.[Arrange payment] 36141, N'PO1', 2026, 'Bad Debt Write Off', 1000000000000000.000000;
    EXEC test_MOD036.[Arrange payment] 36142, N'PO1', 2026, 'Fully Paid', -1000000000000000.000000;

    DECLARE @error_number int = NULL;
    BEGIN TRY
        EXEC Layercake.usp_load_silv_event_amount;
    END TRY
    BEGIN CATCH
        SET @error_number = ERROR_NUMBER();
    END CATCH;

    EXEC tSQLt.AssertEquals 8115, @error_number, 'the overflow must reach the caller as error 8115';

    SELECT * INTO #After FROM Layercake.silv_event_amount;
    EXEC tSQLt.AssertEqualsTable '#Before', '#After', 'silv_event_amount unchanged';

    SELECT CAST(v.status AS varchar(10)) AS status,
           CAST(v.has_error AS int) AS has_error
    INTO #ExpectedLog
    FROM (VALUES ('Success', 0), ('Failed', 1)) AS v(status, has_error);

    SELECT l.status, CASE WHEN l.error_message IS NULL THEN 0 ELSE 1 END AS has_error
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l
    WHERE l.step_name = 'silv_event_amount';
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', 'event amount log';
END;
GO

CREATE PROCEDURE test_MOD036.[test TC-036-013 the Bad Debt Write Off sum and non-null count agree in silv_event_amount silver and gold event by event]
AS
BEGIN
    EXEC test_MOD036.[Arrange event] 101, N'RN:PA1:2025', 'Renewal', '2024-10-15', N'PA1', 2025;
    EXEC test_MOD036.[Arrange event] 102, N'LA:PA1:2025', 'Lapse', '2025-06-30', N'PA1', 2025;
    EXEC test_MOD036.[Arrange event] 301, N'RN:PA3:2025', 'Renewal', '2024-11-05', N'PA3', 2025;
    EXEC test_MOD036.[Arrange event] 302, N'RA:PA3:2025', 'Readmission', '2025-03-10', N'PA3', 2025;
    EXEC test_MOD036.[Arrange event] 901, N'RN:PA9:2025', 'Renewal', '2024-10-12', N'PA9', 2025;
    EXEC test_MOD036.[Arrange event] 1001, N'RN:PA10:2025', 'Renewal', '2024-10-18', N'PA10', 2025;
    EXEC test_MOD036.[Arrange event] 3601, N'RN:PG1:2026', 'Renewal', '2025-10-20', N'PG1', 2026;
    EXEC test_MOD036.[Arrange event] 3621, N'RN:PD1:2026', 'Renewal', '2025-10-15', N'PD1', 2026;

    EXEC test_MOD036.[Arrange payment] 50101, N'PA1', 2025, 'Fully Paid', 300.00;
    EXEC test_MOD036.[Arrange payment] 50102, N'PA1', 2025, 'Fully Paid', 150.00;
    EXEC test_MOD036.[Arrange payment] 50301, N'PA3', 2025, 'Fully Paid', 500.00;
    EXEC test_MOD036.[Arrange payment] 50302, N'PA3', 2025, 'Fully Paid', 400.00;
    EXEC test_MOD036.[Arrange payment] 50901, N'PA9', 2025, 'Bad Debt Write Off', 60.00;
    EXEC test_MOD036.[Arrange payment] 50902, N'PA9', 2025, 'Bad Debt Write Off', 20.00;
    EXEC test_MOD036.[Arrange payment] 36001, N'PG1', 2026, 'Fully Paid', 400.00;
    EXEC test_MOD036.[Arrange payment] 36211, N'PD1', 2026, 'Partially Paid', 200.00;
    EXEC test_MOD036.[Arrange payment] 36212, N'PD1', 2026, 'Bad Debt Write Off', 150.00;
    EXEC test_MOD036.[Arrange payment] 36213, N'PD1', 2026, 'Bad Debt Write Off', -10.00;

    EXEC Layercake.usp_load_silv_event_amount;
    EXEC Layercake.usp_load_silv_membership_events_segments;
    EXEC Layercake.usp_load_fact_membership_events_segments;

    SELECT CAST(v.event_id AS int) AS event_id,
           CAST(v.bdwo AS decimal(19,4)) AS paid_bad_debt_write_off_gbp
    INTO #ExpectedEvents
    FROM (VALUES (101, 0.00), (102, NULL), (301, NULL), (302, 0.00), (901, 80.00),
                 (1001, NULL), (3601, 0.00), (3621, 140.00)) AS v(event_id, bdwo);

    SELECT e.event_id, e.paid_bad_debt_write_off_gbp
    INTO #ExpectedAmount
    FROM #ExpectedEvents AS e
    WHERE e.event_id <> 102;

    CREATE TABLE #ActualAmount (event_id int NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualSilver (event_id int NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualGold (event_id int NULL, paid_bad_debt_write_off_gbp decimal(19,4) NULL);
    CREATE TABLE #ActualTotals (table_name varchar(30) COLLATE DATABASE_DEFAULT NULL, bdwo_total decimal(19,4) NULL, bdwo_non_null int NULL);
    EXEC (N'INSERT INTO #ActualAmount (event_id, paid_bad_debt_write_off_gbp)
            SELECT a.event_id, a.paid_bad_debt_write_off_gbp FROM Layercake.silv_event_amount AS a;
            INSERT INTO #ActualSilver (event_id, paid_bad_debt_write_off_gbp)
            SELECT s.event_id, s.paid_bad_debt_write_off_gbp FROM Layercake.silv_membership_events AS s;
            INSERT INTO #ActualGold (event_id, paid_bad_debt_write_off_gbp)
            SELECT f.event_id, f.paid_bad_debt_write_off_gbp FROM Layercake.fact_membership_events AS f;
            INSERT INTO #ActualTotals (table_name, bdwo_total, bdwo_non_null)
            SELECT ''silv_event_amount'', SUM(a.paid_bad_debt_write_off_gbp), COUNT(a.paid_bad_debt_write_off_gbp)
            FROM Layercake.silv_event_amount AS a;
            INSERT INTO #ActualTotals (table_name, bdwo_total, bdwo_non_null)
            SELECT ''silv_membership_events'', SUM(s.paid_bad_debt_write_off_gbp), COUNT(s.paid_bad_debt_write_off_gbp)
            FROM Layercake.silv_membership_events AS s;
            INSERT INTO #ActualTotals (table_name, bdwo_total, bdwo_non_null)
            SELECT ''fact_membership_events'', SUM(f.paid_bad_debt_write_off_gbp), COUNT(f.paid_bad_debt_write_off_gbp)
            FROM Layercake.fact_membership_events AS f;');

    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualSilver', 'silv_membership_events';
    EXEC tSQLt.AssertEqualsTable '#ExpectedEvents', '#ActualGold', 'fact_membership_events';
    EXEC tSQLt.AssertEqualsTable '#ExpectedAmount', '#ActualAmount', 'silv_event_amount';

    SELECT CAST(v.table_name AS varchar(30)) AS table_name,
           CAST(v.total AS decimal(19,4)) AS bdwo_total,
           CAST(v.non_null AS int) AS bdwo_non_null
    INTO #ExpectedTotals
    FROM (VALUES ('silv_event_amount', 220.00, 5),
                 ('silv_membership_events', 220.00, 5),
                 ('fact_membership_events', 220.00, 5)) AS v(table_name, total, non_null);
    EXEC tSQLt.AssertEqualsTable '#ExpectedTotals', '#ActualTotals', 'Bad Debt Write Off totals';
END;
GO

--[@tSQLt:NoTransaction](DEFAULT)
CREATE PROCEDURE test_MOD036.[test TC-036-014 the gold event check fails when only the Bad Debt Write Off sums differ and leaves gold unchanged]
AS
BEGIN
    INSERT INTO Layercake.silv_membership_events
        (event_id, event_nk, event_type, event_subtype, event_date, contact_no, grade_id, assessment_route_id,
         rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id, campaign_year, campaign_quarter,
         payment_method_id, payment_method_carried, payer_type_id, payer_type_carried, concession_type_id,
         concession_type_carried, local_group_id, contact_country_id, subs_amount_gbp, invoiced_subtotal_gbp,
         amount_status, paid_amount_gbp)
    VALUES (9001, N'RN:PX1:2026', 'Renewal', 'Standard', '2025-10-12', N'PX1', 2, 0, 0, 0, 0, 0, 1, 2026, 'Q1',
            0, 0, 0, 0, 0, 0, 0, 0, 100.00, 100.00, 'Invoiced', 50.00),
           (9003, N'RN:PX3:2026', 'Renewal', 'Standard', '2025-10-14', N'PX3', 2, 0, 0, 0, 0, 0, 1, 2026, 'Q1',
            0, 0, 0, 0, 0, 0, 0, 0, 10.00, 10.00, 'Invoiced', 10.00);

    INSERT INTO Layercake.fact_membership_events
        (event_id, event_type, event_subtype, event_date, date_id, contact_no, grade_id, assessment_route_id,
         rpq_variant_id, hpb_id, country_id, gender_id, membership_status_id, campaign_year, campaign_quarter,
         payment_method_id, payment_method_carried, payer_type_id, payer_type_carried, concession_type_id,
         concession_type_carried, local_group_id, contact_country_id, subs_amount_gbp, invoiced_subtotal_gbp,
         amount_status, paid_amount_gbp)
    VALUES (9002, 'Renewal', 'Standard', '2025-10-13', 0, N'PX2', 2, 0, 0, 0, 0, 0, 1, 2026, 'Q1',
            0, 0, 0, 0, 0, 0, 0, 0, 100.00, 100.00, 'Invoiced', 50.00),
           (9003, 'Renewal', 'Standard', '2025-10-14', 0, N'PX3', 2, 0, 0, 0, 0, 0, 1, 2026, 'Q1',
            0, 0, 0, 0, 0, 0, 0, 0, 10.00, 10.00, 'Invoiced', 10.00);

    EXEC (N'UPDATE Layercake.silv_membership_events
            SET paid_bad_debt_write_off_gbp = CASE event_id WHEN 9003 THEN 10.00 END,
                amount_campaign_year = 2026;
            UPDATE Layercake.fact_membership_events
            SET paid_bad_debt_write_off_gbp = CASE event_id WHEN 9002 THEN 50.00 END,
                amount_campaign_year = CASE event_id WHEN 9002 THEN 2026 END;');

    CREATE TABLE #GoldBefore (event_id int NULL, paid_amount_gbp decimal(19,4) NULL,
                              paid_bad_debt_write_off_gbp decimal(19,4) NULL, amount_campaign_year int NULL);
    EXEC (N'INSERT INTO #GoldBefore (event_id, paid_amount_gbp, paid_bad_debt_write_off_gbp, amount_campaign_year)
            SELECT f.event_id, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp, f.amount_campaign_year
            FROM Layercake.fact_membership_events AS f;');

    DECLARE @raised int = 0;
    BEGIN TRY
        EXEC Layercake.usp_load_fact_membership_events_segments;
    END TRY
    BEGIN CATCH
        SET @raised = 1;
    END CATCH;

    EXEC tSQLt.AssertEquals 1, @raised, 'the failed check must raise an error to the caller';

    CREATE TABLE #GoldAfter (event_id int NULL, paid_amount_gbp decimal(19,4) NULL,
                             paid_bad_debt_write_off_gbp decimal(19,4) NULL, amount_campaign_year int NULL);
    EXEC (N'INSERT INTO #GoldAfter (event_id, paid_amount_gbp, paid_bad_debt_write_off_gbp, amount_campaign_year)
            SELECT f.event_id, f.paid_amount_gbp, f.paid_bad_debt_write_off_gbp, f.amount_campaign_year
            FROM Layercake.fact_membership_events AS f;');
    EXEC tSQLt.AssertEqualsTable '#GoldBefore', '#GoldAfter', 'fact_membership_events unchanged';

    SELECT CAST(v.layer AS varchar(12)) AS layer,
           CAST(v.step_name AS varchar(128)) AS step_name,
           CAST(v.status AS varchar(10)) AS status,
           CAST(v.has_error AS int) AS has_error
    INTO #ExpectedLog
    FROM (VALUES ('gold', 'fact_membership_events_segments', 'Failed', 1)) AS v(layer, step_name, status, has_error);

    SELECT l.layer, l.step_name, l.status, CASE WHEN l.error_message IS NULL THEN 0 ELSE 1 END AS has_error
    INTO #ActualLog
    FROM Layercake.etl_run_log AS l;
    EXEC tSQLt.AssertEqualsTable '#ExpectedLog', '#ActualLog', 'gold event load log';
END;
GO
