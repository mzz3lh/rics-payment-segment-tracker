-- REQ-030 (RULE-199, RULE-200): the Bad Debt Write Off part of the carrying event's
-- paid amount. Existing rows hold null until the next run.
ALTER TABLE Layercake.silv_event_amount ADD paid_bad_debt_write_off_gbp decimal(19,4) NULL;
