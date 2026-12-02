/*====================================================================
    Layercake.usp_load_silv_paid_amount_no_event
    Silver layer - vw_silv_contact_year_paid_amount, silv_event_amount,
    silv_member_year_attributes, vw_silv_contact_local_group,
    silv_member_base, ref_campaign_year_config
    -> Layercake.silv_paid_amount_no_event (REQ-029, REQ-030, ADR-018)
    The contact-years of the paid amount view with no silv_event_amount
    row for that contact and amount Campaign Year (RULE-193): the
    complement of the carriers, never decided from amount_status or a
    null paid amount. Recomputed in full; only differences are written
    (created_at kept), so a rerun on unchanged data logs 0, 0, 0.
      amounts        the view's, cast to decimal(19,4) per contact-year
                     as usp_load_silv_event_amount stores a carrier's
                     (RULE-194, RULE-199); never null
      segments       the attributes row for the contact-year, carried or
                     not, else 0 Unknown
      country        vw_silv_contact_local_group, else 0 for all three
      grade, status  the Phase 1 events load rule (Renewal and
                     Readmission joins of usp_load_silv_membership_events)
                     for an event dated the Campaign Year's
                     campaign_year_start d (RULE-195, Q-082, ASM-020):
                     grade Qualified when election_date <= d, else
                     Candidate when enrolment_date is not null, else N/A;
                     status only when elected by d (Retired when the
                     derived retirement_date <= d, else Practising),
                     else N/A. No member base row: 0 and 0.
    A no-event Campaign Year with no ref_campaign_year_config row fails
    the load with every such year named, and nothing is changed.
    Tie-break chosen here: a contact number held by several live CE
    contacts or member base rows takes the lowest contact id's row, as
    usp_load_silv_member_state_ranges does.
====================================================================*/
CREATE OR ALTER PROCEDURE Layercake.usp_load_silv_paid_amount_no_event
    @run_id uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @run_id IS NULL SET @run_id = NEWID();

    DECLARE @log_id        bigint,
            @ins           int,
            @upd           int,
            @del           int,
            @now           datetime2(3),
            @missing_years nvarchar(4000),
            @msg           nvarchar(2048),
            @err           nvarchar(4000);

    EXEC Layercake.usp_etl_log_start @run_id, 'silver', 'silv_paid_amount_no_event', @log_id OUTPUT;

    BEGIN TRY
        SET @now = SYSDATETIME();

        CREATE TABLE #no_event
        (
            contact_no                  nvarchar(200) COLLATE DATABASE_DEFAULT NOT NULL,
            campaign_year               int           NOT NULL,
            paid_amount_gbp             decimal(19,4) NOT NULL,
            paid_bad_debt_write_off_gbp decimal(19,4) NOT NULL,
            PRIMARY KEY CLUSTERED (contact_no, campaign_year)
        );

        INSERT INTO #no_event (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp)
        SELECT pa.contact_no,
               pa.campaign_year,
               CAST(pa.paid_amount_gbp AS decimal(19,4)),
               CAST(pa.paid_bad_debt_write_off_gbp AS decimal(19,4))
        FROM Layercake.vw_silv_contact_year_paid_amount AS pa
        WHERE NOT EXISTS (SELECT 1
                          FROM Layercake.silv_event_amount AS e
                          WHERE e.contact_no = pa.contact_no
                            AND e.amount_campaign_year = pa.campaign_year);

        SELECT @missing_years = STRING_AGG(CAST(y.campaign_year AS nvarchar(10)), N', ')
                                    WITHIN GROUP (ORDER BY y.campaign_year)
        FROM (SELECT DISTINCT n.campaign_year
              FROM #no_event AS n
              WHERE NOT EXISTS (SELECT 1 FROM Layercake.ref_campaign_year_config AS c
                                WHERE c.campaign_year = n.campaign_year)) AS y;

        IF @missing_years IS NOT NULL
        BEGIN
            SET @msg = CONCAT(N'No Layercake.ref_campaign_year_config row for Campaign Year(s) ', @missing_years,
                              N' of the paid amount on no event. Nothing was written; run the Phase 1 silver load to add the year and rerun.');
            THROW 50371, @msg, 1;
        END;

        CREATE TABLE #stage
        (
            contact_no                  nvarchar(200) COLLATE DATABASE_DEFAULT NOT NULL,
            campaign_year               int           NOT NULL,
            paid_amount_gbp             decimal(19,4) NOT NULL,
            paid_bad_debt_write_off_gbp decimal(19,4) NOT NULL,
            payment_method_id           int           NOT NULL,
            payer_type_id               int           NOT NULL,
            concession_type_id          int           NOT NULL,
            country_id                  int           NOT NULL,
            local_group_id              int           NOT NULL,
            contact_country_id          int           NOT NULL,
            grade_id                    int           NOT NULL,
            membership_status_id        int           NOT NULL,
            PRIMARY KEY CLUSTERED (contact_no, campaign_year)
        );

        WITH clg AS
        (
            SELECT l.contact_no, l.country_id, l.local_group_id, l.contact_country_id,
                   ROW_NUMBER() OVER (PARTITION BY l.contact_no ORDER BY l.contact_id) AS rn
            FROM Layercake.vw_silv_contact_local_group AS l
            WHERE l.contact_no IS NOT NULL
        ),
        base AS
        (
            SELECT b.contact_no, b.enrolment_date, b.election_date, b.retirement_date,
                   ROW_NUMBER() OVER (PARTITION BY b.contact_no ORDER BY b.contact_id) AS rn
            FROM Layercake.silv_member_base AS b
        )
        INSERT INTO #stage
            (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, payment_method_id, payer_type_id,
             concession_type_id, country_id, local_group_id, contact_country_id, grade_id, membership_status_id)
        SELECT n.contact_no,
               n.campaign_year,
               n.paid_amount_gbp,
               n.paid_bad_debt_write_off_gbp,
               ISNULL(a.payment_method_id, 0),
               ISNULL(a.payer_type_id, 0),
               ISNULL(a.concession_type_id, 0),
               ISNULL(clg.country_id, 0),
               ISNULL(clg.local_group_id, 0),
               ISNULL(clg.contact_country_id, 0),
               CASE WHEN b.contact_no IS NULL THEN 0 ELSE ISNULL(mg.id, 0) END,
               CASE WHEN b.contact_no IS NULL THEN 0 ELSE ISNULL(ms.id, 0) END
        FROM #no_event AS n
        INNER JOIN Layercake.ref_campaign_year_config AS c
            ON c.campaign_year = n.campaign_year
        LEFT JOIN Layercake.silv_member_year_attributes AS a
            ON  a.contact_no = n.contact_no
            AND a.campaign_year = n.campaign_year
        LEFT JOIN clg
            ON  clg.contact_no = n.contact_no
            AND clg.rn = 1
        LEFT JOIN base AS b
            ON  b.contact_no = n.contact_no
            AND b.rn = 1
        -- Phase 1 event rule as at d = campaign_year_start (ASM-020).
        LEFT JOIN Layercake.silv_ref_membership_grade AS mg
            ON mg.grade_name = CASE WHEN b.election_date <= c.campaign_year_start THEN 'Qualified'
                                    WHEN b.enrolment_date IS NOT NULL THEN 'Candidate'
                                    ELSE 'N/A' END
        LEFT JOIN Layercake.silv_ref_membership_status AS ms
            ON ms.status_name = CASE WHEN b.election_date <= c.campaign_year_start
                                     THEN CASE WHEN b.retirement_date <= c.campaign_year_start THEN 'Retired'
                                               ELSE 'Practising' END
                                     ELSE 'N/A' END;

        BEGIN TRANSACTION;

        DELETE t
        FROM Layercake.silv_paid_amount_no_event AS t
        WHERE NOT EXISTS (SELECT 1 FROM #stage AS s
                          WHERE s.contact_no = t.contact_no
                            AND s.campaign_year = t.campaign_year);
        SET @del = @@ROWCOUNT;

        -- contact_no compares as bytes, so a case-only change still lands.
        UPDATE t
        SET contact_no                  = s.contact_no,
            paid_amount_gbp             = s.paid_amount_gbp,
            paid_bad_debt_write_off_gbp = s.paid_bad_debt_write_off_gbp,
            payment_method_id           = s.payment_method_id,
            payer_type_id               = s.payer_type_id,
            concession_type_id          = s.concession_type_id,
            country_id                  = s.country_id,
            local_group_id              = s.local_group_id,
            contact_country_id          = s.contact_country_id,
            grade_id                    = s.grade_id,
            membership_status_id        = s.membership_status_id,
            load_id                     = @log_id,
            updated_at                  = @now
        FROM Layercake.silv_paid_amount_no_event AS t
        INNER JOIN #stage AS s
            ON  s.contact_no = t.contact_no
            AND s.campaign_year = t.campaign_year
        WHERE EXISTS (SELECT CAST(s.contact_no AS varbinary(400)), s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp,
                             s.payment_method_id, s.payer_type_id, s.concession_type_id, s.country_id,
                             s.local_group_id, s.contact_country_id, s.grade_id, s.membership_status_id
                      EXCEPT
                      SELECT CAST(t.contact_no AS varbinary(400)), t.paid_amount_gbp, t.paid_bad_debt_write_off_gbp,
                             t.payment_method_id, t.payer_type_id, t.concession_type_id, t.country_id,
                             t.local_group_id, t.contact_country_id, t.grade_id, t.membership_status_id);
        SET @upd = @@ROWCOUNT;

        INSERT INTO Layercake.silv_paid_amount_no_event
            (contact_no, campaign_year, paid_amount_gbp, paid_bad_debt_write_off_gbp, payment_method_id, payer_type_id,
             concession_type_id, country_id, local_group_id, contact_country_id, grade_id, membership_status_id,
             load_id, created_at, updated_at)
        SELECT s.contact_no, s.campaign_year, s.paid_amount_gbp, s.paid_bad_debt_write_off_gbp, s.payment_method_id,
               s.payer_type_id, s.concession_type_id, s.country_id, s.local_group_id, s.contact_country_id,
               s.grade_id, s.membership_status_id, @log_id, @now, @now
        FROM #stage AS s
        WHERE NOT EXISTS (SELECT 1 FROM Layercake.silv_paid_amount_no_event AS t
                          WHERE t.contact_no = s.contact_no
                            AND t.campaign_year = s.campaign_year);
        SET @ins = @@ROWCOUNT;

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
