CREATE TABLE Layercake.brnz_subs_payment
(
    rec_id         bigint        NOT NULL,
    contact_no     nvarchar(20)  NOT NULL,
    campaign_year  int           NULL,
    trans_date     date          NULL,
    trans_date_adj date          NULL,
    invoice        nvarchar(20)  NULL,
    payment_status varchar(36)   NULL,
    subs_paid_gbp  numeric(38,6) NULL,
    _loaded_at     datetime2(3)  NOT NULL CONSTRAINT DF_Layercake_brnz_subs_payment__loaded_at DEFAULT SYSDATETIME(),
    _updated_at    datetime2(3)  NOT NULL CONSTRAINT DF_Layercake_brnz_subs_payment__updated_at DEFAULT SYSDATETIME(),
    _is_deleted    bit           NOT NULL CONSTRAINT DF_Layercake_brnz_subs_payment__is_deleted DEFAULT 0,
    _deleted_at    datetime2(3)  NULL,
    CONSTRAINT PK_Layercake_brnz_subs_payment PRIMARY KEY CLUSTERED (rec_id)
);

-- Serves the contact-year sum of the paid amount (MOD-034).
CREATE NONCLUSTERED INDEX IX_brnz_subs_payment_contact_no_campaign_year
    ON Layercake.brnz_subs_payment (contact_no, campaign_year)
    INCLUDE (subs_paid_gbp, _is_deleted);
