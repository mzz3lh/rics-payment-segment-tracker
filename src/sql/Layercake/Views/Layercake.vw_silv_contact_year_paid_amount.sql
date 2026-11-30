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
====================================================================*/
CREATE OR ALTER VIEW Layercake.vw_silv_contact_year_paid_amount
AS
SELECT p.contact_no,
       p.campaign_year,
       CAST(ISNULL(SUM(p.subs_paid_gbp), 0) AS numeric(38,6)) AS paid_amount_gbp
FROM Layercake.brnz_subs_payment AS p
WHERE p._is_deleted = 0
  AND p.campaign_year IS NOT NULL
GROUP BY p.contact_no,
         p.campaign_year;
