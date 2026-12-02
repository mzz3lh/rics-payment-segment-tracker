-- Gold fact of the paid amount no Join, Renewal or Readmission event carries, one row per
-- contact-year, copied from silv_paid_amount_no_event (REQ-029, REQ-030, ADR-018).
-- No foreign keys are declared, as on the segment columns of fact_membership_events.
CREATE TABLE Layercake.fact_paid_amount_no_event
(
    contact_no                  nvarchar(200) NOT NULL,
    campaign_year               int           NOT NULL,
    payment_method_id           int           NOT NULL,
    payer_type_id               int           NOT NULL,
    concession_type_id          int           NOT NULL,
    country_id                  int           NOT NULL,
    local_group_id              int           NOT NULL,
    contact_country_id          int           NOT NULL,
    grade_id                    int           NOT NULL,
    membership_status_id        int           NOT NULL,
    paid_amount_gbp             decimal(19,4) NOT NULL,
    paid_bad_debt_write_off_gbp decimal(19,4) NOT NULL,
    load_id                     bigint        NOT NULL,
    created_at                  datetime2(3)  NOT NULL CONSTRAINT DF_Layercake_fact_paid_amount_no_event_created_at DEFAULT SYSDATETIME(),
    updated_at                  datetime2(3)  NOT NULL CONSTRAINT DF_Layercake_fact_paid_amount_no_event_updated_at DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Layercake_fact_paid_amount_no_event PRIMARY KEY CLUSTERED (contact_no, campaign_year)
);
