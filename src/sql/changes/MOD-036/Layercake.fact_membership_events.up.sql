-- REQ-029, REQ-030 (RULE-196, RULE-200): copied from silver by
-- usp_load_fact_membership_events_segments. Existing rows hold null until the next run.
ALTER TABLE Layercake.fact_membership_events ADD paid_bad_debt_write_off_gbp decimal(19, 4) NULL;
ALTER TABLE Layercake.fact_membership_events ADD amount_campaign_year int NULL;
