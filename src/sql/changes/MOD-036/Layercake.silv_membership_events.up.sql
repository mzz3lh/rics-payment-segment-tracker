-- REQ-029, REQ-030: written by usp_load_silv_membership_events_segments from
-- silv_event_amount. Existing rows hold null until the next run.
ALTER TABLE Layercake.silv_membership_events ADD paid_bad_debt_write_off_gbp decimal(19, 4) NULL;
ALTER TABLE Layercake.silv_membership_events ADD amount_campaign_year int NULL;
