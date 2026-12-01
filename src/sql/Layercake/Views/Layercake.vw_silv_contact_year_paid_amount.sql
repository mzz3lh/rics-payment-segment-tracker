/*====================================================================
    Layercake.vw_silv_contact_year_paid_amount
    Silver layer - brnz_subs_payment -> paid amount per contact and
    Campaign Year (REQ-028, RULE-184, RULE-189, ADR-017)
    One row per contact-year with at least one live row and a Campaign
    Year. subs_paid_gbp is summed as the source gives it, at full source
    precision: no floor at 0, no Trans Date filter (as at the load), no
    special treatment of fully credited or Bad Debt Write Off rows. A NULL
    value adds nothing, so rows that are all NULL give 0, not NULL.
    Rows with no Campaign Year are carried by no event (RULE-187, Q-075).
    MOD-036 (REQ-030, RULE-199): paid_bad_debt_write_off_gbp is the part
    of paid_amount_gbp from rows whose payment_status is 'Bad Debt Write
    Off' as the database collation compares it (case and trailing spaces
    ignored), 0 where there are none. A mixed year is split row by row;
    paid_amount_gbp still includes those rows. There is no flag.
====================================================================*/
CREATE OR ALTER VIEW Layercake.vw_silv_contact_year_paid_amount
AS
SELECT p.contact_no,
       p.campaign_year,
       CAST(ISNULL(SUM(p.subs_paid_gbp), 0) AS numeric(38,6)) AS paid_amount_gbp,
       CAST(ISNULL(SUM(CASE WHEN p.payment_status = 'Bad Debt Write Off' THEN p.subs_paid_gbp END), 0)
            AS numeric(38,6)) AS paid_bad_debt_write_off_gbp
FROM Layercake.brnz_subs_payment AS p
WHERE p._is_deleted = 0
  AND p.campaign_year IS NOT NULL
GROUP BY p.contact_no,
         p.campaign_year;
