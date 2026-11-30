/*====================================================================
    Layercake.usp_load_brnz_subs_payment
    Bronze layer - Subs.vwSubsPayments -> Layercake.brnz_subs_payment
    1:1 landing keyed on rec_id (REQ-028, RULE-183): insert new, update
    changed (and restore reappearing), soft-delete gone; row-count check
    (RULE-005); logged. Rows with a NULL Campaign Year are landed.
    A repeated Rec ID fails the load (Q-075 working default).
====================================================================*/
CREATE OR ALTER PROCEDURE Layercake.usp_load_brnz_subs_payment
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
            @src_count bigint,
            @tgt_count bigint,
            @err       nvarchar(4000);

    BEGIN TRY
        EXEC Layercake.usp_etl_log_start @run_id, 'bronze', 'brnz_subs_payment', @log_id OUTPUT;

        -- Staged in the target's types. The primary key makes a repeated
        -- Rec ID fail here (error 2627), before bronze is touched (Q-075).
        CREATE TABLE #src_subs_payment
        (
            rec_id         bigint        NOT NULL PRIMARY KEY CLUSTERED,
            contact_no     nvarchar(20)  NOT NULL,
            campaign_year  int           NULL,
            trans_date     date          NULL,
            trans_date_adj date          NULL,
            invoice        nvarchar(20)  NULL,
            payment_status varchar(36)   NULL,
            subs_paid_gbp  numeric(38,6) NULL
        );

        INSERT INTO #src_subs_payment
            (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp)
        SELECT sp.[Rec ID], sp.[Contact No], sp.[Campaign Year], sp.[Trans Date], sp.[Trans Date Adj],
               sp.[Invoice], sp.[Payment Status], sp.[Subs Paid GBP]
        FROM Subs.vwSubsPayments AS sp;

        BEGIN TRANSACTION;

        -- Strings compare as bytes so a case-only or trailing-space change
        -- in the source is landed (bronze is byte for byte).
        UPDATE tgt
        SET contact_no     = s.contact_no,
            campaign_year  = s.campaign_year,
            trans_date     = s.trans_date,
            trans_date_adj = s.trans_date_adj,
            invoice        = s.invoice,
            payment_status = s.payment_status,
            subs_paid_gbp  = s.subs_paid_gbp,
            _is_deleted    = 0,
            _deleted_at    = NULL,
            _updated_at    = SYSDATETIME()
        FROM Layercake.brnz_subs_payment AS tgt
        INNER JOIN #src_subs_payment AS s
            ON s.rec_id = tgt.rec_id
        WHERE tgt._is_deleted = 1
           OR EXISTS (SELECT CAST(s.contact_no AS varbinary(40)), s.campaign_year, s.trans_date, s.trans_date_adj,
                             CAST(s.invoice AS varbinary(40)), CAST(s.payment_status AS varbinary(36)), s.subs_paid_gbp
                      EXCEPT
                      SELECT CAST(tgt.contact_no AS varbinary(40)), tgt.campaign_year, tgt.trans_date, tgt.trans_date_adj,
                             CAST(tgt.invoice AS varbinary(40)), CAST(tgt.payment_status AS varbinary(36)), tgt.subs_paid_gbp);
        SET @upd = @@ROWCOUNT;

        INSERT INTO Layercake.brnz_subs_payment
            (rec_id, contact_no, campaign_year, trans_date, trans_date_adj, invoice, payment_status, subs_paid_gbp)
        SELECT s.rec_id, s.contact_no, s.campaign_year, s.trans_date, s.trans_date_adj, s.invoice,
               s.payment_status, s.subs_paid_gbp
        FROM #src_subs_payment AS s
        WHERE NOT EXISTS (SELECT 1 FROM Layercake.brnz_subs_payment AS t WHERE t.rec_id = s.rec_id);
        SET @ins = @@ROWCOUNT;

        UPDATE tgt
        SET _is_deleted = 1,
            _deleted_at = SYSDATETIME(),
            _updated_at = SYSDATETIME()
        FROM Layercake.brnz_subs_payment AS tgt
        WHERE tgt._is_deleted = 0
          AND NOT EXISTS (SELECT 1 FROM #src_subs_payment AS s WHERE s.rec_id = tgt.rec_id);
        SET @del = @@ROWCOUNT;

        SELECT @src_count = COUNT_BIG(*) FROM #src_subs_payment;
        SELECT @tgt_count = COUNT_BIG(*) FROM Layercake.brnz_subs_payment WHERE _is_deleted = 0;
        IF @src_count <> @tgt_count
            RAISERROR('Row count mismatch after sync of Layercake.brnz_subs_payment: source %I64d vs active target %I64d.', 16, 1, @src_count, @tgt_count);

        COMMIT TRANSACTION;
        EXEC Layercake.usp_etl_log_end @log_id, 'Success', @ins, @upd, @del;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @err = CONCAT(ERROR_MESSAGE(), ' (error ', ERROR_NUMBER(), ', line ', ERROR_LINE(), ')');
        IF @log_id IS NOT NULL
            EXEC Layercake.usp_etl_log_end @log_id, 'Failed', @ins, @upd, @del, @err;
        THROW;
    END CATCH;
END;
