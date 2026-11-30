-- REQ-028 (RULE-190): additive measure copied from silver by
-- usp_load_fact_membership_events_segments. Existing rows hold null until the next run.
ALTER TABLE Layercake.fact_membership_events ADD paid_amount_gbp decimal(19, 4) NULL;
