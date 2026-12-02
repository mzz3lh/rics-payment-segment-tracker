CREATE OR ALTER PROCEDURE Layercake.usp_report_paid_amount_reconciliation
    @as_of_date date = NULL
AS
/*
    Read-only reconciliation of the paid amount by Campaign Year for report owners
    (REQ-032, RULE-205 to RULE-207, Q-080 answered by ASM-019).
    - @as_of_date is the standard report parameter (ADR-003) and is ignored: the report always
      shows bronze and gold as they stand.
    - Years: every non-null Campaign Year in live brnz_subs_payment, or in gold (a
      fact_paid_amount_no_event row, or an event with a non-null paid_amount_gbp and that
      amount_campaign_year), as usp_check_gold_paid_amount defines them, so a year held only in
      gold is visible (AC-032-02).
    - source_as_landed / bad_debt_write_off: each contact-year of vw_silv_contact_year_paid_amount
      cast to decimal(19,4), as usp_load_silv_event_amount stores it, then summed by year; the
      yearly total is never rounded instead, so RULE-207 holds exactly after a passing check.
    - carried_on_events: fact_membership_events.paid_amount_gbp by amount_campaign_year.
    - carried_by_no_event: fact_paid_amount_no_event.paid_amount_gbp by campaign_year.
    - Each is 0 where the year has nothing.
    - One more row with campaign_year NULL when live bronze holds rows with no Campaign Year: their
      subs_paid_gbp summed and cast to decimal(19,4) in source_as_landed, NULL in the other three.
    Aggregates only, never a contact column (RULE-066); writes nothing, not even etl_run_log; reads
    Layercake objects only, so it needs no permission on the Subs or Ext sources (RULE-206).
*/
BEGIN
    SET NOCOUNT ON;

    WITH by_year AS (
        SELECT
            pa.campaign_year,
            CAST(CAST(pa.paid_amount_gbp AS decimal(19, 4)) AS decimal(38, 4)) AS source_amount,
            CAST(0 AS decimal(38, 4)) AS events_amount,
            CAST(0 AS decimal(38, 4)) AS no_event_amount,
            CAST(CAST(pa.paid_bad_debt_write_off_gbp AS decimal(19, 4)) AS decimal(38, 4)) AS bad_debt_amount
        FROM Layercake.vw_silv_contact_year_paid_amount AS pa

        UNION ALL

        SELECT
            fe.amount_campaign_year,
            0,
            fe.paid_amount_gbp,
            0,
            0
        FROM Layercake.fact_membership_events AS fe
        WHERE fe.amount_campaign_year IS NOT NULL
            AND fe.paid_amount_gbp IS NOT NULL

        UNION ALL

        SELECT
            ne.campaign_year,
            0,
            0,
            ne.paid_amount_gbp,
            0
        FROM Layercake.fact_paid_amount_no_event AS ne
    ),

    year_rows AS (
        SELECT
            CAST(y.campaign_year AS int) AS campaign_year,
            CAST(SUM(y.source_amount) AS decimal(19, 4)) AS source_as_landed,
            CAST(SUM(y.events_amount) AS decimal(19, 4)) AS carried_on_events,
            CAST(SUM(y.no_event_amount) AS decimal(19, 4)) AS carried_by_no_event,
            CAST(SUM(y.bad_debt_amount) AS decimal(19, 4)) AS bad_debt_write_off
        FROM by_year AS y
        GROUP BY y.campaign_year
    ),

    no_year_row AS (
        SELECT
            CAST(NULL AS int) AS campaign_year,
            CAST(ISNULL(SUM(p.subs_paid_gbp), 0) AS decimal(19, 4)) AS source_as_landed,
            CAST(NULL AS decimal(19, 4)) AS carried_on_events,
            CAST(NULL AS decimal(19, 4)) AS carried_by_no_event,
            CAST(NULL AS decimal(19, 4)) AS bad_debt_write_off
        FROM Layercake.brnz_subs_payment AS p
        WHERE p._is_deleted = 0
            AND p.campaign_year IS NULL
        HAVING COUNT(*) > 0
    )

    SELECT
        yr.campaign_year,
        yr.source_as_landed,
        yr.carried_on_events,
        yr.carried_by_no_event,
        yr.bad_debt_write_off
    FROM year_rows AS yr

    UNION ALL

    SELECT
        nyr.campaign_year,
        nyr.source_as_landed,
        nyr.carried_on_events,
        nyr.carried_by_no_event,
        nyr.bad_debt_write_off
    FROM no_year_row AS nyr

    ORDER BY campaign_year;
END;
