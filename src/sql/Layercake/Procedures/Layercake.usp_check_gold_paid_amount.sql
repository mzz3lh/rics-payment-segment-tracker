/*====================================================================
    Layercake.usp_check_gold_paid_amount
    Gold check - the paid amount in gold equals live bronze by Campaign
    Year (REQ-031, RULE-202, RULE-203, Q-079, ADR-019). Writes no data.
      years   every non-null Campaign Year in live brnz_subs_payment, or
              in gold: a fact_paid_amount_no_event row, or an event with a
              non-null paid_amount_gbp and that amount_campaign_year
      gold    events' paid_amount_gbp by amount_campaign_year plus the
              no-event fact's paid_amount_gbp by campaign_year
      bronze  each contact-year's view amount cast to decimal(19,4), as
              the event amount load stores it, then summed by year (the
              yearly total is never rounded instead)
    Equality is exact. Bronze as landed in the same run is the reference,
    never the live source, so a later source payment is in neither side.
    Any difference logs 'Failed' naming every differing year with both
    totals and raises, which fails usp_run_payment_segments and so
    usp_run_daily_load before the daily count (RULE-125).
====================================================================*/
CREATE OR ALTER PROCEDURE Layercake.usp_check_gold_paid_amount
    @run_id uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @run_id IS NULL SET @run_id = NEWID();

    DECLARE @log_id      bigint,
            @differences nvarchar(max),
            @msg         nvarchar(2048),
            @err         nvarchar(4000);

    EXEC Layercake.usp_etl_log_start @run_id, 'gold', 'gold_paid_amount_check', @log_id OUTPUT;

    BEGIN TRY
        WITH by_year AS
        (
            SELECT CAST(pa.campaign_year AS int) AS campaign_year,
                   CAST(0 AS decimal(38,4)) AS gold_amount,
                   CAST(CAST(pa.paid_amount_gbp AS decimal(19,4)) AS decimal(38,4)) AS bronze_amount
            FROM Layercake.vw_silv_contact_year_paid_amount AS pa
            UNION ALL
            SELECT e.amount_campaign_year, e.paid_amount_gbp, 0
            FROM Layercake.fact_membership_events AS e
            WHERE e.amount_campaign_year IS NOT NULL
              AND e.paid_amount_gbp IS NOT NULL
            UNION ALL
            SELECT n.campaign_year, n.paid_amount_gbp, 0
            FROM Layercake.fact_paid_amount_no_event AS n
        ),
        totals AS
        (
            SELECT y.campaign_year,
                   SUM(y.gold_amount) AS gold_total,
                   SUM(y.bronze_amount) AS bronze_total
            FROM by_year AS y
            GROUP BY y.campaign_year
        )
        SELECT @differences = STRING_AGG(CAST(CONCAT(N'Campaign Year ', t.campaign_year, N' gold ', t.gold_total,
                                                     N' bronze ', t.bronze_total) AS nvarchar(max)), N'; ')
                                  WITHIN GROUP (ORDER BY t.campaign_year)
        FROM totals AS t
        WHERE t.gold_total <> t.bronze_total;

        IF @differences IS NOT NULL
        BEGIN
            SET @msg = LEFT(CONCAT(N'Gold paid amount differs from live bronze: ', @differences, N'.'), 2048);
            THROW 50373, @msg, 1;
        END;

        EXEC Layercake.usp_etl_log_end @log_id, 'Success', 0, 0, 0;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @err = CONCAT(ERROR_MESSAGE(), ' (error ', ERROR_NUMBER(), ', line ', ERROR_LINE(), ')');
        EXEC Layercake.usp_etl_log_end @log_id, 'Failed', NULL, NULL, NULL, @err;
        THROW;
    END CATCH;
END;
