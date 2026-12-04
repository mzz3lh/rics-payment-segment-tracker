# Data lineage: RICS Payment Segment Tracker

## Sources

The solution reads objects that other systems own and maintain. It never creates, changes or writes to them; any change one would need goes to its owner. So far it reads the following:

| Source | What it holds | Read by |
|---|---|---|
| Subs.tblSubsInvoices | Subscription invoices, one row per invoice, from Campaign Year 2022 onward, with payment method, currency, amounts, credits, payment status and concession flags | Layercake.usp_load_brnz_subs_invoice (landed in brnz_subs_invoice); Layercake.usp_load_brnz_subs_invoice_line (to decide which transaction rows are in scope) |
| synapse_fo.CUSTTRANS_RICS | Customer transaction rows, one row per ledger distribution of each transaction (one per posting type and ledger account string, as confirmed from real data on 2026-11-11, Q-021): invoice rows with item codes (productcode) and posting types, credits and payments | Layercake.usp_load_brnz_subs_invoice_line (landed in brnz_subs_invoice_line); Layercake.usp_profile_custtrans_grain |
| Subs.vwCorpSubscriptions | Corporate scheme subscriptions, one row per subscription user (as confirmed on 2026-11-18, Q-033), so a contact, scheme and Campaign Year can appear on several rows: the contact, scheme and Campaign Year, with each subscription's 'Sub Status' and each subscription user's 'Sub User Status', 'Sub User Created Date' and 'Round'. The Campaign Year comes from the subscription's licence key in the CRM system and is missing where that key is not yet set | Layercake.usp_load_brnz_corporate_subscription (landed in brnz_corporate_subscription, one row per contact, scheme and Campaign Year since MOD-024, leaving out rows with no Campaign Year since MOD-025); Layercake.usp_profile_corp_subscription_status |
| CE.vwConcessionType | The concession reference (assumed, Q-008): one row per concession type, with its name, discount, product number, state and whether it is perpetual | Layercake.usp_load_brnz_concession (landed in brnz_concession) |
| Subs.vwSubsMemberStatuses | Member invoice statuses, one row per contact and Campaign Year. Phase 1 already lands its Member Invoice Position, Renewal Date and Renewal Date Adj; the solution now also lands 'Inv Total Amount' (the contact-year's invoiced total in GBP) and 'Retired Concession' | The Phase 1 load Layercake.usp_load_brnz_subs_status (landed in brnz_subs_status), changed by MOD-017 |
| CE.vwCorporateSchemes | The CRM's corporate schemes, with one row per scheme subscription user: the scheme's subscription number (apuk_subscriptionnumber), the account it is held on behalf of (apuk_onbehalfoforganisationid) and that firm's account number and name (AccountNumber, AccountName) | Layercake.usp_report_employer_scheme_coverage, Layercake.usp_report_employer_source_agreement and Layercake.usp_report_top_employers |
| CE.vwContact | The CRM's contact records, including each contact's parent account (ParentCustomerId) and what kind of record that parent is (ParentCustomerIdType) | The same three employer reports |
| CE.vwAccount | The CRM's accounts, with each account's number and name | Layercake.usp_report_top_employers |
| Subs.vwSubsPayments | Subscription payments, one row per payment row identified by its 'Rec ID', for Campaign Year 2022 onward: the contact ('Contact No'), the Campaign Year of the settled invoice, the transaction date and adjusted transaction date, the invoice, its payment status and the subscription amount paid in GBP ('Subs Paid GBP'). The Campaign Year can be missing | Layercake.usp_load_brnz_subs_payment (landed in brnz_subs_payment, MOD-033), which since MOD-035 runs in the run procedure with the other bronze loads |

The two profiles and the three employer reports read their sources directly and keep nothing. The bronze loads copy their sources into the bronze tables without changing any value.

Since MOD-024 the corporate subscription load does not land every source row. Where Subs.vwCorpSubscriptions has several rows for one contact, scheme and Campaign Year, it lands one of them, chosen in a fixed order: the copy whose two statuses are both 'Active' (assumed, Q-027), then the latest Sub User Created Date, then the highest Round number, then a fixed tie-break on the landed values (RULE-128). The copy landed is copied unchanged, column by column, as the mapping below describes; the other copies are not landed, and their number is recorded on every run (see the Data quality guide). 'Sub User Created Date' and 'Round' are read only to make this choice and are not landed. So where the mapping below says that all rows of the source are landed, read it as one row for each contact, scheme and Campaign Year (see the Architecture and data model document and Known limitations).

Since MOD-025 the corporate subscription load also leaves out every source row whose 'Sub Campaign Year' is missing. Such a row is not landed and does not stop the load; its Campaign Year is never worked out or guessed from any other value, it plays no part in the choice between repeated rows, and the number of such rows is recorded on every run, 0 when there are none (RULE-134, RULE-135; see the Data quality guide). When the source later gives the row a Campaign Year, the next run lands it like any other (RULE-138). A row with no contact number or no scheme number still stops the load (RULE-137). So where the mapping below says that the Sub Campaign Year must be present, read it as: a row without one is set aside and counted, not landed (see Known limitations).

The Subs payments load (MOD-033) lands every row of Subs.vwSubsPayments, one row per 'Rec ID', including a row with no Campaign Year, and copies only the eight columns the requirement names ('Rec ID', 'Contact No', 'Campaign Year', 'Trans Date', 'Trans Date Adj', 'Invoice', 'Payment Status' and 'Subs Paid GBP') without changing any value; the view's other columns are not landed (RULE-183). As delivered by MOD-033, no run called this load and nothing in silver or gold read the table; MOD-034 carries the paid amount onto the events and MOD-035 adds the load to the run procedure (see the paid amount below).

The payment method list (MOD-003) and the payer type list (MOD-004) are not read from any source: each is a fixed list put in place by its migration, and each dimension is copied from its list. The line-type mapping and the currency list (MOD-005) are filled from the bronze invoice tables, and the concession type list (MOD-006) from the concession bronze table, not read from a source directly. The concession type list's four starting rows (the three reserved values and 'No concession') are put in place by its migration.

The member-year attributes (MOD-007) read no source directly. They are worked out from the bronze tables and lists above, and from three Phase 1 Layercake tables, which they read and never change:

| Phase 1 table | What the attributes take from it |
|---|---|
| Layercake.silv_membership_events | The contacts, and each contact's first-event year (the earliest Campaign Year of their events) |
| Layercake.silv_payment_events | The Phase 1 paid positions: a row for a contact and Campaign Year means the contact has a paid position that year |
| Layercake.ref_campaign_year_config | The Campaign Years, and the start and end dates that decide the current Campaign Year |

The segment anomalies (MOD-008) also read no source directly. They are worked out from each contact-year's segment invoice, as recorded on the member-year attributes, together with the bronze invoice, invoice line and corporate subscription tables and the concession type list, and are written to the Phase 1 anomaly table, Layercake.silv_data_anomaly.

The derived retirement date (MOD-018) reads no source directly either. It is worked out from the Phase 1 member status table, Layercake.brnz_subs_status, which the Phase 1 run fills from Subs.vwSubsMemberStatuses in its bronze step. It replaces the hand-entered retirement date, apuk_retirementdate, which Phase 1 took from the CRM membership record landed in Layercake.brnz_rics_record. That value is still landed in brnz_rics_record, but no longer feeds the member base.

The event amounts (MOD-010) read no source directly either. Each event's amount and amount status come from the member invoice statuses in Layercake.brnz_subs_status ('Inv Total Amount' and the Member Invoice Position), never from the invoices. The events come from the Phase 1 event table, Layercake.silv_membership_events, and a Join's amount Campaign Year from the Phase 1 paid positions in Layercake.silv_payment_events. The pairing of events with invoices, for the invoice checks only, uses the eligible invoices in Layercake.vw_silv_eligible_invoice.

The invoice anomalies (MOD-011) read no source directly either. They are worked out from the pairing held in the event amounts table, Layercake.silv_event_amount, the eligible invoices in Layercake.vw_silv_eligible_invoice, the invoices' own lines in the bronze invoice tables with their line types from the line-type mapping, and the Campaign Year start dates in the Phase 1 table Layercake.ref_campaign_year_config, and are written to the Phase 1 anomaly table, Layercake.silv_data_anomaly. They never read an event amount.

The segments and amounts on the events (MOD-012) read no source directly either. They are copied from the member-year attributes and the event amounts table onto the Phase 1 event table, Layercake.silv_membership_events, with a Join's segment year taken from the Phase 1 paid positions in Layercake.silv_payment_events, and from there onto the gold event fact, Layercake.fact_membership_events.

The retirement comparison (MOD-013) reads no source directly either, and keeps nothing. It counts the Phase 1 paid positions in Layercake.silv_payment_events, using each position's concession from the member-year attributes and the concession type list, the derived retirement date view, and the Campaign Year end dates in Layercake.ref_campaign_year_config. It does not read the member base or apuk_retirementdate.

The employer findings (MOD-014) read the three CRM views above directly, together with the Phase 1 paid positions in Layercake.silv_payment_events, the payer type on the member-year attributes and the corporate subscriptions in Layercake.brnz_corporate_subscription; the top-employers report also reads the Campaign Years in Layercake.ref_campaign_year_config. They keep nothing: as RULE-059 requires, no employer data is landed in or added to any Layercake table.

The daily count adjustment history and the as-known-at queries (MOD-021) read no source directly either. Each row of the adjustment history, Layercake.silv_daily_count_adjustment, describes one cell of the Phase 1 daily detail table, Layercake.silv_daily_count_detail: its date and grain columns are copied from that cell, its run identifier is the run that changed it (from the load log, Layercake.etl_run_log), and each of its seven change columns is the cell's new figure minus its old one for that measure, with a missing cell counting as 0 (RULE-112, RULE-113). MOD-021 itself writes nothing to the table; since MOD-022 the daily count load writes it. The detail as-known-at function reads silv_daily_count_detail and the adjustment history; the summary function adds up the detail function's figures to date, region and grade; and the review view reads the adjustment history only. None of them changes anything.

The daily count correction (MOD-022) reads no source directly either. The daily count load, Layercake.usp_load_silv_daily_count, reads the same Phase 1 tables as before and works out each day's counts from them with the unchanged Phase 1 rule. As confirmed from the Phase 1 code (Q-052), these are its inputs and the columns it uses:

| Phase 1 table | Columns the daily count uses |
|---|---|
| Layercake.silv_member_state_ranges | contact_no, valid_from, valid_to, grade, region |
| Layercake.silv_member_profile | contact_no, country_id, gender_id, retirement_date |
| Layercake.silv_payment_events | contact_no, campaign_year, renewal_date_adj |
| Layercake.silv_membership_events | contact_no, campaign_year, event_type, event_date (and event_id, only to break ties in a way that cannot change a figure) |
| Layercake.ref_date_spine | date, campaign_year, campaign_quarter |
| Layercake.ref_campaign_year_config | campaign_year, campaign_year_start, campaign_year_end |
| Layercake.silv_ref_membership_status | id, status_name |

It writes Layercake.silv_daily_count_detail, Layercake.silv_daily_count and the loaded dates in Layercake.etl_daily_count_loaded, as in Phase 1, but only where figures differ. Since MOD-022 it also writes one adjustment history row for each cell of a date already loaded whose figures it changes, with that run's identifier and its daily count step's load log entry; the record of the inputs it applied, in Layercake.etl_daily_count_input_basis (a fingerprint of each contact's rows in the first four tables, over the columns above other than event_id, with the earliest date they can affect, and a fingerprint of each of the three reference tables); and the applied time on the open rows of Layercake.etl_daily_count_pending_rebuild that its correction covered. The segment and amount columns of the event tables are not among its inputs, so a change to them alone changes no daily count and writes no adjustment row.

Since MOD-028 the daily count also reads the member-year attributes, Layercake.silv_member_year_attributes (contact_no, campaign_year, payment_method_id, payer_type_id and concession_type_id): each member's day takes the payment method, payer type and concession type of the member's attributes row for the Campaign Year of that day, as held, carried or not, or 0 Unknown where there is no such row (RULE-156). These become part of the grain of the silver daily detail and of the adjustment history, and a change to them makes the member a changed member (RULE-155, RULE-160). Since MOD-029 the daily run runs the daily count after the run procedure, so it reads the member-year attributes that the run procedure loaded earlier in the same run (RULE-158). The gold daily fact load, Layercake.usp_load_fact_daily_member_count_detail, then copies each silver daily detail cell to the gold daily fact, Layercake.fact_daily_member_count_detail, whose grain is date, country, gender, membership grade, membership status, payment_method_id, payer_type_id and concession_type_id; the last three are copied from silver and equal the keys of dim_payment_method, dim_payer_type and dim_concession_type (RULE-164). Any report that reads the gold daily fact for figures at the level before MOD-028 must add up over those three columns (RULE-167).

The paid amount (MOD-034, MOD-035) reads no source directly either. Its source is 'Subs Paid GBP' in Subs.vwSubsPayments, as landed unchanged in Layercake.brnz_subs_payment (subs_paid_gbp). The view Layercake.vw_silv_contact_year_paid_amount adds up subs_paid_gbp over the live rows of each contact and Campaign Year, as the source gives them (RULE-184); rows with no Campaign Year belong to no contact-year. The event amount load, Layercake.usp_load_silv_event_amount, puts each contact-year's amount, as paid_amount_gbp, on the same event that carries the invoiced amount for that contact and amount Campaign Year, alongside the invoiced amount and never in its place (RULE-185). The paid amount is never taken from Subs.vwSubsMemberStatuses, the invoices or the invoice lines, and the invoiced amounts and amount status are unchanged (RULE-188). The silver event column load copies paid_amount_gbp to Layercake.silv_membership_events, and the gold event column load copies it to Layercake.fact_membership_events (RULE-190). A contact-year with payments but no Join, Renewal or Readmission event in that amount Campaign Year, and a payment row with no Campaign Year, are carried by no event (RULE-187, see Known limitations). The amount is as at the load: it includes every row the source holds when the run reads it, whatever its dates, and a later payment, reversal or correction changes it in place on the next run, with no history of earlier amounts kept (RULE-189; working answer awaiting review, Q-073). Since MOD-035 the Subs payments load runs in the run procedure, with the other bronze loads and before the event amount load, so every daily run lands the payments before the event amounts read them (RULE-183). Since MOD-035 the last full year totals report, Layercake.usp_report_last_full_year_totals, also reads the paid amount, in two more measure rows with no category (RULE-191):

| Measure | Worked out from |
|---|---|
| paid_amount_gbp_total | The sum of paid_amount_gbp over the last full Campaign Year's Join, Renewal and Readmission events in Layercake.silv_membership_events, grouped by each event's own Campaign Year, as the invoiced totals are; empty when there is nothing to add |
| paid_amount_gbp_no_event_total | The sum of the paid amounts in Layercake.vw_silv_contact_year_paid_amount of that Campaign Year's contact-years that have no row in the event amounts table, Layercake.silv_event_amount, for that contact and amount Campaign Year; empty when there are none |

Payment rows with no Campaign Year are in neither measure. The paid amount is not a daily count input, so a change to it changes no daily count and writes no adjustment row (AC-028-17).

The paid amount in gold (MOD-036 to MOD-038) reads no source directly either. It builds on the paid amount above so that, for every Campaign Year, the paid amount in gold adds up to the Subs payments landed for that year, the amount that no event carries included (REQ-029 to REQ-032). These rules rest on working answers awaiting Mike's end review (Q-076 to Q-081, see Known limitations).

- **Bad Debt Write Off part (MOD-036).** The contact-year view also gives each contact-year's paid_bad_debt_write_off_gbp: the sum of subs_paid_gbp over its live rows whose payment_status is 'Bad Debt Write Off', 0.00 where there are none. A contact-year that mixes Bad Debt Write Off with other payments is split row by row, its paid amount still includes the Bad Debt Write Off rows, and there is no flag (RULE-199, assumed, Q-078). The event amount load puts it on the same event that carries the paid amount, rounded to four decimal places as the paid amount is and empty wherever the paid amount is empty, and the two event column loads copy it to Layercake.silv_membership_events and Layercake.fact_membership_events (RULE-200). Default totals keep it; a report leaves it out by subtracting it (RULE-201).
- **Amount Campaign Year (MOD-036).** Both event tables also carry amount_campaign_year, copied from the event amounts table: the Campaign Year an event's amounts belong to, set on every Join, Renewal and Readmission and empty on every Change and Lapse. For a Join it is the Campaign Year of the contact's first paid position, which can be later than the Join's own Campaign Year (RULE-196, assumed, Q-081).
- **Paid amount on no event (MOD-037).** The silver table Layercake.silv_paid_amount_no_event, loaded by Layercake.usp_load_silv_paid_amount_no_event, holds one row per contact and Campaign Year whose paid amount no Join, Renewal or Readmission carries, and the gold fact Layercake.fact_paid_amount_no_event, loaded by Layercake.usp_load_fact_paid_amount_no_event, copies it by contact and Campaign Year (ADR-018). Its grain is the contact and Campaign Year, and it is mapped as follows:

| Source | Target (silver table, copied to the gold fact) | Note |
|---|---|---|
| vw_silv_contact_year_paid_amount contact_no and campaign_year | contact_no and campaign_year | Only the contact-years that have no row in silv_event_amount for that contact and amount Campaign Year, read as the event amount load left it earlier in the same run; never decided from the amount status or from an empty paid amount. A contact-year whose rows net to 0 is a row, with 0.00; payment rows with no Campaign Year are not held (RULE-193). campaign_year is a key of dim_campaign_year |
| vw_silv_contact_year_paid_amount paid_amount_gbp and paid_bad_debt_write_off_gbp | paid_amount_gbp and paid_bad_debt_write_off_gbp | Each rounded per contact-year to four decimal places, as on the events; never empty (RULE-194, RULE-200) |
| silv_member_year_attributes payment_method_id, payer_type_id and concession_type_id, for the contact and Campaign Year | The same three columns | Carried values count as the value; 0 Unknown where there is no attributes row. Keys of dim_payment_method, dim_payer_type and dim_concession_type (RULE-195, assumed, Q-077) |
| vw_silv_contact_local_group country_id, local_group_id and contact_country_id | The same three columns | As the events take them, or the reserved 0 rows where the member is not in the view. In gold, country_id is set as on the gold event fact, so that reports reach the region of the member's local group through dim_country; local_group_id is a key of dim_local_group, and contact_country_id of dim_country (RULE-195, ADR-015) |
| silv_member_base enrolment_date, election_date and retirement_date (the derived retirement date), with ref_campaign_year_config campaign_year_start | grade_id and membership_status_id | As the Phase 1 events load sets them for an event dated 1 October of the Campaign Year (Q-082): Qualified when elected by then, otherwise Candidate when enrolled, otherwise N/A; Retired or Practising only when elected by then, otherwise N/A. The reserved 0 rows where the member has no member base row. Keys of dim_membership_grade and dim_membership_status (RULE-195, assumed, Q-077) |

Gender, event type, assessment route, RPQ variant and HPB are not keys of the fact (RULE-195, see Known limitations). No row is added to the event tables. So the gold paid amount for a Campaign Year is the paid amount on the events in Layercake.fact_membership_events whose amount_campaign_year it is, plus the paid amount in Layercake.fact_paid_amount_no_event for that campaign_year, and it equals the live Subs payments landed for that year, each contact-year taken at four decimal places; adding up the events by their own Campaign Year does not give this figure where a Join's amount Campaign Year differs from its own (RULE-196). Payment rows with no Campaign Year are in neither gold fact. The gold paid amount check compares the two in every daily run (MOD-037, see the Runbook).

- **Paid amount reconciliation (MOD-038).** The read-only report Layercake.usp_report_paid_amount_reconciliation reads only Layercake objects: the contact-year view (and so brnz_subs_payment), brnz_subs_payment for the rows with no Campaign Year, and the two gold facts. It keeps nothing and returns totals by Campaign Year only, with no contact column (RULE-205, RULE-206):

| Column | Worked out from |
|---|---|
| campaign_year | One row for every Campaign Year found in the live rows of brnz_subs_payment or in gold (a row of fact_paid_amount_no_event, or an event in fact_membership_events with a paid amount and that amount_campaign_year), so a year held only in gold is shown; plus one row with no Campaign Year when live rows of brnz_subs_payment have none |
| source_as_landed | The Subs payments of the year as landed: each contact-year's paid amount from the contact-year view, rounded to four decimal places as gold stores it, then added up by year. On the row with no Campaign Year, the subs_paid_gbp of the live rows with no Campaign Year |
| carried_on_events | The sum of fact_membership_events.paid_amount_gbp over the events with that amount_campaign_year |
| carried_by_no_event | The sum of fact_paid_amount_no_event.paid_amount_gbp for that campaign_year |
| bad_debt_write_off | The Bad Debt Write Off part of source_as_landed: each contact-year's paid_bad_debt_write_off_gbp from the contact-year view, rounded in the same way, added up by year |

Each amount is 0.00 where the year has nothing in that column, and on the row with no Campaign Year the last three columns are empty. After a run whose gold paid amount check passed, source_as_landed equals carried_on_events plus carried_by_no_event on every row with a Campaign Year (RULE-207).

<!-- evidence: PROJECT_STANDARDS.md#Objects owned by other systems (external); docs/sources/external_catalogue.json#Subs.tblSubsInvoices; docs/sources/external_catalogue.json#synapse_fo.CUSTTRANS_RICS; docs/sources/external_catalogue.json#Subs.vwCorpSubscriptions; docs/sources/external_catalogue.json#CE.vwConcessionType; docs/sources/external_catalogue.json#Subs.vwSubsMemberStatuses; docs/specs/SPEC-001.json#Invoice source coverage; docs/sources/external/synapse_fo/synapse_fo.CUSTTRANS_RICS.sql#PostingType_Description; docs/specs/SPEC-001.json#Q-021; docs/specs/SPEC-001.json#Profiling of real data (Q-021, 2026-11-11) shows CUSTTRANS_RICS is at ledger-distribution grain; docs/answers.md#Invoice line grain (approved by Mike by merging this PR, 2026-11-11); docs/design/MP-001.json#count-only procedures over the external sources; docs/dev/CN-MOD-001.json#Neither writes anything; docs/specs/SPEC-001.json#REQ-002; docs/specs/SPEC-001.json#RULE-004; docs/specs/SPEC-001.json#RULE-103; docs/design/DES-001.json#Existing Phase 1 landing of Subs.vwSubsMemberStatuses, one row per ([Contact No.], [Campaign Year]); docs/design/DES-001.json#Its key, its existing columns (Contact No., Campaign Year, Member Invoice Position, Renewal Date, Renewal Date Adj and the audit columns); src/sql/Layercake/Procedures/Layercake.usp_load_brnz_subs_status.sql#Subs.vwSubsMemberStatuses -> Layercake.brnz_subs_status; docs/dev/CN-MOD-017.json#objects_changed; docs/dev/CN-MOD-002.json#Line scope (RULE-077) reads Subs.tblSubsInvoices directly; docs/design/DES-001.json#1:1 landing of Subs.vwCorpSubscriptions; docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions.Sub Status; docs/answers.md#Subs.vwCorpSubscriptions is at subscription-user grain (CE.vwRicsv2Subscription joined to CE.vwSubscriptionUser); docs/answers.md#Q-033 is answered: No; docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions.Sub User Created Date; docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions.Round; docs/specs/SPEC-001.json#RULE-128; docs/specs/SPEC-001.json#RULE-129; docs/design/DES-001.json#Round is never compared as text, never converted whole, and is not landed; docs/dev/CN-MOD-024.json#objects_changed; docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions takes the Campaign Year from the subscription's licence key in CRM (CE.vwRicsv2Subscription.apuk_licensekey), which is not yet set on these schemes; docs/specs/SPEC-001.json#1:1. A source row whose Sub Campaign Year is NULL is not landed (RULE-134, REQ-023).; docs/specs/SPEC-001.json#A source row with a NULL value is not landed (RULE-134). Every other row is landed under REQ-006 and RULE-128, with the value copied 1:1 to sub_campaign_year.; docs/specs/SPEC-001.json#RULE-134; docs/specs/SPEC-001.json#RULE-135; docs/specs/SPEC-001.json#RULE-137; docs/specs/SPEC-001.json#RULE-138; docs/dev/CN-MOD-025.json#Only Layercake.usp_load_brnz_corporate_subscription changes (MIG-0027); docs/design/DES-001.json#1:1 landing of CE.vwConcessionType (working default source, Q-008); docs/specs/SPEC-001.json#CE.vwConcessionType.apuk_discount; docs/specs/SPEC-001.json#CE.vwConcessionType.apuk_perpetualnonperpetual; docs/sources/external_catalogue.json#CE.vwCorporateSchemes; docs/sources/external_catalogue.json#apuk_onbehalfoforganisationid; docs/sources/external_catalogue.json#CE.vwContact; docs/sources/external/CE/CE.vwContact.sql#ParentCustomerIdType; docs/sources/external_catalogue.json#CE.vwAccount; docs/test/TCS-MOD-014.json#a scheme with several CE.vwCorporateSchemes rows (one per subscription user); docs/test/TCS-MOD-014.json#CE.vwCorporateSchemes, CE.vwContact, CE.vwAccount; docs/answers.md#CE.vwContact.ParentCustomerId to CE.vwAccount AccountNumber / name; docs/answers.md#number and name from CE.vwCorporateSchemes AccountNumber / AccountName; docs/sources/external_catalogue.json#Subs.vwSubsPayments; docs/specs/SPEC-001.json#REQ-028; docs/specs/SPEC-001.json#RULE-183; docs/specs/SPEC-001.json#The source holds Campaign Year 2022 onward only; docs/specs/SPEC-001.json#The Campaign Year of the settled invoice. A NULL lands as NULL (assumes Q-075).; docs/design/DES-001.json#It lands the eight columns the spec names, with types copied from the source, and no other source column; docs/design/DES-001.json#A row with a NULL Campaign Year is landed like any other; docs/dev/CN-MOD-033.json#objects_changed; docs/dev/CN-MOD-033.json#The load is not yet in usp_run_payment_segments (MOD-035), and nothing reads the table yet.; docs/design/MP-001.json#Builds Layercake.vw_silv_contact_year_paid_amount (RULE-184, RULE-189); docs/design/DES-001.json#Static list seeded by its migration; docs/design/DES-001.json#Reference lists: payment method and payer type are static lists seeded by their migrations; docs/design/DES-001.json#Mirrors silv_ref_payment_method into dim_payment_method; docs/design/DES-001.json#Mirrors silv_ref_payer_type into dim_payer_type; docs/design/DES-001.json#seen in live brnz_subs_invoice_line rows; docs/design/DES-001.json#(brnz_subs_invoice.inv_currency); docs/design/DES-001.json#Inserts new concession types from live brnz_concession rows; docs/dev/CN-MOD-006.json#the migration seeds 0 Unknown, -1 Unrecognised, -2 Not applicable and 1 No concession; docs/answers.md#Contact list and first-event year (RULE-011, Q-030); docs/answers.md#Phase 1 paid position (RULE-021, RULE-017); docs/answers.md#Current Campaign Year; docs/test/TCS-MOD-007.json#TC-007-050; docs/design/DES-001.json#Derives the four segment anomaly types; docs/test/TCS-MOD-008.json#SetUp fakes every table read or written; docs/test/TCS-MOD-008.json#TC-008-004; docs/test/TCS-MOD-008.json#TC-008-007; docs/test/TCS-MOD-008.json#TC-008-009; docs/test/TCS-MOD-008.json#TC-008-018; docs/design/DES-001.json#rec_id of the year's segment invoice; docs/design/DES-001.json#A new view derives each contact's retirement date from brnz_subs_status; docs/design/DES-001.json#in place of the latest brnz_rics_record row's apuk_retirementdate; docs/design/adr/ADR-005-where-the-derived-retirement-date-replaces-apuk-retirementda.md#it stays in bronze brnz_rics_record and in the reconciliation diagnostic columns; docs/design/DES-001.json#Layercake.silv_event_amount; docs/specs/SPEC-001.json#It never comes from the invoices or invoice lines; docs/specs/SPEC-001.json#Layercake.brnz_subs_status.Member Invoice Position; docs/dev/CN-MOD-010.json#a Join's = MIN(campaign_year) of the contact in silv_payment_events, else its own; docs/dev/CN-MOD-010.json#eligible invoices from vw_silv_eligible_invoice of the amount year; docs/test/TCS-MOD-010.json#Standard set-up for every test; docs/design/DES-001.json#Derives the six invoice anomaly types from the match held in silv_event_amount (invoice_rec_id, match_outcome) and from vw_silv_eligible_invoice; docs/test/TCS-MOD-011.json#Standard set-up for every test (SetUp); docs/dev/CN-MOD-011.json#The event amount is never read; docs/design/adr/ADR-004-free-readmission-window.md#reads campaign_year_start from Layercake.ref_campaign_year_config; docs/design/DES-001.json#Layercake.usp_load_silv_membership_events_segments; docs/design/DES-001.json#Layercake.usp_load_fact_membership_events_segments; docs/dev/CN-MOD-012.json#a Join uses MIN(campaign_year) in silv_payment_events for its contact, else its own year; docs/design/DES-001.json#Layercake.usp_report_retirement_comparison; docs/dev/CN-MOD-013.json#It returns one row per Campaign Year that has a silv_payment_events row; docs/dev/CN-MOD-013.json#Retired concession: the year's silv_member_year_attributes.concession_type_id joined to silv_ref_concession_type.item_code; docs/dev/CN-MOD-013.json#Derived date: read from Layercake.vw_silv_derived_retirement_date (MOD-018); docs/dev/CN-MOD-013.json#apuk_retirementdate and silv_member_base are not read.; docs/dev/CN-MOD-014.json#objects_changed; docs/dev/CN-MOD-014.json#A paid member is a silv_payment_events row; docs/test/TCS-MOD-014.json#fakes silv_payment_events, silv_member_year_attributes; docs/specs/SPEC-001.json#RULE-059; docs/specs/SPEC-001.json#RULE-112; docs/specs/SPEC-001.json#RULE-113; docs/specs/SPEC-001.json#Copy of the changed cell's grain column.; docs/specs/SPEC-001.json#Layercake.etl_run_log.run_id; docs/specs/SPEC-001.json#New value minus old value for the run (RULE-112, RULE-113). 0 where the measure did not change.; docs/dev/CN-MOD-021.json#No load writes the table yet; docs/dev/CN-MOD-021.json#It stacks the stored detail rows on top of the negated adjustments written strictly after @as_known_at; docs/dev/CN-MOD-021.json#fn_silv_daily_count_as_known_at sums the detail function by [date], region and grade; docs/dev/CN-MOD-021.json#The review view uses CROSS APPLY VALUES to give one row per non-zero measure; docs/design/DES-001.json#Layercake.vw_silv_daily_count_adjustment_review; docs/dev/CN-MOD-022.json#Q-052 confirmed from the Phase 1 code; docs/dev/CN-MOD-022.json#silv_member_state_ranges (contact_no, valid_from, valid_to, grade, region); docs/dev/CN-MOD-022.json#silv_member_profile (contact_no, country_id, gender_id, retirement_date); docs/dev/CN-MOD-022.json#silv_payment_events (contact_no, campaign_year, renewal_date_adj); docs/dev/CN-MOD-022.json#and event_id only as a tie-break that cannot change a figure, so it is left out of the fingerprint; docs/dev/CN-MOD-022.json#ref_date_spine ([date], campaign_year, campaign_quarter); docs/dev/CN-MOD-022.json#ref_campaign_year_config (campaign_year, campaign_year_start, campaign_year_end); docs/dev/CN-MOD-022.json#silv_ref_membership_status (id, status_name); docs/dev/CN-MOD-022.json#The Phase 1 derivation of a date's cells is copied unchanged into #dc_new; docs/design/MP-001.json#Each date is written as differences only; docs/design/MP-001.json#In the same batch transaction, the load writes one silv_daily_count_adjustment row per changed cell of a date already marked loaded; docs/design/DES-001.json#Layercake.etl_daily_count_input_basis; docs/dev/CN-MOD-022.json#After the last chunk: a separate transaction updates the basis and stamps open pending rows with affected_from >= start as applied.; docs/design/DES-001.json#Changes to segment and amount columns on events, and to load audit columns, are therefore not input changes (AC-019-08); docs/test/TCS-MOD-022.json#TC-022-020; docs/specs/SPEC-001.json#REQ-026; docs/specs/SPEC-001.json#RULE-155; docs/specs/SPEC-001.json#RULE-156; docs/specs/SPEC-001.json#RULE-158; docs/specs/SPEC-001.json#RULE-160; docs/specs/SPEC-001.json#RULE-164; docs/specs/SPEC-001.json#RULE-167; docs/specs/SPEC-001.json#AC-026-21; docs/specs/SPEC-001.json#Layercake.silv_member_year_attributes.payment_method_id; docs/specs/SPEC-001.json#Equals the dim_payment_method key, whose ids are copied from silv_ref_payment_method (RULE-010); docs/design/DES-001.json#From AMD-007 a contact's fingerprint also covers its silv_member_year_attributes rows (campaign_year, payment_method_id, payer_type_id and concession_type_id; docs/design/DES-001.json#since MOD-029 by usp_run_daily_load after usp_run_payment_segments (ADR-012); docs/dev/CN-MOD-029.json#usp_run_daily_load now runs, under one run_id and in this order; docs/test/TCS-MOD-029.json#TC-029-020; docs/specs/SPEC-001.json#RULE-184; docs/specs/SPEC-001.json#RULE-185; docs/specs/SPEC-001.json#RULE-187; docs/specs/SPEC-001.json#RULE-188; docs/specs/SPEC-001.json#RULE-189; docs/specs/SPEC-001.json#RULE-190; docs/specs/SPEC-001.json#RULE-191; docs/specs/SPEC-001.json#AC-028-17; docs/specs/SPEC-001.json#AC-028-18; docs/specs/SPEC-001.json#Q-073; docs/assumptions.md#ASM-017; docs/dev/CN-MOD-034.json#objects_changed; docs/dev/CN-MOD-035.json#objects_changed; src/sql/Layercake/Procedures/Layercake.usp_run_payment_segments.sql#MOD-035 (REQ-028, RULE-183): the Subs payments bronze load runs; src/sql/Layercake/Procedures/Layercake.usp_report_last_full_year_totals.sql#paid_amount_gbp_no_event_total; src/sql/Layercake/Procedures/Layercake.usp_report_last_full_year_totals.sql#Payment rows with no Campaign Year are in neither paid measure (RULE-187); docs/design/DES-001.json#'paid_amount_gbp_total' is the sum of paid_amount_gbp over the last full Campaign Year's Join, Renewal and Readmission events in silv_membership_events; docs/design/DES-001.json#paid_amount_gbp is not a column the daily derivation reads; docs/test/TCS-MOD-035.json#TC-035-005; docs/test/TCS-MOD-035.json#TC-035-007; docs/test/TCS-MOD-035.json#TC-035-012; docs/specs/SPEC-001.json#REQ-029; docs/specs/SPEC-001.json#REQ-030; docs/specs/SPEC-001.json#REQ-031; docs/specs/SPEC-001.json#REQ-032; docs/specs/SPEC-001.json#RULE-193; docs/specs/SPEC-001.json#RULE-194; docs/specs/SPEC-001.json#RULE-195; docs/specs/SPEC-001.json#RULE-196; docs/specs/SPEC-001.json#RULE-199; docs/specs/SPEC-001.json#RULE-200; docs/specs/SPEC-001.json#RULE-201; docs/specs/SPEC-001.json#RULE-205; docs/specs/SPEC-001.json#RULE-206; docs/specs/SPEC-001.json#RULE-207; docs/specs/SPEC-001.json#AC-029-10; docs/specs/SPEC-001.json#Q-076; docs/specs/SPEC-001.json#Q-077; docs/specs/SPEC-001.json#Q-078; docs/specs/SPEC-001.json#Q-081; docs/assumptions.md#ASM-019; docs/assumptions.md#ASM-020; docs/design/DES-001.json#Q-082; docs/design/DES-001.json#Layercake.silv_paid_amount_no_event; docs/design/DES-001.json#Layercake.usp_load_silv_paid_amount_no_event; docs/design/DES-001.json#Layercake.fact_paid_amount_no_event; docs/design/DES-001.json#Layercake.usp_load_fact_paid_amount_no_event; docs/design/DES-001.json#exactly as usp_load_fact_membership_events maps an event's country (gold country by local group pattern); docs/design/DES-001.json#Layercake.usp_report_paid_amount_reconciliation; docs/design/adr/ADR-018-how-the-paid-amount-on-no-event-reaches-gold.md#ADR-018; docs/design/adr/ADR-015-how-gold-reaches-the-local-group-s-region-through-country-id.md#Option A; docs/dev/CN-MOD-036.json#objects_changed; docs/dev/CN-MOD-037.json#objects_changed; docs/dev/CN-MOD-037.json#test gold maps only a reportable local group to its dim country and copies the rest; docs/dev/CN-MOD-038.json#objects_changed; src/sql/Layercake/Procedures/Layercake.usp_report_paid_amount_reconciliation.sql#carried_on_events: fact_membership_events.paid_amount_gbp by amount_campaign_year.; src/sql/Layercake/Procedures/Layercake.usp_report_paid_amount_reconciliation.sql#carried_by_no_event: fact_paid_amount_no_event.paid_amount_gbp by campaign_year.; src/sql/Layercake/Procedures/Layercake.usp_report_paid_amount_reconciliation.sql#Each is 0 where the year has nothing.; docs/test/TCS-MOD-038.json#TC-038-001; docs/test/TCS-MOD-038.json#TC-038-006; docs/test/TCS-MOD-038.json#TC-038-010 -->

## Source-to-target mappings

Every bronze mapping is one-to-one (RULE-004): the target column holds the source value unchanged, with no defaults, trimming or change of case. All bronze tables also carry the four audit columns _loaded_at, _updated_at, _is_deleted and _deleted_at, which the load sets (see the Architecture and data model document). The profiles, the retirement comparison and the employer findings have no target table; their tables show which columns they use and how they become the counts they return. The payment method mappings show how a source payment mode code becomes a payment method, and how each list reaches its gold dimension. The line-type and currency mappings show how codes on the bronze invoice data reach their lists, and the currency list its dimension. The concession mappings show how the concession reference reaches the bronze table, the concession type list and its dimension. The member status mapping shows the two columns MOD-017 adds to the Phase 1 member status table. The retirement mappings show how the derived retirement date is worked out from the member invoice statuses and how it reaches Practising / Retired. The member-year mappings show which invoices count and how each segment of a contact-year is worked out; the rules themselves are set out in full in the Architecture and data model document. The segment and invoice anomaly mappings show what each anomaly type is worked out from and how its row is filled. The event amount mapping shows where each event's amount, amount status and invoice pairing come from. The event column mappings show how the segments and amounts reach the two event tables. The local group mappings show how each member's local group, and the country and regions it gives, reach the member tables, the membership events, the annual rate base and the daily counts, in silver and gold.

<!-- evidence: docs/specs/SPEC-001.json#RULE-004; docs/specs/SPEC-001.json#_loaded_at, _updated_at, _is_deleted, _deleted_at (and the same on brnz_subs_invoice_line); docs/answers.md#DES-001 Q-037 bronze audit columns; docs/test/TCS-MOD-002.json#TC-002-003; docs/test/TCS-MOD-004.json#TC-004-012; docs/test/TCS-MOD-006.json#TC-006-002; docs/design/MP-001.json#Builds no tables and changes no existing object; docs/specs/SPEC-001.json#RULE-095; docs/specs/SPEC-001.json#RULE-096; docs/specs/SPEC-001.json#RULE-007; docs/specs/SPEC-001.json#RULE-010; docs/specs/SPEC-001.json#RULE-029; docs/specs/SPEC-001.json#RULE-031; docs/specs/SPEC-001.json#RULE-045; docs/specs/SPEC-001.json#RULE-046; docs/specs/SPEC-001.json#RULE-103; docs/specs/SPEC-001.json#RULE-099; docs/specs/SPEC-001.json#RULE-100; docs/specs/SPEC-001.json#RULE-014; docs/design/DES-001.json#Layercake.silv_member_year_attributes; docs/design/DES-001.json#Layercake.usp_load_silv_data_anomaly_segment; docs/design/DES-001.json#Layercake.usp_load_silv_data_anomaly_invoice; docs/design/DES-001.json#Layercake.silv_event_amount; docs/design/DES-001.json#Layercake.usp_load_silv_membership_events_segments; docs/design/DES-001.json#Layercake.usp_load_fact_membership_events_segments; docs/design/DES-001.json#Layercake.usp_report_retirement_comparison; docs/design/DES-001.json#Layercake.usp_report_employer_scheme_coverage; docs/dev/CN-MOD-014.json#It creates no table, view or column; docs/specs/SPEC-001.json#REQ-027 -->

### Subscription invoices (Subs.tblSubsInvoices to Layercake.brnz_subs_invoice)

All rows of the source are landed, one row each, identified by rec_id.

| Source column | Target column | Note |
|---|---|---|
| Rec_ID | rec_id | Source row key |
| Account_Num | account_num | The RICS contact number |
| Campaign_Year | campaign_year | |
| Invoice | invoice | |
| Voucher | voucher | Used to find the invoice's lines and settling rows |
| Trans_Date | trans_date | |
| Inv_Payment_Method | inv_payment_method | Payment mode on the invoice; a missing value stays missing. Later mapped to a payment method by fn_map_payment_method |
| Inv_Currency | inv_currency | Feeds the currency list (silv_ref_currency) |
| Exchange_Rate | exchange_rate | |
| Full_Invoice_Amount_CUR | full_invoice_amount_cur | Used to tell a credit note from a zero-value invoice numbered 'CRE' (RULE-014) |
| Invoice_Amount_CUR | invoice_amount_cur | |
| Invoice_Amount_GBP | invoice_amount_gbp | |
| Inv_Credit_Amount_CUR | inv_credit_amount_cur | |
| Inv_Credit_Amount_GBP | inv_credit_amount_gbp | |
| Fully_Credited | fully_credited | Includes the source's 'N/A' for invoices with no credit |
| Payment_Status | payment_status | |
| Has_Concession | has_concession | |
| 100%_Concession | full_concession_flag | |

<!-- evidence: docs/specs/SPEC-001.json#Subs.tblSubsInvoices.Rec_ID; docs/specs/SPEC-001.json#1:1. Equals the RICS contact number.; docs/specs/SPEC-001.json#1:1 (F&O PAYMMODE on the invoice); docs/answers.md#brnz_subs_invoice.inv_payment_method; docs/specs/SPEC-001.json#Used to tell a credit note from a zero-value invoice numbered 'CRE' (RULE-014); docs/specs/SPEC-001.json#Subs.tblSubsInvoices.100%_Concession; docs/design/DES-001.json#Source column 100%_Concession; docs/answers.md#the source writes 'N/A' for invoices with no credit; docs/test/TCS-MOD-002.json#TC-002-001; docs/test/TCS-MOD-002.json#TC-002-002; docs/specs/SPEC-001.json#Layercake.brnz_subs_invoice.inv_currency -->

### Invoice lines (synapse_fo.CUSTTRANS_RICS to Layercake.brnz_subs_invoice_line)

Only rows that belong to an invoice in Subs.tblSubsInvoices are landed (RULE-077): the account number must match the invoice's, and either the voucher or the last settlement voucher must be the invoice's voucher. Every such row is landed once, as it is and never added together: one row per ledger distribution of a customer transaction, identified by RECID, POSTINGTYPE and ACCOUNTDISPLAYVALUE together (RULE-104, Q-021). MOD-019 added the last six target columns below; rows landed before it hold empty values in the five ledger columns until the next line load replaces them (see the Architecture and data model document).

| Source column | Target column | Note |
|---|---|---|
| RECID | recid | The customer transaction's key (it equals CUSTTRANSRECID). Not unique on its own: with posting type and ledger account string it identifies the row |
| ACCOUNTNUM | accountnum | Must equal the invoice's Account_Num |
| INVOICE | invoice | |
| VOUCHER | voucher | Matches the invoice's voucher for the invoice's own lines |
| LASTSETTLEVOUCHER | lastsettlevoucher | Matches the invoice's voucher for credits and payments settling it |
| TRANSDATE | transdate | Kept to the millisecond |
| TRANSTYPE | transtype | |
| RICINVOICETYPE | ricinvoicetype | Lines of every invoice type are landed. With productcode, feeds the line-type mapping |
| productcode | productcode | Item code, used for the line-type mapping (silv_ref_invoice_line_type) and for the concession value |
| AMOUNTCUR | amountcur | The line's own amount in the invoice currency (RULE-105) |
| AMOUNTMST | amountmst | The line's own amount in GBP, the accounting currency (RULE-105) |
| SETTLEAMOUNTCUR | settleamountcur | The transaction's settled amount, repeated on every line of the same transaction, so it is taken once per transaction (RULE-105). Used, once per payment, to weigh payment methods in the payment-line fallback (since MOD-020) |
| CURRENCYCODE | currencycode | |
| PAYMMODE | paymmode | Payment mode on payment lines. Mapped to a payment method by fn_map_payment_method |
| PAYMREFERENCE | paymreference | |
| ORDERNUM | ordernum | |
| POSTINGTYPE | postingtype | MOD-019. Part of the row's identity; a missing value stays missing |
| ACCOUNTDISPLAYVALUE | accountdisplayvalue | MOD-019. The ledger account string (main account, cost centre, country, item code and, where set, Campaign Year), at its full source width of 500 characters. Part of the row's identity; a missing value stays missing |
| MainAccount | mainaccount | MOD-019. A missing value stays missing |
| CostCenter | costcenter | MOD-019. A missing value stays missing |
| RICSCAMPAIGNYEAR | ricscampaignyear | MOD-019. The ledger Campaign Year where set, held as text as the source holds it; a missing value stays missing |
| (not from the source) | line_id | MOD-019. A technical row number and the table's primary key; no load reads it (ADR-006), except that since MOD-020 the payment-line fallback uses it to pick one line of a payment whose lines disagree (see Known limitations) |

<!-- evidence: docs/specs/SPEC-001.json#RULE-077; docs/answers.md#RULE-077 settling rows; docs/specs/SPEC-001.json#RULE-104; docs/specs/SPEC-001.json#RULE-105; docs/specs/SPEC-001.json#Q-021; docs/specs/SPEC-001.json#synapse_fo.CUSTTRANS_RICS.RECID; docs/specs/SPEC-001.json#The customer transaction's key (equals CUSTTRANSRECID). Not unique on its own: with postingtype and accountdisplayvalue it identifies the row (RULE-104).; docs/specs/SPEC-001.json#1:1. The item code used for the line-type mapping and the concession value.; docs/specs/SPEC-001.json#1:1 (invoice currency). The line's own amount (RULE-105).; docs/specs/SPEC-001.json#1:1 (GBP accounting currency). The line's own amount (RULE-105).; docs/specs/SPEC-001.json#1:1. Transaction-level: repeats on every line of the same recid, so readers take it once per recid (RULE-105).; docs/design/DES-001.json#Each payment transaction (recid) counts once, however many lines it is split into; docs/specs/SPEC-001.json#1:1 (payment mode on payment lines); docs/answers.md#brnz_subs_invoice_line.paymmode; docs/answers.md#ABS(settleamountcur) is summed per mapped method; docs/specs/SPEC-001.json#synapse_fo.CUSTTRANS_RICS.ORDERNUM; docs/specs/SPEC-001.json#synapse_fo.CUSTTRANS_RICS.POSTINGTYPE; docs/specs/SPEC-001.json#1:1, full source width (nvarchar(500)). The ledger account string; docs/specs/SPEC-001.json#synapse_fo.CUSTTRANS_RICS.MainAccount; docs/specs/SPEC-001.json#synapse_fo.CUSTTRANS_RICS.CostCenter; docs/specs/SPEC-001.json#1:1 (the ledger Campaign Year, where set); docs/design/DES-001.json#RICSCAMPAIGNYEAR, 1:1: the ledger Campaign Year where set, held as text as the source holds it; docs/design/DES-001.json#the technical row key (ADR-006). Not from the source, and no load reads it.; docs/dev/CN-MOD-020.json#the line with the lowest line_id gives the values for the whole transaction; docs/dev/CN-MOD-002.json#transdate keeps milliseconds; docs/test/TCS-MOD-002.json#TC-002-011; docs/test/TCS-MOD-002.json#TC-002-014; docs/test/TCS-MOD-019.json#TC-019-001; docs/test/TCS-MOD-019.json#TC-019-005; docs/test/TCS-MOD-019.json#TC-019-008; docs/test/TCS-MOD-019.json#TC-019-013; docs/test/TCS-MOD-019.json#TC-019-017; docs/design/DES-001.json#Adds each (productcode, ricinvoicetype) seen in live brnz_subs_invoice_line rows -->

### Member invoice statuses (Subs.vwSubsMemberStatuses to Layercake.brnz_subs_status)

The Phase 1 load lands one row per contact and Campaign Year (RULE-103). Rows with no contact number or no Campaign Year are not landed, and where the source has two rows for the same contact and Campaign Year, the one with the latest Renewal Date Adj is kept, as in Phase 1. MOD-017 adds the last two columns below; the first five are the Phase 1 columns, unchanged.

| Source column | Target column | Note |
|---|---|---|
| Contact No. | Contact No. | Phase 1 column, part of the row's identity; unchanged |
| Campaign Year | Campaign Year | Phase 1 column, part of the row's identity; unchanged |
| Member Invoice Position | Member Invoice Position | Phase 1 column; unchanged. Also sets the amount status of events (MOD-010) |
| Renewal Date | Renewal Date | Phase 1 column; unchanged. Gives the derived retirement date (MOD-018) |
| Renewal Date Adj | Renewal Date Adj | Phase 1 column; unchanged. Not used for the derived retirement date |
| Inv Total Amount | inv_total_amount | New. The contact-year's invoiced total in GBP, copied unchanged with the source's full precision; a missing value stays missing. The source of each event's invoiced amount (MOD-010) |
| Retired Concession | retired_concession | New. 'No Invoice', 'No Conc.', 'Retired Conc.' or 'Non-Retired Conc.', copied byte for byte, letter case and trailing spaces included. Used for the derived retirement date (MOD-018) |

<!-- evidence: docs/specs/SPEC-001.json#RULE-103; docs/specs/SPEC-001.json#Subs.vwSubsMemberStatuses.Inv Total Amount; docs/specs/SPEC-001.json#1:1 (new column, GBP). Null where the source is null.; docs/specs/SPEC-001.json#Subs.vwSubsMemberStatuses.Retired Concession; docs/specs/SPEC-001.json#The source writes 'No Invoice', 'No Conc.', 'Retired Conc.' or 'Non-Retired Conc.'.; docs/design/DES-001.json#'Inv Total Amount', 1:1, GBP. Same type as the source, so no value is narrowed; docs/design/DES-001.json#'Retired Concession', 1:1; docs/design/DES-001.json#Its key, its existing columns (Contact No., Campaign Year, Member Invoice Position, Renewal Date, Renewal Date Adj and the audit columns), their names and its rows are unchanged; src/sql/Layercake/Procedures/Layercake.usp_load_brnz_subs_status.sql#Rows with a null contact are; src/sql/Layercake/Procedures/Layercake.usp_load_brnz_subs_status.sql#order by [Renewal Date Adj] desc; docs/dev/CN-MOD-017.json#test a duplicate source key keeps the row with the latest Renewal Date Adj and its new columns; docs/dev/CN-MOD-017.json#test a case-only or trailing-space change in Retired Concession is landed byte for byte; docs/answers.md#inv_total_amount (from 'Inv Total Amount') and retired_concession (from 'Retired Concession'); docs/test/TCS-MOD-017.json#TC-017-001; docs/test/TCS-MOD-017.json#TC-017-002; docs/test/TCS-MOD-017.json#TC-017-007; docs/specs/SPEC-001.json#Layercake.brnz_subs_status.Member Invoice Position; docs/dev/CN-MOD-010.json#it takes brnz_subs_status.inv_total_amount (live row); docs/design/MP-001.json#MOD-010; docs/design/MP-001.json#MOD-018; docs/test/TCS-MOD-018.json#The view uses Renewal Date, not Renewal Date Adj -->

### Derived retirement date (Layercake.brnz_subs_status to Layercake.vw_silv_derived_retirement_date to Layercake.silv_member_base)

The view gives one row per contact that has a derived retirement date (RULE-099), and the member base load writes that date to the member's retirement date (RULE-100, RULE-101). Only live rows of brnz_subs_status take part. The retirement comparison (MOD-013) reads the same view.

| Source | Target | Note |
|---|---|---|
| brnz_subs_status.Contact No. | vw_silv_derived_retirement_date.contact_no | One row per contact with at least one live 'Retired Conc.' row that has a Renewal Date |
| brnz_subs_status.retired_concession | (filter) | Only 'Retired Conc.' rows count; a value differing only in letter case or trailing spaces counts too. Rows marked as deleted are left out |
| brnz_subs_status.Campaign Year | vw_silv_derived_retirement_date.retirement_campaign_year | The lowest Campaign Year among those rows that has a Renewal Date |
| brnz_subs_status.Renewal Date | vw_silv_derived_retirement_date.derived_retirement_date | That row's Renewal Date: the first payment date, or a Full Concession invoice's settlement date kept inside the Campaign Year (Q-041). Renewal Date Adj is not used |
| vw_silv_derived_retirement_date.derived_retirement_date | silv_member_base.retirement_date | Matched on the contact number. Empty where the contact has no derived date: no fallback to apuk_retirementdate or to 'First Retired Year' (Q-040) |
| brnz_rics_record.apuk_retirementdate | (no longer used) | Filled silv_member_base.retirement_date in Phase 1 |

<!-- evidence: docs/specs/SPEC-001.json#RULE-099; docs/specs/SPEC-001.json#RULE-100; docs/specs/SPEC-001.json#RULE-101; docs/specs/SPEC-001.json#Layercake.brnz_subs_status.Renewal Date; docs/specs/SPEC-001.json#the [Renewal Date] of the row with the lowest [Campaign Year]. Null where the contact has no such row.; docs/specs/SPEC-001.json#Filter: [Retired Concession] = 'Retired Conc.' (RULE-099).; docs/design/DES-001.json#brnz_subs_status [Contact No.]; docs/design/DES-001.json#Campaign Year of the row that gives the date; docs/design/DES-001.json#That row's Renewal Date: the contact-year's first payment, or a Full Concession invoice's settlement date kept inside the Campaign Year (Q-041); docs/design/DES-001.json#Changed in one respect only: retirement_date is taken from vw_silv_derived_retirement_date for the contact_no; docs/design/DES-001.json#in place of the latest brnz_rics_record row's apuk_retirementdate, and is null where the contact has no derived date; docs/specs/SPEC-001.json#Q-040; docs/specs/SPEC-001.json#Q-041; docs/dev/CN-MOD-018.json#test a case or trailing space variant of Retired Conc counts as retired; docs/test/TCS-MOD-018.json#TC-018-001; docs/test/TCS-MOD-018.json#TC-018-003; docs/test/TCS-MOD-018.json#TC-018-006; docs/test/TCS-MOD-018.json#TC-018-007; docs/test/TCS-MOD-018.json#TC-018-008; docs/design/DES-001.json#Read by usp_load_silv_member_base and usp_report_retirement_comparison, so both use one definition (ADR-005) -->

### Membership status (Layercake.silv_member_base.retirement_date to Practising / Retired)

The Phase 1 status rule reads the retirement date in the member base, which now holds the derived date: a member is Retired from that date, inclusive; the rest of the rule is unchanged (RULE-100). The Phase 1 loads that apply it are unchanged.

| Source | Target | Note |
|---|---|---|
| silv_member_base.retirement_date | silv_membership_events.membership_status_id, copied to fact_membership_events | Set on every event on each Phase 1 run. No event, event date or identifier changes |
| silv_member_base.retirement_date | silv_annual_rate_base membership status, copied to fact_annual_rate_base | Worked out again for every Campaign Year on each Phase 1 run |
| silv_member_base.retirement_date, through the copy in silv_member_profile.retirement_date | silv_daily_count_detail membership status, copied to fact_daily_member_count_detail | Days already loaded change only after the one-off rebuild (see the Runbook) |

<!-- evidence: docs/specs/SPEC-001.json#The Phase 1 status rule, reading the derived retirement date in place of Layercake.silv_member_base.retirement_date (RULE-100, RULE-101); docs/specs/SPEC-001.json#Layercake.silv_membership_events.membership_status_id, and the membership status of fact_membership_events, silv_annual_rate_base, fact_annual_rate_base, silv_daily_count_detail and fact_daily_member_count_detail; docs/specs/SPEC-001.json#The contact is Retired from that date, inclusive. The rest of the status logic is unchanged.; docs/answers.md#Q-048; docs/assumptions.md#silv_member_profile.retirement_date is a diff-synced copy of silv_member_base.retirement_date; src/sql/Layercake/Procedures/Layercake.usp_load_silv_annual_rate_base.sql#does pick up retrospective corrections immediately; docs/assumptions.md#Daily history keeps the old Practising / Retired split until a one-off rebuild is run; docs/test/TCS-MOD-018.json#TC-018-012; docs/test/TCS-MOD-018.json#TC-018-013; docs/test/TCS-MOD-018.json#TC-018-015; docs/test/TCS-MOD-018.json#TC-018-017; docs/test/TCS-MOD-018.json#TC-018-018; docs/test/TCS-MOD-018.json#TC-018-019; docs/test/TCS-MOD-018.json#TC-018-020 -->

### Corporate subscriptions (Subs.vwCorpSubscriptions to Layercake.brnz_corporate_subscription)

All rows of the source are landed, one row each, identified by contact number, scheme number and Campaign Year together (the source has no row key; see Q-033 in Known limitations).

| Source column | Target column | Note |
|---|---|---|
| Contact No | contact_no | Part of the row's identity; must be present |
| Scheme No | scheme_no | Part of the row's identity; must be present. Becomes corporate_account_ref for Corporate years |
| Scheme Name | scheme_name | A missing or blank name is kept as it is |
| Sub Campaign Year | sub_campaign_year | Part of the row's identity; must be present |
| Sub Status | sub_status | The subscription's status, kept exactly as the source has it. With Sub User Status, decides whether the subscription is live |
| Sub User Status | sub_user_status | The subscription user's status, kept exactly as the source has it |
| Round | (not landed) | Plays no part in the solution |

<!-- evidence: docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions.Contact No; docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions.Scheme No; docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions.Scheme Name; docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions.Sub Campaign Year; docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions.Sub Status; docs/specs/SPEC-001.json#Subs.vwCorpSubscriptions.Sub User Status; docs/specs/SPEC-001.json#The live-subscription test uses Layercake.brnz_corporate_subscription; docs/specs/SPEC-001.json#Layercake.silv_member_year_attributes.corporate_account_ref; docs/answers.md#the view has no subscription-user key; docs/answers.md#'Round' is still not landed and plays no part except as the tie-break above; docs/answers.md#Do not use 'Round'; docs/answers.md#MOD-004 NULL matching key; docs/test/TCS-MOD-004.json#TC-004-008; docs/test/TCS-MOD-004.json#TC-004-009; docs/test/TCS-MOD-004.json#TC-004-011; docs/test/TCS-MOD-004.json#TC-004-012 -->

### Concession types (CE.vwConcessionType to Layercake.brnz_concession)

All rows of the source are landed, one row each, identified by the concession type id (apuk_concessiontypeid), which must be present and must not repeat (RULE-045, assumed pending Q-008).

| Source column | Target column | Note |
|---|---|---|
| apuk_concessiontypeid | apuk_concessiontypeid | The concession type's id; the row's identity; must be present |
| apuk_name | apuk_name | The type's name; a missing or untrimmed name is kept as it is |
| apuk_discount | apuk_discount | The discount; decides whether the type is a full concession, and which concession wins when an invoice carries several |
| Product_Number | product_number | Kept exactly as the source has it; later gives the type's item code |
| statecode | statecode | |
| apuk_perpetualnonperpetual | apuk_perpetualnonperpetual | Perpetual (200000000) or Non-Perpetual (200000001); later decides whether the type is perpetual |
| apuk_dualmembership | (not landed) | Plays no part in this release |

<!-- evidence: docs/specs/SPEC-001.json#CE.vwConcessionType.apuk_concessiontypeid; docs/specs/SPEC-001.json#CE.vwConcessionType.apuk_name; docs/specs/SPEC-001.json#CE.vwConcessionType.apuk_discount; docs/specs/SPEC-001.json#CE.vwConcessionType.Product_Number; docs/specs/SPEC-001.json#CE.vwConcessionType.statecode; docs/specs/SPEC-001.json#CE.vwConcessionType.apuk_perpetualnonperpetual; docs/specs/SPEC-001.json#RULE-045; docs/design/DES-001.json#apuk_discount through the business key; docs/design/DES-001.json#apuk_dualmembership is not landed (Q-025); docs/answers.md#apuk_dualmembership (v2 Q-025); docs/answers.md#MOD-006 NULL key, duplicate key and missing name; docs/test/TCS-MOD-006.json#TC-006-001; docs/test/TCS-MOD-006.json#TC-006-002; docs/test/TCS-MOD-006.json#TC-006-009 -->

### Concession type list (Layercake.brnz_concession to Layercake.silv_ref_concession_type)

usp_load_silv_ref_concession_type adds each live concession type not yet listed and updates a listed type whose name, item code or flags have changed; ids never change (RULE-046). Types marked as deleted in the bronze table are not added. The four starting rows are not taken from the bronze table.

| Source column (brnz_concession) | Target column (silv_ref_concession_type) | Note |
|---|---|---|
| (new type) | id | A new id for each new type, never changed; the starting rows have fixed ids |
| apuk_concessiontypeid | concession_type_bk | Identifies the type; empty for the four starting rows |
| apuk_name | concession_type_name | Updated when the source name changes. A missing, empty or blank name becomes 'Unnamed concession type' |
| product_number | item_code | Any 'rcs' prefix removed (RULE-048): 'rcsCONRETIRED' gives 'CONRETIRED' |
| apuk_discount | is_full_concession | 1 where the discount is exactly 100, otherwise 0 (RULE-047) |
| apuk_perpetualnonperpetual | is_perpetual | 1 where the value is 200000000 (Perpetual); 0 for any other value, including 200000001 and missing (RULE-094) |
| (the load's run) | load_id | The load log entry of the load that last wrote the row; empty for the starting rows |

<!-- evidence: docs/specs/SPEC-001.json#RULE-046; docs/specs/SPEC-001.json#Layercake.brnz_concession.apuk_concessiontypeid; docs/design/DES-001.json#null for reserved rows and No concession; docs/design/DES-001.json#Fixed for reserved rows and No concession; docs/specs/SPEC-001.json#Updated when the source name changes. Fixed names for the reserved rows and No concession.; docs/answers.md#concession_type_name N'Unnamed concession type'; docs/design/DES-001.json#product_number with any 'rcs' prefix removed (RULE-048); docs/specs/SPEC-001.json#A source Product_Number of 'rcsCONRETIRED' gives item_code 'CONRETIRED'.; docs/design/DES-001.json#1 where apuk_discount = 100, else 0; docs/design/DES-001.json#1 where apuk_perpetualnonperpetual = 200000000, else 0 (null included); docs/test/TCS-MOD-006.json#TC-006-010; docs/test/TCS-MOD-006.json#TC-006-011; docs/test/TCS-MOD-006.json#TC-006-016; docs/test/TCS-MOD-006.json#TC-006-017; docs/test/TCS-MOD-006.json#TC-006-018 -->

### Concession type dimension (Layercake.silv_ref_concession_type to Layercake.dim_concession_type)

Every row of the list is copied, the reserved rows and 'No concession' included, by usp_load_dim_concession_type.

| Source column (silv_ref_concession_type) | Target column (dim_concession_type) | Note |
|---|---|---|
| id | id | Same id, never changed |
| concession_type_name | concession_type_name | Corrected when the list's name changes |
| is_full_concession | is_full_concession | Corrected when the list's flag changes |
| is_perpetual | is_perpetual | Corrected when the list's flag changes |
| (the load's run) | load_id | The load log entry of the load that last wrote the row |

<!-- evidence: docs/design/DES-001.json#Gold copy of silv_ref_concession_type.; docs/design/DES-001.json#Mirrors silv_ref_concession_type into dim_concession_type. Logged.; docs/specs/SPEC-001.json#AC-010-05; docs/test/TCS-MOD-006.json#TC-006-023; docs/test/TCS-MOD-006.json#TC-006-025; docs/answers.md#DES-001 load_id -->

### Payment mode code to payment method (Layercake.fn_map_payment_method, using Layercake.silv_ref_payment_method)

The function takes one payment mode code, from brnz_subs_invoice.inv_payment_method or brnz_subs_invoice_line.paymmode, and returns a payment method id from silv_ref_payment_method (RULE-007, RULE-008). Letter case and spaces before or after the code are ignored.

| Source payment mode code | Payment method | Id |
|---|---|---|
| DD | Direct Debit | 1 to 5 (one id per method) |
| Card | Card | |
| Bank | Bank transfer | |
| Cheque | Cheque | |
| Corporate | Corporate | |
| Missing, empty or spaces only | Unknown | 0 |
| Any other code, including 'Mixed' | Unrecognised | -1 |

Not applicable (-2) is never the result of this mapping. There is no Mixed payment method, an assumption awaiting Q-015 (see Known limitations).

<!-- evidence: docs/specs/SPEC-001.json#Source payment mode codes map as follows; docs/specs/SPEC-001.json#Any other source code maps to Unrecognised (-1); docs/specs/SPEC-001.json#Layercake.silv_ref_payment_method.source_code; docs/answers.md#MOD-003 fn_map_payment_method; docs/test/TCS-MOD-003.json#TC-003-003; docs/test/TCS-MOD-003.json#TC-003-006; docs/test/TCS-MOD-003.json#TC-003-013; docs/dev/CN-MOD-003.json#It never matches a reserved row; docs/specs/SPEC-001.json#There is no Mixed value (assumes Q-015). -->

### Payment method dimension (Layercake.silv_ref_payment_method to Layercake.dim_payment_method)

Every row of the list is copied, reserved rows included, by usp_load_dim_payment_method (RULE-010).

| Source column (silv_ref_payment_method) | Target column (dim_payment_method) | Note |
|---|---|---|
| id | id | Same id, never changed |
| payment_method_name | payment_method_name | Corrected when the list's name changes, including a change only in letter case |
| (the load's run) | load_id | The load log entry of the load that last wrote the row |

<!-- evidence: docs/specs/SPEC-001.json#RULE-010; docs/specs/SPEC-001.json#Layercake.dim_payment_method.payment_method_name; docs/design/DES-001.json#payment_method_name; docs/design/DES-001.json#Mirrors silv_ref_payment_method into dim_payment_method; docs/test/TCS-MOD-003.json#TC-003-009; docs/test/TCS-MOD-003.json#TC-003-010; docs/answers.md#DES-001 load_id -->

### Payer type dimension (Layercake.silv_ref_payer_type to Layercake.dim_payer_type)

Every row of the list is copied, reserved rows included, by usp_load_dim_payer_type.

| Source column (silv_ref_payer_type) | Target column (dim_payer_type) | Note |
|---|---|---|
| id | id | Same id, never changed |
| payer_type_name | payer_type_name | Corrected when the list's name changes, including a change only in letter case |
| (the load's run) | load_id | The load log entry of the load that last wrote the row |

<!-- evidence: docs/design/DES-001.json#payer_type_name; docs/design/DES-001.json#Mirrors silv_ref_payer_type into dim_payer_type; docs/test/TCS-MOD-004.json#TC-004-004; docs/test/TCS-MOD-004.json#TC-004-005; docs/answers.md#DES-001 load_id -->

### Invoice item codes to line types (Layercake.brnz_subs_invoice_line to Layercake.silv_ref_invoice_line_type)

usp_load_silv_ref_invoice_line_type adds each item code and RIC invoice type pair found on the live invoice lines that is not yet listed (RULE-029). A pair is added once however many lines carry it, so an item code split across several lines of one transaction is one code, as testing at the new grain confirmed (MOD-020). It never changes a row already listed.

| Source column (brnz_subs_invoice_line) | Target column (silv_ref_invoice_line_type) | Note |
|---|---|---|
| productcode | item_code | A missing, empty or blank item code adds no row |
| ricinvoicetype | ric_invoice_type | A missing invoice type is stored as empty |
| (new pair) | line_type | Always 'unmapped' when added; a person sets the line type by hand |
| (the load's run) | load_id | The load log entry of the load that added the row; empty for the starting rows |

The 12 starting rows (the item codes that Subs.usp_Refresh_SubsInvoices names, confirmed under Q-034) are not taken from the invoice lines; see the Architecture and data model document.

<!-- evidence: docs/design/DES-001.json#Adds each (productcode, ricinvoicetype) seen in live brnz_subs_invoice_line rows that is not yet mapped, with line type 'unmapped'; docs/design/DES-001.json#A pair is added once however many lines carry it, so an item code split across ledger distributions is one code (RULE-104); docs/design/DES-001.json#brnz_subs_invoice_line.productcode; docs/design/DES-001.json#brnz_subs_invoice_line.ricinvoicetype; docs/answers.md#MOD-005 NULL, blank and near-duplicate codes; docs/test/TCS-MOD-005.json#TC-005-003; docs/test/TCS-MOD-005.json#TC-005-005; docs/test/TCS-MOD-005.json#TC-005-006; docs/test/TCS-MOD-020.json#TC-020-012; docs/answers.md#Q-034 line-type mapping seed -->

### Invoice currency to currency list and dimension (Layercake.brnz_subs_invoice to Layercake.silv_ref_currency to Layercake.dim_currency)

usp_load_silv_ref_currency adds each currency found on the live invoices that is not yet listed, with a new id (RULE-031); usp_load_dim_currency then copies the list to the dimension.

| Source column | Target column | Note |
|---|---|---|
| brnz_subs_invoice.inv_currency | silv_ref_currency.currency_code | A missing, empty or blank currency adds no row; a code that differs from a listed one only in letter case or trailing spaces adds no row |
| (new code) | silv_ref_currency.id | A new id, never changed |
| silv_ref_currency.id | dim_currency.id | Same id |
| silv_ref_currency.currency_code | dim_currency.currency_code | Corrected when the list's code changes |
| (the load's run) | load_id on both tables | The load log entry of the load that last wrote the row |

<!-- evidence: docs/specs/SPEC-001.json#RULE-031; docs/design/DES-001.json#(brnz_subs_invoice.inv_currency); docs/design/DES-001.json#currency_code; docs/answers.md#usp_load_silv_ref_currency works the same way; docs/test/TCS-MOD-005.json#TC-005-020; docs/test/TCS-MOD-005.json#TC-005-021; docs/test/TCS-MOD-005.json#TC-005-023; docs/design/DES-001.json#Mirrors silv_ref_currency into dim_currency. Logged.; docs/answers.md#DES-001 load_id -->

### Eligible invoices (Layercake.brnz_subs_invoice and Layercake.brnz_subs_invoice_line to Layercake.vw_silv_eligible_invoice)

The view reads the live invoices and their own live lines, and lists the eligible invoices of each contact-year (RULE-014, RULE-079). It holds no data of its own, and has one row per invoice however many lines the invoice's transaction is split into.

| Source | View column | Note |
|---|---|---|
| brnz_subs_invoice.account_num | contact_no | The account number is the contact number. Invoices with no account number are left out |
| brnz_subs_invoice.campaign_year | campaign_year | Invoices with no Campaign Year are left out |
| brnz_subs_invoice.rec_id, invoice, voucher, trans_date, inv_payment_method, inv_currency | the same names | Copied as they are |
| brnz_subs_invoice.invoice and full_invoice_amount_cur | (filter) | Credit notes ('FTCN', or 'CRE' unless the full amount is exactly 0) are left out |
| brnz_subs_invoice.fully_credited | is_fully_credited | 1 only for 'Y'. Fully credited invoices are left out unless the contact-year has no other eligible invoice (assumed, Q-012) |
| brnz_subs_invoice_line.productcode and ricinvoicetype, through silv_ref_invoice_line_type | (filter) | The invoice's own lines (same account and voucher) are typed through the line-type mapping. Fee-only invoices are left out, whether or not their lines are split |
| brnz_subs_invoice.full_concession_flag | is_full_concession | Whether the invoice carries a full concession |
| brnz_subs_invoice.trans_date and rec_id | invoice_seq | Position in date order within the contact-year; a missing date comes first, equal dates by rec_id |
| (derived) | is_segment_invoice | 1 for the latest eligible invoice of the contact-year, ties to the higher rec_id (assumed, Q-012 and Q-036) |

<!-- evidence: docs/design/DES-001.json#Layercake.vw_silv_eligible_invoice; docs/specs/SPEC-001.json#RULE-014; docs/specs/SPEC-001.json#RULE-079; docs/answers.md#Eligible invoice (RULE-014, vw_silv_eligible_invoice); docs/answers.md#contact_no = account_num; docs/dev/CN-MOD-007.json#invoice_seq (ascending trans_date with NULL first, ties by rec_id); docs/dev/CN-MOD-007.json#is_full_concession; docs/test/TCS-MOD-007.json#TC-007-023; docs/test/TCS-MOD-007.json#TC-007-022; docs/design/DES-001.json#vw_silv_eligible_invoice has one row per brnz_subs_invoice invoice; docs/test/TCS-MOD-020.json#TC-020-006; docs/test/TCS-MOD-020.json#TC-020-008 -->

### Member-year attributes (to Layercake.silv_member_year_attributes)

usp_load_silv_member_year_attributes works out one row per contact and Campaign Year, from the contact's first-event year to the current Campaign Year, and writes only the differences. The full rules are in the Architecture and data model document.

| Source | Target column | Note |
|---|---|---|
| silv_membership_events.contact_no | contact_no | Every contact with a membership event |
| ref_campaign_year_config.campaign_year | campaign_year | Every Campaign Year from the contact's earliest event year (in silv_membership_events) to the Campaign Year covering the as-of date |
| vw_silv_eligible_invoice.rec_id (the segment invoice) | segment_invoice_rec_id | Empty where the year has no eligible invoice |
| Segment invoice's inv_payment_method, else its payment lines' paymmode, transdate and settleamountcur in brnz_subs_invoice_line, through fn_map_payment_method | payment_method_id | RULE-012 to RULE-016. In the payment-line fallback each payment (recid) counts once, however many lines it is split into (RULE-105, since MOD-020). Before 2022: Not applicable (-2). Never empty |
| (derived) | payment_method_carried | 1 when carried forward from an earlier year with an eligible invoice |
| Segment invoice's payment method and payment lines, brnz_corporate_subscription (live rows with both statuses 'Active'), silv_payment_events | payer_type_id | RULE-021 to RULE-026, RULE-082, RULE-083: Corporate, Individual or Unknown. Before 2022: Not applicable (-2). Never empty |
| (derived) | payer_type_carried | 1 when carried forward |
| brnz_corporate_subscription.scheme_no | corporate_account_ref | Corporate years only; the lowest scheme number where there are several (assumed, Q-019 and Q-036) |
| Segment invoice's own lines with an item code starting 'CON' (brnz_subs_invoice_line.productcode), through silv_ref_concession_type.item_code, with brnz_concession.apuk_discount to choose between several | concession_type_id | RULE-049 to RULE-052. No concession line: No concession. A code not in the list: Unrecognised. A code split across several lines is one concession. Before 2022: Not applicable (-2). Never empty |
| silv_ref_concession_type.is_perpetual | concession_type_carried | 1 when carried forward, which happens only for a perpetual concession |
| (the load's run) | load_id | The load log entry of the load that last wrote the row |

<!-- evidence: docs/design/DES-001.json#Layercake.silv_member_year_attributes; docs/specs/SPEC-001.json#Layercake.silv_member_year_attributes.contact_no; docs/answers.md#Contact list and first-event year (RULE-011, Q-030); docs/answers.md#Current Campaign Year; docs/specs/SPEC-001.json#Layercake.silv_member_year_attributes.payment_method_id; docs/specs/SPEC-001.json#where each payment's settleamountcur is taken once per recid (RULE-013, RULE-105); docs/design/DES-001.json#Each payment transaction (recid) counts once, however many lines it is split into; docs/test/TCS-MOD-020.json#TC-020-001; docs/answers.md#Payment-line fallback (RULE-013); docs/specs/SPEC-001.json#Layercake.silv_member_year_attributes.payer_type_id; docs/design/DES-001.json#Attributes, payer type; docs/specs/SPEC-001.json#Layercake.silv_member_year_attributes.corporate_account_ref; docs/specs/SPEC-001.json#Layercake.silv_member_year_attributes.concession_type_id; docs/design/DES-001.json#Attributes, concession; docs/design/DES-001.json#so a split code is one concession; docs/test/TCS-MOD-020.json#TC-020-020; docs/specs/SPEC-001.json#RULE-080; docs/specs/SPEC-001.json#RULE-051; docs/answers.md#DES-001 load_id -->

### Segment anomalies (to Layercake.silv_data_anomaly)

usp_load_silv_data_anomaly_segment works out the four segment anomaly types for contact-years from 2022 that have a live segment invoice, and writes only the differences. The full rules are in the Architecture and data model document.

| Anomaly type | Worked out from |
|---|---|
| CORPORATE_FLAG_NO_SCHEME | The segment invoice's payment method, and the live rows of brnz_corporate_subscription for the contact and Campaign Year, with sub_status and sub_user_status 'Active' (assumed, Q-002 and Q-027) |
| DOUBLE_PAYMENT | The segment invoice's live payment lines in brnz_subs_invoice_line, on its own account, and their payment modes (paymmode); one payment split across several lines is one payment method |
| CONCESSION_NOT_IN_REFERENCE | The concession item codes (productcode) on the segment invoice's own lines in brnz_subs_invoice_line, compared with silv_ref_concession_type.item_code; one row per code, however many lines carry it |
| FULL_CONCESSION_NO_CONCESSION | The contact-year's Full Concession position, and whether the concession on the segment invoice is a full-rate type (silv_ref_concession_type.is_full_concession) |

Each anomaly row is filled as follows:

| Source | Target column (silv_data_anomaly) | Note |
|---|---|---|
| silv_member_year_attributes.segment_invoice_rec_id, matched to a live row of brnz_subs_invoice | (filter) | Only contact-years from 2022 with a live segment invoice are looked at |
| (the rule that raised the case) | anomaly_type | One of the four types above |
| The contact-year's contact | contact_no | |
| Anomaly type, contact number and Campaign Year, and for CONCESSION_NOT_IN_REFERENCE the unknown item code | anomaly_nk | Joined by colons; identifies the case |
| The Campaign Year, and the segment invoice's invoice number and rec_id (brnz_subs_invoice) | detail | Rewritten when its text changes, for example when the segment invoice changes |
| (the load's run) | first_detected_at, last_seen_at | When the case was first recorded; not changed later |

<!-- evidence: docs/design/DES-001.json#Layercake.usp_load_silv_data_anomaly_segment; docs/dev/CN-MOD-008.json#For contact-years from 2022 with a live segment invoice; docs/specs/SPEC-001.json#RULE-025; docs/specs/SPEC-001.json#RULE-026; docs/specs/SPEC-001.json#RULE-052; docs/specs/SPEC-001.json#RULE-053; docs/specs/SPEC-001.json#Layercake.silv_data_anomaly (CONCESSION_NOT_IN_REFERENCE and FULL_CONCESSION_NO_CONCESSION rows); docs/test/TCS-MOD-008.json#TC-008-004; docs/test/TCS-MOD-008.json#TC-008-008; docs/test/TCS-MOD-008.json#TC-008-009; docs/test/TCS-MOD-008.json#TC-008-011; docs/test/TCS-MOD-008.json#TC-008-018; docs/test/TCS-MOD-008.json#TC-008-022; docs/test/TCS-MOD-008.json#TC-008-023; docs/test/TCS-MOD-008.json#TC-008-007; docs/test/TCS-MOD-020.json#TC-020-010; docs/test/TCS-MOD-020.json#TC-020-023; docs/dev/CN-MOD-008.json#test a soft-deleted segment invoice raises nothing and removes its old case; docs/dev/CN-MOD-008.json#test double payment counts an unrecognised mode as another method but not own lines or other accounts; docs/dev/CN-MOD-008.json#anomaly_nk is '<type>:<contact_no>:<campaign_year>[:<item_code>]'; docs/dev/CN-MOD-008.json#detail names the Campaign Year and the segment invoice (number and rec_id); docs/dev/CN-MOD-008.json#updates detail on a case that is still raised when the text has changed; docs/dev/CN-MOD-008.json#leaves first_detected_at and last_seen_at as they were; docs/design/DES-001.json#rec_id of the year's segment invoice -->

### Invoice anomalies (to Layercake.silv_data_anomaly)

usp_load_silv_data_anomaly_invoice works out the six invoice anomaly types for amount Campaign Years from 2022 (RULE-093), and writes only the differences. No event amount is read. An invoice counts once and a readmission fee split across several lines is one fee, however its lines are split (RULE-105). The full rules are in the Architecture and data model document.

| Anomaly type | Worked out from |
|---|---|
| EVENT_NO_INVOICE | Join, Renewal and Readmission rows of silv_event_amount whose match_outcome is 'No eligible invoice' |
| INVOICE_MATCHES_MULTIPLE_EVENTS | Rows of silv_event_amount whose match_outcome is 'Invoice shortfall' |
| INVOICE_NO_EVENT | Eligible invoices in vw_silv_eligible_invoice that no silv_event_amount.invoice_rec_id points to, where the contact has no event whose amount_campaign_year is the invoice's Campaign Year |
| EVENT_MATCHES_MULTIPLE_INVOICES | The same unpaired eligible invoices, where the contact does have an event whose amount_campaign_year is the invoice's Campaign Year |
| READMISSION_FREE | Readmissions in silv_event_amount paired with an invoice (invoice_rec_id) whose own live lines in brnz_subs_invoice_line (same account and voucher as the invoice in brnz_subs_invoice) include none typed 'readmission fee' in silv_ref_invoice_line_type (matched on productcode and ricinvoicetype, a missing type as empty), where the event_date falls in months four to six counted from campaign_year_start in ref_campaign_year_config for the amount Campaign Year (RULE-092) |
| READMISSION_NO_FEE | The same Readmissions with no readmission fee line, where the event_date falls outside that window |

Each anomaly row is filled as follows:

| Source | Target column (silv_data_anomaly) | Note |
|---|---|---|
| silv_event_amount.amount_campaign_year, or the invoice's Campaign Year | (filter) | Only 2022 onward is looked at |
| (the rule that raised the case) | anomaly_type | One of the six types above |
| silv_event_amount.contact_no, or vw_silv_eligible_invoice.contact_no for the two invoice types | contact_no | |
| Anomaly type, with silv_event_amount.event_nk for the four event types, or vw_silv_eligible_invoice.rec_id for INVOICE_NO_EVENT and EVENT_MATCHES_MULTIPLE_INVOICES | anomaly_nk | Joined by a colon; identifies the case |
| (the load) | detail | A description of the case; rewritten when its text changes, for example when the paired invoice's number changes |
| (the load's run) | first_detected_at, last_seen_at | When the case was first recorded; not changed later |

<!-- evidence: docs/design/DES-001.json#Layercake.usp_load_silv_data_anomaly_invoice; docs/design/DES-001.json#Derives the six invoice anomaly types from the match held in silv_event_amount (invoice_rec_id, match_outcome) and from vw_silv_eligible_invoice, for amount Campaign Years from 2022 only (RULE-093); docs/specs/SPEC-001.json#RULE-093; docs/specs/SPEC-001.json#RULE-042; docs/specs/SPEC-001.json#RULE-043; docs/specs/SPEC-001.json#RULE-090; docs/specs/SPEC-001.json#RULE-091; docs/specs/SPEC-001.json#RULE-044; docs/specs/SPEC-001.json#RULE-092; docs/specs/SPEC-001.json#One row per case in RULE-042 to RULE-044 and RULE-090 to RULE-092; docs/specs/SPEC-001.json#a readmission fee split across several lines is one fee, and an invoice is counted once, never once per line (RULE-105); docs/test/TCS-MOD-020.json#TC-020-015; docs/test/TCS-MOD-020.json#TC-020-017; docs/dev/CN-MOD-011.json#EVENT_NO_INVOICE: silv_event_amount.match_outcome is 'No eligible invoice'; docs/dev/CN-MOD-011.json#INVOICE_MATCHES_MULTIPLE_EVENTS: match_outcome is 'Invoice shortfall'; docs/dev/CN-MOD-011.json#an invoice in vw_silv_eligible_invoice that no event's invoice_rec_id points to; docs/dev/CN-MOD-011.json#It is a surplus (EVENT_MATCHES_MULTIPLE_INVOICES) when the contact has any event with that amount Campaign Year, and INVOICE_NO_EVENT otherwise; docs/dev/CN-MOD-011.json#Own lines share the invoice's account and voucher; docs/dev/CN-MOD-011.json#with a NULL ricinvoicetype matched as N''; docs/dev/CN-MOD-011.json#for the event's amount Campaign Year; docs/dev/CN-MOD-011.json#anomaly_nk is '<type>:<event_nk>' for event types and '<type>:<rec_id>' for invoice types; docs/dev/CN-MOD-011.json#The event amount is never read; docs/dev/CN-MOD-011.json#test changed invoice number updates the detail in place and logs one update; docs/dev/CN-MOD-011.json#first_detected_at and last_seen_at are kept; docs/test/TCS-MOD-011.json#TC-011-005; docs/test/TCS-MOD-011.json#TC-011-009; docs/test/TCS-MOD-011.json#TC-011-013; docs/test/TCS-MOD-011.json#TC-011-014; docs/test/TCS-MOD-011.json#TC-011-023; docs/test/TCS-MOD-011.json#TC-011-028 -->

### Event amounts (to Layercake.silv_event_amount)

usp_load_silv_event_amount works out one row for every Join, Renewal and Readmission in the Phase 1 event table, and writes only the differences. No column is ever filled from an invoice or invoice line amount. The full rules are in the Architecture and data model document.

| Source | Target column | Note |
|---|---|---|
| silv_membership_events.event_nk, event_id, contact_no, event_type, event_date | the same names | Join, Renewal and Readmission events only; Change and Lapse get no row |
| silv_membership_events.campaign_year; for a Join, the contact's earliest silv_payment_events.campaign_year | amount_campaign_year | RULE-032. A Join whose contact has no paid position uses its own year (assumed, Q-029) |
| brnz_subs_status.inv_total_amount, from the live row with the same contact number and Campaign Year as the event's contact and amount Campaign Year | invoiced_subtotal_gbp | Copied as the source gives it, onto the one event per contact and amount Campaign Year chosen by RULE-098 (Readmission, Renewal, Join, earliest date, lowest event_id). Empty on the other events, before 2022, where there is no live row, and where the value is empty |
| (same value) | subs_amount_gbp | Always equal to invoiced_subtotal_gbp, and empty with it (RULE-035, Q-044) |
| brnz_subs_status.Member Invoice Position, with whether a live row and an amount exist and which event carries the amount | amount_status | RULE-088: Before invoice data, No invoice, Counted on another event, Full Concession, Fully credited or Invoiced |
| vw_silv_eligible_invoice.rec_id, for the same contact and amount Campaign Year from 2022 | invoice_rec_id | The invoice paired with the event by date (RULE-084 to RULE-086); empty where none. Used only for the invoice checks |
| (derived from the pairing) | match_outcome | Matched, No eligible invoice, Invoice shortfall or Before invoice data |
| (the load's run) | load_id | The load log entry of the load that last wrote the row |

<!-- evidence: docs/design/DES-001.json#Layercake.silv_event_amount; docs/design/DES-001.json#Layercake.usp_load_silv_event_amount; docs/dev/CN-MOD-010.json#No invoice or line amount is read; docs/specs/SPEC-001.json#RULE-032; docs/specs/SPEC-001.json#Q-029; docs/dev/CN-MOD-010.json#a Join's = MIN(campaign_year) of the contact in silv_payment_events, else its own; docs/specs/SPEC-001.json#Layercake.brnz_subs_status.Inv Total Amount; docs/specs/SPEC-001.json#Live row (_is_deleted = 0) with [Contact No.] = contact_no and [Campaign Year] = the event's amount Campaign Year (RULE-032); docs/specs/SPEC-001.json#RULE-098; docs/specs/SPEC-001.json#RULE-033; docs/specs/SPEC-001.json#RULE-041; docs/specs/SPEC-001.json#Same value as invoiced_subtotal_gbp (RULE-035).; docs/specs/SPEC-001.json#Q-044; docs/specs/SPEC-001.json#Layercake.brnz_subs_status.Member Invoice Position; docs/specs/SPEC-001.json#RULE-088; docs/design/DES-001.json#Matched eligible invoice for the REQ-009 checks; docs/specs/SPEC-001.json#RULE-084; docs/specs/SPEC-001.json#RULE-086; docs/dev/CN-MOD-010.json#match_outcome: 'Before invoice data' (<2022), 'No eligible invoice', 'Invoice shortfall', 'Matched'; docs/answers.md#DES-001 load_id; docs/test/TCS-MOD-010.json#TC-010-001; docs/test/TCS-MOD-010.json#TC-010-003; docs/test/TCS-MOD-010.json#TC-010-024; docs/test/TCS-MOD-010.json#TC-010-036 -->

### Segments and amounts on the events (to Layercake.silv_membership_events)

usp_load_silv_membership_events_segments fills the nine columns on every event of the Phase 1 event table and writes only the differences. It never adds or removes an event or changes a Phase 1 column. The full rules are in the Architecture and data model document.

| Source | Target column (silv_membership_events) | Note |
|---|---|---|
| silv_member_year_attributes.payment_method_id, from the row for the event's contact_no and segment Campaign Year | payment_method_id | Segment Campaign Year: silv_membership_events.campaign_year; for a Join, the contact's earliest silv_payment_events.campaign_year, or its own year where it has none (RULE-017, assumed, Q-029). 0 where no attributes row matches |
| silv_member_year_attributes.payment_method_carried | payment_method_carried | Same attributes row; 0 where none |
| silv_member_year_attributes.payer_type_id | payer_type_id | Same attributes row; 0 where none (RULE-024) |
| silv_member_year_attributes.payer_type_carried | payer_type_carried | Same attributes row; 0 where none |
| silv_member_year_attributes.concession_type_id | concession_type_id | Same attributes row; 0 where none (RULE-054) |
| silv_member_year_attributes.concession_type_carried | concession_type_carried | Same attributes row; 0 where none |
| silv_event_amount.invoiced_subtotal_gbp, matched on event_nk | invoiced_subtotal_gbp | Join, Renewal and Readmission only. Empty on Change and Lapse, and on an event with no row in silv_event_amount (RULE-039) |
| silv_event_amount.subs_amount_gbp, matched on event_nk | subs_amount_gbp | As above; always equal to invoiced_subtotal_gbp (RULE-035) |
| silv_event_amount.amount_status, matched on event_nk | amount_status | As above; empty on Change and Lapse |

<!-- evidence: docs/design/DES-001.json#Layercake.usp_load_silv_membership_events_segments; docs/design/DES-001.json#Keys and carried flags come from the silv_member_year_attributes row for the contact and the event's segment Campaign Year (RULE-017), or 0 where there is no row; docs/design/DES-001.json#Join, Renewal and Readmission take subs_amount_gbp, invoiced_subtotal_gbp and amount_status from silv_event_amount by event_nk; docs/design/DES-001.json#Change and Lapse get nulls; docs/design/DES-001.json#Never inserts or deletes events, and never touches Phase 1 columns; docs/specs/SPEC-001.json#Layercake.silv_member_year_attributes.payment_method_id; docs/specs/SPEC-001.json#Join on contact_no and the event's segment Campaign Year (RULE-017). 0 where no row matches.; docs/specs/SPEC-001.json#Same attributes row as the key. 0 where no row matches.; docs/specs/SPEC-001.json#RULE-017; docs/specs/SPEC-001.json#RULE-024; docs/specs/SPEC-001.json#RULE-054; docs/specs/SPEC-001.json#RULE-039; docs/specs/SPEC-001.json#RULE-035; docs/specs/SPEC-001.json#Q-029; docs/dev/CN-MOD-012.json#a Join uses MIN(campaign_year) in silv_payment_events for its contact, else its own year; docs/dev/CN-MOD-012.json#including an event with no amount row, which clears stale values; docs/test/TCS-MOD-012.json#TC-012-001; docs/test/TCS-MOD-012.json#TC-012-002; docs/test/TCS-MOD-012.json#TC-012-005; docs/test/TCS-MOD-012.json#TC-012-007; docs/test/TCS-MOD-012.json#TC-012-013; docs/test/TCS-MOD-012.json#TC-012-014 -->

### Segments and amounts to gold (Layercake.silv_membership_events to Layercake.fact_membership_events)

usp_load_fact_membership_events_segments copies the nine columns to the gold event fact, matching rows by event_id, and writes only the differences. The Phase 1 columns of the fact, the membership status included, keep the values the Phase 1 gold load gives them. After copying, the load checks that silver and gold agree (see the Architecture and data model document).

| Source column (silv_membership_events) | Target column (fact_membership_events) | Note |
|---|---|---|
| event_id | event_id | Matches the rows; no row is added or removed |
| payment_method_id, payer_type_id, concession_type_id | the same names | Copied; they resolve to dim_payment_method, dim_payer_type and dim_concession_type (RULE-019, RULE-024, RULE-054) |
| payment_method_carried, payer_type_carried, concession_type_carried | the same names | Copied |
| invoiced_subtotal_gbp, subs_amount_gbp | the same names | Copied; additive measures |
| amount_status | amount_status | Copied |

<!-- evidence: docs/design/DES-001.json#Layercake.usp_load_fact_membership_events_segments; docs/design/DES-001.json#Copies the new columns from silv_membership_events onto fact_membership_events by event_id, updating only rows that differ; docs/design/DES-001.json#Keys resolve to the gold dimensions; docs/design/DES-001.json#the two GBP amounts are additive measures; docs/design/DES-001.json#membership_status_id still comes from the Phase 1 gold load; docs/specs/SPEC-001.json#Layercake.silv_membership_events.payment_method_carried, payer_type_carried, concession_type_carried; docs/specs/SPEC-001.json#Layercake.silv_membership_events.subs_amount_gbp, invoiced_subtotal_gbp and amount_status; docs/specs/SPEC-001.json#amounts are additive measures; docs/specs/SPEC-001.json#RULE-019; docs/specs/SPEC-001.json#RULE-024; docs/specs/SPEC-001.json#RULE-054; docs/test/TCS-MOD-012.json#TC-012-023; docs/test/TCS-MOD-012.json#TC-012-026 -->

### Local groups, and country and region by local group (CE.vwLocalGroup and CE.vwContact to the member tables, events, annual rate base and daily counts)

These mappings were delivered in three parts: MOD-030 lands the CRM local groups and builds the local group list, its dimension and the view that gives each member their values; MOD-031 carries the values to the member base, member profile, membership state ranges and daily counts; and MOD-032 to the membership events and the annual rate base (REQ-027). A member's local group gives their country and regions only when it is usable: the member has a local group, the CRM holds it, it is active, it has a country in the country list and both its region values are filled (RULE-171). Every other member keeps their own country and its regions in every field, with local group 0 Unknown, and the two are never mixed (RULE-172, RULE-173). The member's current local group applies to every date, closed Campaign Years included (Q-064, see Known limitations).

The local groups and their list:

| Source | Target | Note |
|---|---|---|
| CE.vwContact.rics_localgroupid | brnz_contact.rics_localgroupid | One-to-one, landed like the member's own country, rics_countryid (RULE-169) |
| CE.vwLocalGroup (local group identifier, name, code, country, the two region values and state) | Layercake.brnz_local_group_detail | One-to-one, one row per local group (RULE-169). The Phase 1 table brnz_local_group, one row per country, is unchanged |
| brnz_local_group_detail local group identifier | silv_ref_local_group: a new id for each new group | The id never changes; the reserved rows 0 Unknown and -2 Not applicable come from the migration (RULE-170) |
| brnz_local_group_detail name | silv_ref_local_group name | Updated when the source name changes |
| brnz_local_group_detail country | silv_ref_local_group country_id | The country list id of the group's country; empty where the group has none, or it is not in the country list, which makes the group not usable |
| brnz_local_group_detail world region and market reporting region | silv_ref_local_group region_name and market_reporting_region | Empty where the source is empty or only spaces, which makes the group not usable |
| (derived) | silv_ref_local_group: whether the group is usable, and its dim_country row | Usable as above (RULE-171). The dim_country row is the country's own row where the group's regions match the country's, and otherwise a combination row (ADR-015) |
| silv_ref_country_region | dim_country combination rows, ids from 1000001 | One row per country and region combination that a usable group gives and that differs from the country's own row, with the country's identifier and name |
| silv_ref_local_group id and name | dim_local_group id and local_group_name | Copied, both reserved rows included (RULE-170) |

Each member's values, in silver:

| Source | Target | Note |
|---|---|---|
| brnz_contact and the local group list, through Layercake.vw_silv_contact_local_group | silv_member_base country_id, local_group_id and contact_country_id | MOD-031. A member in a usable group: the group's country and id. Any other member: their own country and 0. contact_country_id is always the member's own country, worked out as Phase 1 works out the country (RULE-172, RULE-175). Never -2 |
| silv_member_base | silv_member_profile, the same three columns | MOD-031. Copied |
| vw_silv_contact_local_group regions | silv_member_state_ranges region and contact_region | MOD-031. region: the usable group's region, otherwise the own country's, in the flavour the column has always carried; contact_region: the own country's region in the same flavour (RULE-173, RULE-175) |
| silv_member_profile and silv_member_state_ranges | silv_daily_count_detail region, country_id, local_group_id, contact_country_id and contact_region | MOD-031. All five are part of the cell; the cell counts and the adjustment history carry them too (RULE-176). silv_daily_count keeps its grain, with region by local group |
| silv_member_base country_id, local_group_id and contact_country_id | silv_membership_events, the same names | MOD-032. Every event made from the member base takes them from it; a Join the events load makes from the CRM contact records takes them from vw_silv_contact_local_group. A Renewal or Readmission whose member has no member base row gets 0 in all three (see Known limitations). Events, event_nk and event_id are unchanged (RULE-177) |
| silv_member_base country_id, local_group_id and contact_country_id | silv_annual_rate_base, the same names | MOD-032. All three are part of the grain (RULE-176) |

In gold:

| Source | Target | Note |
|---|---|---|
| silver country_id and local_group_id, with silv_ref_local_group's dim_country row | country_id on fact_daily_member_count_detail (MOD-031), fact_membership_events and fact_annual_rate_base (MOD-032) | Where local_group_id names a usable group, the group's dim_country row; otherwise the silver country, which is the country's own dim_country row (ADR-015). Reports reach region_name and market_reporting_region through it, so they show the region by local group; the column keeps its name and type (RULE-173, RULE-180) |
| silver local_group_id and contact_country_id | the same columns on the three facts | Copied. They are keys of dim_local_group and dim_country, with no database keys; through contact_country_id a report reaches the member's own country and its regions |

Any report that reads the gold daily fact or the gold annual rate base and wants figures at the level before the change must add up over local_group_id and contact_country_id (and, on the gold daily fact, also over the three segment columns); added up that way the figures are unchanged (RULE-177, RULE-182). The event tables keep one row per event.

<!-- evidence: docs/specs/SPEC-001.json#REQ-027; docs/specs/SPEC-001.json#RULE-169; docs/specs/SPEC-001.json#RULE-170; docs/specs/SPEC-001.json#RULE-171; docs/specs/SPEC-001.json#RULE-172; docs/specs/SPEC-001.json#RULE-173; docs/specs/SPEC-001.json#RULE-175; docs/specs/SPEC-001.json#RULE-176; docs/specs/SPEC-001.json#RULE-177; docs/specs/SPEC-001.json#RULE-180; docs/specs/SPEC-001.json#RULE-182; docs/specs/SPEC-001.json#Q-064; docs/specs/SPEC-001.json#CE.vwContact.rics_localgroupid; docs/specs/SPEC-001.json#1:1, new column, landed like rics_countryid (RULE-169).; docs/specs/SPEC-001.json#Business key for insert-and-update; docs/specs/SPEC-001.json#Updated when the source name changes. 'Unknown' and 'Not applicable' for the two reserved rows.; docs/specs/SPEC-001.json#Null when the group has no country, which makes the group not usable (RULE-171).; docs/specs/SPEC-001.json#Copy. Null when the source is null or blank, which makes the group not usable (RULE-171).; docs/specs/SPEC-001.json#Copy, including the reserved rows 0 Unknown and -2 Not applicable (RULE-170).; docs/design/DES-001.json#CE.vwLocalGroup is landed at local group grain in brnz_local_group_detail, beside the unchanged country-grain brnz_local_group, and brnz_contact lands rics_localgroupid; docs/design/DES-001.json#marks a group reportable only when it is usable (RULE-171); docs/design/DES-001.json#silv_member_base takes country_id, local_group_id and contact_country_id from the view; docs/design/DES-001.json#silv_member_profile copies them; docs/design/DES-001.json#silv_member_state_ranges takes region from the view in its current flavour and adds contact_region in the same flavour; docs/design/DES-001.json#the events load takes the three values from the member base and, for its Join cohort, from the view; docs/design/DES-001.json#the annual rate base adds local_group_id and contact_country_id to its grain; docs/design/DES-001.json#the daily count puts each contact-day in the cell of those values; docs/design/DES-001.json#dim_country gains one row per silv_ref_country_region combination; docs/design/DES-001.json#Each gold load sets country_id to the group's silv_ref_local_group.dim_country_id where local_group_id names a reportable group, and to the silver country_id otherwise; docs/design/DES-001.json#It copies local_group_id and contact_country_id from silver; docs/design/DES-001.json#Gold local group dimension, a copy of silv_ref_local_group with the same ids and names; docs/design/adr/ADR-015-how-gold-reaches-the-local-group-s-region-through-country-id.md#Option A; docs/dev/CN-MOD-030.json#objects_changed; docs/dev/CN-MOD-031.json#objects_changed; docs/dev/CN-MOD-032.json#objects_changed; docs/dev/CN-MOD-032.json#events built from the member base take all three values from silv_member_base; docs/dev/CN-MOD-032.json#The Join/Subscription cohort takes them from vw_silv_contact_local_group; docs/dev/CN-MOD-032.json#Renewal and Readmission keep their Phase 1 left join to the base, so one with no base row still gets 0 in all three; docs/dev/CN-MOD-032.json#usp_load_silv_annual_rate_base: both columns are added to the grain; docs/test/TCS-MOD-032.json#TC-032-003; docs/test/TCS-MOD-032.json#TC-032-004; docs/test/TCS-MOD-032.json#TC-032-005; docs/test/TCS-MOD-032.json#TC-032-006; docs/test/TCS-MOD-032.json#TC-032-008; docs/test/TCS-MOD-030.json#TC-030-013; docs/test/TCS-MOD-030.json#TC-030-014; docs/test/TCS-MOD-030.json#TC-030-021; docs/test/TCS-MOD-031.json#TC-031-003 -->

### Grain profile (Layercake.usp_profile_custtrans_grain)

The profile counts invoices in synapse_fo.CUSTTRANS_RICS (RULE-095). It has no target table.

| Source column | How it is used |
|---|---|
| TRANSTYPE | Rows of type 8 or 24 are left out; rows with no type are left out |
| INVOICE | Rows whose invoice number contains 'CRE' or 'FTCN' are left out; rows with no invoice number are left out. With ACCOUNTNUM, identifies an invoice |
| ACCOUNTNUM | With INVOICE, identifies an invoice, so one invoice number on two accounts counts as two invoices |
| productcode | Counted as distinct_productcodes per invoice; a row with no item code adds nothing |
| PostingType_Description | 'Sales tax' marks a tax row, counted as has_sales_tax_row |
| (number of rows) | Counted as rows_per_invoice per invoice |

<!-- evidence: docs/specs/SPEC-001.json#RULE-095; docs/dev/CN-MOD-001.json#rows_per_invoice; docs/dev/CN-MOD-001.json#PostingType_Description = 'Sales tax'; docs/dev/CN-MOD-001.json#The design does not settle these cases; docs/test/TCS-MOD-001.json#TC-001-002; docs/test/TCS-MOD-001.json#TC-001-003 -->

### Corporate status profile (Layercake.usp_profile_corp_subscription_status)

The profile counts rows of Subs.vwCorpSubscriptions (RULE-096). It has no target table.

| Source column | How it is used |
|---|---|
| Sub Status | Rows counted by each value found |
| Sub User Status | Rows counted by each value found |

It counts source rows, not contacts.

<!-- evidence: docs/specs/SPEC-001.json#RULE-096; docs/specs/SPEC-001.json#The corporate status profile returns row counts of Subs.vwCorpSubscriptions by 'Sub Status' and 'Sub User Status' value.; docs/test/TCS-MOD-001.json#TC-001-004; docs/test/TCS-MOD-001.json#TC-001-005 -->

### Retirement comparison (Layercake.usp_report_retirement_comparison)

The report counts paid positions by Campaign Year (REQ-012, RULE-055 to RULE-058). It has no target table, keeps nothing and returns one row per Campaign Year that has at least one paid position.

| Source | How it is used |
|---|---|
| silv_payment_events.contact_no and campaign_year | Each row is one paid position. Counted as paid_positions for its Campaign Year (campaign_year) |
| silv_member_year_attributes.concession_type_id, for the same contact and Campaign Year, through silv_ref_concession_type.item_code | A retired concession when the item code is one of the six retired codes (RULE-055, assumed, Q-018), ignoring letter case. A paid position with no attributes row has no retired concession |
| vw_silv_derived_retirement_date.derived_retirement_date, for the same contact | Counts only when it is on or before the Campaign Year's end, in every group (RULE-056) |
| ref_campaign_year_config.campaign_year_end, for the same Campaign Year | The year end the derived date is compared with. A Campaign Year with no row here has no year end, so no derived date counts (see Known limitations) |
| (the two tests together) | retired_concession_and_date, retired_concession_only, derived_date_only and neither: each paid position falls in exactly one |
| (derived) | agreement_rate_pct: retired_concession_and_date plus neither, as a percentage of paid_positions, to one decimal place |
| silv_member_base and apuk_retirementdate | Not read: the hand-entered retirement date plays no part (RULE-058) |

<!-- evidence: docs/specs/SPEC-001.json#REQ-012; docs/specs/SPEC-001.json#RULE-055; docs/specs/SPEC-001.json#RULE-056; docs/specs/SPEC-001.json#RULE-057; docs/specs/SPEC-001.json#RULE-058; docs/specs/SPEC-001.json#Retired flag via Layercake.silv_ref_concession_type.item_code (RULE-055).; docs/specs/SPEC-001.json#The derived retirement date (RULE-099) compared with Layercake.ref_campaign_year_config.campaign_year_end (RULE-056).; docs/design/DES-001.json#Layercake.usp_report_retirement_comparison; docs/dev/CN-MOD-013.json#It returns one row per Campaign Year that has a silv_payment_events row; docs/dev/CN-MOD-013.json#Retired concession: the year's silv_member_year_attributes.concession_type_id joined to silv_ref_concession_type.item_code; docs/dev/CN-MOD-013.json#The match uses the database collation, so it ignores case; docs/dev/CN-MOD-013.json#A paid position with no attributes row has no retired concession; docs/dev/CN-MOD-013.json#It counts only when it is on or before that year's campaign_year_end, in every group (ASM-005); docs/dev/CN-MOD-013.json#A paid position whose Campaign Year has no Layercake.ref_campaign_year_config row is still counted in its year; docs/dev/CN-MOD-013.json#Agreement rate: ROUND(100 * (retired_concession_and_date + neither) / paid_positions, 1), returned as decimal(5,1); docs/dev/CN-MOD-013.json#Every join is on a unique key, so no position is counted twice; docs/dev/CN-MOD-013.json#apuk_retirementdate and silv_member_base are not read.; docs/test/TCS-MOD-013.json#TC-013-001; docs/test/TCS-MOD-013.json#TC-013-002; docs/test/TCS-MOD-013.json#TC-013-008; docs/test/TCS-MOD-013.json#TC-013-010 -->

### Employer findings (Layercake.usp_report_employer_scheme_coverage, Layercake.usp_report_employer_source_agreement and Layercake.usp_report_top_employers)

The three reports count paid members by Campaign Year, payer type and firm (REQ-013, RULE-060 to RULE-062). They have no target table, keep nothing and return counts and rates only (RULE-064). The full rules are in the Architecture and data model document.

| Source | How it is used |
|---|---|
| silv_payment_events.contact_no and campaign_year | Each row is one paid member for its Campaign Year, counted once; counted as paid_members |
| silv_member_year_attributes.payer_type_id, for the same contact and Campaign Year | The payer type (payer_type_name in the coverage report). A paid year with no attributes row counts as Unknown. The top-employers list counts only Corporate and Individual members |
| brnz_corporate_subscription contact_no, scheme_no, sub_campaign_year, sub_status, sub_user_status and _is_deleted | The member's live corporate subscription for the same Campaign Year: not marked as deleted, with both statuses 'Active' (assumed, Q-027) |
| CE.vwCorporateSchemes.apuk_subscriptionnumber and AccountNumber | Matched to the subscription's scheme number; a matching scheme row with an account number gives a scheme-link employer (RULE-060) |
| CE.vwCorporateSchemes.apuk_onbehalfoforganisationid | The account the scheme is held on behalf of, compared with the contact-record employer to decide same firm |
| CE.vwCorporateSchemes.AccountNumber and AccountName | A Corporate member's firm in the top-employers list |
| CE.vwContact.ParentCustomerId, where ParentCustomerIdType is an account | The contact-record employer; compared by account identifier, not name, to decide same firm |
| CE.vwAccount account number and name, for the contact's parent account | An Individual member's firm in the top-employers list, and a Corporate member's where it has no scheme link |
| ref_campaign_year_config | Top employers only: the last full Campaign Year, the one before the year covering the as-of date |
| (derived) | scheme_link_coverage_pct and contact_record_coverage_pct (each employer count as a percentage of paid_members) and agreement_rate_pct (same_firm as a percentage of both_sources), each to one decimal place |

<!-- evidence: docs/specs/SPEC-001.json#REQ-013; docs/specs/SPEC-001.json#RULE-060; docs/specs/SPEC-001.json#RULE-061; docs/specs/SPEC-001.json#RULE-062; docs/specs/SPEC-001.json#RULE-064; docs/design/DES-001.json#Layercake.usp_report_employer_scheme_coverage; docs/design/DES-001.json#Layercake.usp_report_employer_source_agreement; docs/design/DES-001.json#Layercake.usp_report_top_employers; docs/dev/CN-MOD-014.json#A paid member is a silv_payment_events row; docs/dev/CN-MOD-014.json#A paid year with no silv_member_year_attributes row is reported under payer type 0 Unknown; docs/dev/CN-MOD-014.json#Top employers covers payer types 1 and 2 only; docs/dev/CN-MOD-014.json#A live subscription is _is_deleted 0 with 'Active'/'Active' (Q-027); docs/dev/CN-MOD-014.json#The contact-record employer is CE.vwContact.ParentCustomerId of type 'account'; docs/assumptions.md#Same firm means ParentCustomerId equals CE.vwCorporateSchemes.apuk_onbehalfoforganisationid, comparing account GUIDs, not names; docs/assumptions.md#The last full Campaign Year is the ref_campaign_year_config year before the one covering @as_of_date; docs/answers.md#MOD-014 coverage columns and top-employers details; docs/answers.md#number and name from CE.vwCorporateSchemes AccountNumber / AccountName; docs/answers.md#CE.vwContact.ParentCustomerId to CE.vwAccount AccountNumber / name; docs/answers.md#A corporately funded member with no scheme link but with a contact-record firm counts under that firm, in the corporate column.; docs/test/TCS-MOD-014.json#TC-014-002; docs/test/TCS-MOD-014.json#TC-014-003; docs/test/TCS-MOD-014.json#TC-014-004; docs/test/TCS-MOD-014.json#TC-014-007; docs/test/TCS-MOD-014.json#TC-014-008; docs/test/TCS-MOD-014.json#TC-014-011; docs/test/TCS-MOD-014.json#TC-014-014 -->
