-- REQ-028 (ADR-017): the contact-year's paid amount on the amount event, null elsewhere.
-- Rows stored before deployment hold null until the next event amount load.
ALTER TABLE Layercake.silv_event_amount ADD paid_amount_gbp decimal(19,4) NULL;
