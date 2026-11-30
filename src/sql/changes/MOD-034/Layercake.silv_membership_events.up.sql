-- REQ-028 (RULE-185, RULE-188): the paid amount beside the invoiced amount, written by
-- usp_load_silv_membership_events_segments. Existing rows hold null until the next run.
ALTER TABLE Layercake.silv_membership_events ADD paid_amount_gbp decimal(19, 4) NULL;
