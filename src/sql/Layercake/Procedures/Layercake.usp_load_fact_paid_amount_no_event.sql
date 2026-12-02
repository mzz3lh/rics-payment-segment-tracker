/*====================================================================
    Layercake.usp_load_fact_paid_amount_no_event
    Gold layer - silv_paid_amount_no_event -> fact_paid_amount_no_event
    (REQ-029, ADR-018)
    Syncs on (contact_no, campaign_year): new rows inserted, changed rows
    updated (created_at kept), rows no longer in silver deleted, unchanged
    rows untouched, so a rerun on unchanged silver logs 0, 0, 0.
    country_id follows the gold country by local group pattern, exactly as
    usp_load_fact_membership_events maps an event's: the dim_country_id of
    a reportable local group, else the silver country_id. Every other
    column is copied. Gold must reconcile by row count back to silver.
    The comparison with bronze is usp_check_gold_paid_amount's.
====================================================================*/
CREATE OR ALTER PROCEDURE Layercake.usp_load_fact_paid_amount_no_event
    @run_id uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @run_id IS NULL SET @run_id = NEWID();

    DECLARE @log_id    bigint,
            @ins       int,
            @upd       int,
            @del       int,
            @now       datetime2(3),
            @src_count bigint,
            @tgt_count bigint,
            @msg       nvarchar(2048),
            @err       nvarchar(4000);

    EXEC Layercake.usp_etl_log_start @run_id, 'gold', 'fact_paid_amount_no_event', @log_id OUTPUT;

    BEGIN TRY
        SET @now = SYSDATETIME();

        SELECT s.contact_no,
               s.campaign_year,
               s.payment_method_id,
               s.payer_type_id,
               s.concession_type_id,
               ISNULL(lg.dim_country_id, s.country_id) AS country_id,
               s.local_group_id,
               s.contact_country_id,
               s.grade_id,
               s.membership_status_id,
               s.paid_amount_gbp,
               s.paid_bad_debt_write_off_gbp
        INTO #stage
        FROM Layercake.silv_paid_amount_no_event AS s
        LEFT JOIN Layercake.silv_ref_local_group AS lg
            ON  lg.id = s.local_group_id
            AND lg.is_reportable = 1;

        BEGIN TRANSACTION;

        DELETE t
        FROM Layercake.fact_paid_amount_no_event AS t
        WHERE NOT EXISTS (SELECT 1 FROM #stage AS s
                          WHERE s.contact_no = t.contact_no
                            AND s.campaign_year = t.campaign_year);
        SET @del = @@ROWCOUNT;

        -- contact_no compares as bytes, so a case-only change still lands.
        UPDATE t
        SET contact_no                  = s.contact_no,
            payment_method_id           = s.payment_method_id,
            payer_type_id               = s.payer_type_id,
            concession_type_id          = s.concession_type_id,
            country_id                  = s.country_id,
            local_group_id              = s.local_group_id,
            contact_country_id          = s.contact_country_id,
            grade_id                    = s.grade_id,
            membership_status_id        = s.membership_status_id,
            paid_amount_gbp             = s.paid_amount_gbp,
            paid_bad_debt_write_off_gbp = s.paid_bad_debt_write_off_gbp,
            load_id                     = @log_id,
            updated_at                  = @now
        FROM Layercake.fact_paid_amount_no_event AS t
        INNER JOIN #stage AS s
            ON  s.contact_no = t.contact_no
            AND s.campaign_year = t.campaign_year
        WHERE EXISTS (SELECT CAST(s.contact_no AS varbinary(400)), s.payment_method_id, s.payer_type_id,
                             s.concession_type_id, s.country_id, s.local_group_id, s.contact_country_id,
                             s.grade_id, s.membership_status_id, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp
                      EXCEPT
                      SELECT CAST(t.contact_no AS varbinary(400)), t.payment_method_id, t.payer_type_id,
                             t.concession_type_id, t.country_id, t.local_group_id, t.contact_country_id,
                             t.grade_id, t.membership_status_id, t.paid_amount_gbp, t.paid_bad_debt_write_off_gbp);
        SET @upd = @@ROWCOUNT;

        INSERT INTO Layercake.fact_paid_amount_no_event
            (contact_no, campaign_year, payment_method_id, payer_type_id, concession_type_id, country_id,
             local_group_id, contact_country_id, grade_id, membership_status_id, paid_amount_gbp,
             paid_bad_debt_write_off_gbp, load_id, created_at, updated_at)
        SELECT s.contact_no, s.campaign_year, s.payment_method_id, s.payer_type_id, s.concession_type_id,
               s.country_id, s.local_group_id, s.contact_country_id, s.grade_id, s.membership_status_id,
               s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp, @log_id, @now, @now
        FROM #stage AS s
        WHERE NOT EXISTS (SELECT 1 FROM Layercake.fact_paid_amount_no_event AS t
                          WHERE t.contact_no = s.contact_no
                            AND t.campaign_year = s.campaign_year);
        SET @ins = @@ROWCOUNT;

        SELECT @src_count = COUNT_BIG(*) FROM Layercake.silv_paid_amount_no_event;
        SELECT @tgt_count = COUNT_BIG(*) FROM Layercake.fact_paid_amount_no_event;
        IF @src_count <> @tgt_count
        BEGIN
            SET @msg = CONCAT(N'Row count mismatch after sync of Layercake.fact_paid_amount_no_event vs silv_paid_amount_no_event: ',
                              @tgt_count, N' vs ', @src_count, N'.');
            THROW 50372, @msg, 1;
        END;

        COMMIT TRANSACTION;
        EXEC Layercake.usp_etl_log_end @log_id, 'Success', @ins, @upd, @del;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @err = CONCAT(ERROR_MESSAGE(), ' (error ', ERROR_NUMBER(), ', line ', ERROR_LINE(), ')');
        EXEC Layercake.usp_etl_log_end @log_id, 'Failed', @ins, @upd, @del, @err;
        THROW;
    END CATCH;
END;
